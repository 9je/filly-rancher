"""The world as scenes/test/world_dump.gd wrote it down, and straight lines through it."""
import ctypes, json, os, subprocess, tempfile
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
_lib = None


def lib():
    global _lib
    if _lib is None:
        so = os.path.join(tempfile.mkdtemp(prefix="rays_"), "rays.so")
        subprocess.check_call(["gcc", "-O2", "-fopenmp", "-shared", "-fPIC", os.path.join(HERE, "rays.c"), "-o", so, "-lm"])
        _lib = ctypes.CDLL(so)
        _lib.bvh_new.restype = ctypes.c_void_p
        os.environ.setdefault("OMP_NUM_THREADS", "3")
    return _lib


class Rays:
    def __init__(self, tris):
        self.T = np.ascontiguousarray(tris, np.float32).reshape(-1, 9)
        self.p = ctypes.c_void_p(lib().bvh_new(self.T.ctypes.data_as(ctypes.c_void_p), len(self.T)))

    def hits(self, o, d, most=16):
        """Every triangle each line o..o+d meets: tri (m, most) with -1 past the last, and how far along (0..1)."""
        o = np.ascontiguousarray(o, np.float64); d = np.ascontiguousarray(np.broadcast_to(d, o.shape), np.float64)
        m = len(o); tri = np.full((m, most), -1, np.int32); t = np.full((m, most), np.inf, np.float32); c = np.zeros(m, np.int32)
        v = ctypes.c_void_p
        lib().bvh_hits(self.p, o.ctypes.data_as(v), d.ctypes.data_as(v), m, most, tri.ctypes.data_as(v), t.ctypes.data_as(v), c.ctypes.data_as(v))
        return tri, t


def mat34(x):
    x = np.asarray(x, np.float64).reshape(4, 3)
    return x[:3], x[3]


class World:
    def __init__(self, d):
        self.dir = d
        w = json.load(open(os.path.join(d, "world.json")))
        self.meshes, self.things, self.solids, self.mats = w["meshes"], w["things"], w["solids"], w["mats"]
        self.starts = w.get("starts", {})
        self.pics = {}
        self.bin = np.memmap(os.path.join(d, "mesh.bin"), np.uint8, "r")

    def raw(self, at, corners):
        return np.frombuffer(self.bin[at:at + corners * 12], np.float32).reshape(-1, 3, 3)

    def drawn(self, place, want=None, box=None):
        """(tris (n,3,3) in the world, thing number, copy, material number, color) for all of a place that is drawn."""
        T, W, C, M, K = [], [], [], [], []
        self.line = []
        for i, th in enumerate(self.things):
            if (place is not None and th["place"] != place) or (want is not None and not want(th)):
                continue
            for (at, n, uv), m in zip(self.meshes[th["mesh"]]["parts"], th["mats"]):
                if n == 0 or self.mats[m]["shader"] == "hidden.gdshader":
                    continue
                v = self.raw(at, n * 3).astype(np.float64)
                k0 = self.color(m, uv, n)
                l0 = self.in_line(m, uv, n)
                for k, x in enumerate(th["xf"]):
                    b, o = mat34(x)
                    p = v @ b + o
                    if np.linalg.det(b) < 0:
                        p = p[:, ::-1]
                    kc, lc = k0, l0
                    if box is not None:
                        lo, hi = p.min(1), p.max(1)
                        ins = ((hi >= box[0]) & (lo <= box[1])).all(1)
                        p, kc, lc = p[ins], k0[ins], l0[ins]
                    if len(p) == 0:
                        continue
                    T.append(p.astype(np.float32)); W.append(np.full(len(p), i, np.int32)); C.append(np.full(len(p), k, np.int32)); M.append(np.full(len(p), m, np.int32)); K.append(kc); self.line.append(lc)
        self.line = np.concatenate(self.line)
        return np.concatenate(T), np.concatenate(W), np.concatenate(C), np.concatenate(M), np.concatenate(K)

    def in_line(self, m, uv, n):
        """The share of the distance each triangle is drawn nearer by (shaders/ahead.gdshaderinc)."""
        a = self.mats[m].get("ahead", [0, 0, 0])
        if a[1] and uv >= 0:
            t = np.nan_to_num(np.frombuffer(self.bin[uv:uv + n * 24], np.float32).reshape(-1, 3, 2).mean(1))
            return 0.001 * (np.floor(t[:, 1] * a[2]) * a[1] + np.floor(t[:, 0] * a[1])) / (a[1] * a[2])
        return np.full(n, a[0], np.float32)

    def color(self, m, uv, n):
        """What each triangle of a part looks like in its middle."""
        mat = self.mats[m]
        c = np.tile(np.array(mat["color"], np.float32), (n, 1))
        if mat["pic"] and uv >= 0:
            if mat["pic"] not in self.pics:
                from PIL import Image
                self.pics[mat["pic"]] = np.asarray(Image.open(os.path.join(self.dir, mat["pic"])).convert("RGB"), np.float32) / 255
            p = self.pics[mat["pic"]]
            t = np.frombuffer(self.bin[uv:uv + n * 24], np.float32).reshape(-1, 3, 2).mean(1) % 1.0
            t = np.nan_to_num(t)
            c = c * p[(t[:, 1] * p.shape[0]).astype(int).clip(0, p.shape[0] - 1), (t[:, 0] * p.shape[1]).astype(int).clip(0, p.shape[1] - 1)]
        return c

    def solid(self, place, layers=3, want=None):
        """(tris, solid number) of everything solid on those layers."""
        T, W = [], []
        for i, s in enumerate(self.solids):
            if (place is not None and s["place"] != place) or not s["layer"] & layers or (want is not None and not want(s)):
                continue
            p = self.shape(s)
            if p is not None and len(p):
                T.append(p); W.append(np.full(len(p), i, np.int32))
        return np.concatenate(T).astype(np.float32), np.concatenate(W)

    def shape(self, s):
        b, o = mat34(s["at"])
        k = s["kind"]
        if k == "Box":
            v = np.array([[x, y, z] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)]) * s["size"]
            q = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
            t = np.array([v[list(c)] for a, b_, c_, d_ in q for c in ((a, b_, c_), (a, c_, d_))])
        elif k in ("Cylinder", "Capsule", "Sphere"):
            r = s["size"][0]; h = s["size"][1] if len(s["size"]) > 1 else 2 * r
            a = np.linspace(0, 2 * np.pi, 13)[:-1]; c = np.stack([np.cos(a) * r, 0 * a, np.sin(a) * r], 1); up = np.array([0, h / 2, 0]); t = []
            for i in range(12):
                p, q = c[i], c[(i + 1) % 12]
                t += [[p - up, p + up, q + up], [p - up, q + up, q - up], [up, q + up, p + up], [-up, p - up, q - up]]
            t = np.array(t)
        elif k == "ConcavePolygon":
            t = self.raw(int(s["part"][0]), int(s["part"][1])).astype(np.float64)
        elif k == "ConvexPolygon":
            from scipy.spatial import ConvexHull
            v = np.frombuffer(self.bin[int(s["part"][0]):int(s["part"][0]) + int(s["part"][1]) * 12], np.float32).reshape(-1, 3).astype(np.float64)
            t = v[ConvexHull(v).simplices]
        else:
            return None
        return t @ b + o


def normals(T):
    n = np.cross(T[:, 1].astype(np.float64) - T[:, 0], T[:, 2].astype(np.float64) - T[:, 0])
    a = np.linalg.norm(n, axis=1)
    # Godot's front faces are clockwise.
    return -n / np.maximum(a, 1e-12)[:, None], a * 0.5
