// Straight lines through triangles, every hit of them, for tools/world_scan.py. Built by it with gcc.
#include <stdlib.h>
#include <math.h>
#include <string.h>
typedef struct { float lo[3], hi[3]; int a, n; } Node;   // n > 0: triangles a..a+n; else children a, a+1
typedef struct { const float *T; int *id; Node *N; int nn; float *C; } Bvh;
static void box(Bvh *b, Node *q, int a, int n) {
	for (int k = 0; k < 3; k++) { q->lo[k] = 1e30f; q->hi[k] = -1e30f; }
	for (int i = a; i < a + n; i++) for (int c = 0; c < 9; c++) {
		float v = b->T[(size_t)b->id[i] * 9 + c]; int k = c % 3;
		if (v < q->lo[k]) q->lo[k] = v;
		if (v > q->hi[k]) q->hi[k] = v;
	}
}
static void split(Bvh *b, int at, int a, int n) {
	box(b, &b->N[at], a, n);
	if (n <= 4) { b->N[at].a = a; b->N[at].n = n; return; }
	float lo[3] = {1e30f, 1e30f, 1e30f}, hi[3] = {-1e30f, -1e30f, -1e30f};
	for (int i = a; i < a + n; i++) for (int k = 0; k < 3; k++) {
		float v = b->C[(size_t)b->id[i] * 3 + k];
		if (v < lo[k]) lo[k] = v;
		if (v > hi[k]) hi[k] = v;
	}
	int k = hi[0] - lo[0] > hi[1] - lo[1] ? 0 : 1;
	if (hi[2] - lo[2] > hi[k] - lo[k]) k = 2;
	float mid = (lo[k] + hi[k]) * 0.5f; int m = a;
	for (int i = a; i < a + n; i++) if (b->C[(size_t)b->id[i] * 3 + k] < mid) { int t = b->id[i]; b->id[i] = b->id[m]; b->id[m++] = t; }
	if (m == a || m == a + n) m = a + n / 2;
	int c = b->nn; b->nn += 2; b->N[at].a = c; b->N[at].n = 0;
	split(b, c, a, m - a); split(b, c + 1, m, a + n - m);
}
void *bvh_new(const float *T, int n) {
	Bvh *b = malloc(sizeof *b); b->T = T; b->id = malloc(sizeof(int) * n); b->C = malloc(sizeof(float) * 3 * (size_t)n);
	b->N = malloc(sizeof(Node) * (size_t)(2 * n + 2)); b->nn = 1;
	for (int i = 0; i < n; i++) { b->id[i] = i; for (int k = 0; k < 3; k++) b->C[(size_t)i * 3 + k] = (T[(size_t)i * 9 + k] + T[(size_t)i * 9 + 3 + k] + T[(size_t)i * 9 + 6 + k]) / 3; }
	split(b, 0, 0, n); free(b->C); b->C = 0; return b;
}
void bvh_free(void *p) { Bvh *b = p; free(b->id); free(b->N); free(b); }
// m lines o + t d, 0 <= t <= 1. Up to `most` hits each: tri, t. Returns nothing; cnt[i] hits found (may pass `most`).
void bvh_hits(void *p, const double *O, const double *D, int m, int most, int *tri, float *tt, int *cnt) {
	Bvh *b = p;
	#pragma omp parallel for schedule(dynamic, 256)
	for (int r = 0; r < m; r++) {
		const double *o = O + 3 * (size_t)r, *d = D + 3 * (size_t)r; double inv[3]; int st[128], sp = 0, c = 0;
		for (int k = 0; k < 3; k++) inv[k] = fabs(d[k]) > 1e-12 ? 1.0 / d[k] : 1e30;
		st[sp++] = 0;
		while (sp) {
			Node *q = &b->N[st[--sp]]; double t0 = 0, t1 = 1; int out = 0;
			for (int k = 0; k < 3; k++) {
				if (fabs(d[k]) <= 1e-12) { if (o[k] < q->lo[k] - 1e-5 || o[k] > q->hi[k] + 1e-5) { out = 1; break; } continue; }
				double u = (q->lo[k] - 1e-5 - o[k]) * inv[k], v = (q->hi[k] + 1e-5 - o[k]) * inv[k];
				if (u > v) { double w = u; u = v; v = w; }
				if (u > t0) t0 = u;
				if (v < t1) t1 = v;
				if (t0 > t1) { out = 1; break; }
			}
			if (out) continue;
			if (!q->n) { st[sp++] = q->a; st[sp++] = q->a + 1; continue; }
			for (int i = q->a; i < q->a + q->n; i++) {
				const float *T = b->T + (size_t)b->id[i] * 9; double e1[3], e2[3], s[3];
				for (int k = 0; k < 3; k++) { e1[k] = (double)T[3 + k] - T[k]; e2[k] = (double)T[6 + k] - T[k]; s[k] = o[k] - T[k]; }
				double h[3] = {d[1] * e2[2] - d[2] * e2[1], d[2] * e2[0] - d[0] * e2[2], d[0] * e2[1] - d[1] * e2[0]};
				double a = e1[0] * h[0] + e1[1] * h[1] + e1[2] * h[2];
				if (fabs(a) < 1e-18) continue;
				double u = (s[0] * h[0] + s[1] * h[1] + s[2] * h[2]) / a; if (u < 0 || u > 1) continue;
				double g[3] = {s[1] * e1[2] - s[2] * e1[1], s[2] * e1[0] - s[0] * e1[2], s[0] * e1[1] - s[1] * e1[0]};
				double v = (d[0] * g[0] + d[1] * g[1] + d[2] * g[2]) / a; if (v < 0 || u + v > 1) continue;
				double t = (e2[0] * g[0] + e2[1] * g[1] + e2[2] * g[2]) / a; if (t < 0 || t > 1) continue;
				/* Full: the farthest one kept makes room. (It kept the first it met, and "most 1" was any hit, not the nearest.) */
				int at = c;
				if (c >= most) { at = 0; for (int k = 1; k < most; k++) if (tt[(size_t)r * most + k] > tt[(size_t)r * most + at]) at = k; }
				if (c < most || (float)t < tt[(size_t)r * most + at]) { tri[(size_t)r * most + at] = b->id[i]; tt[(size_t)r * most + at] = (float)t; }
				c++;
			}
		}
		cnt[r] = c;
	}
}
