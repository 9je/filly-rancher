import sys, io, csv, pyarrow.parquet as pq, soundfile as sf
from huggingface_hub import HfFileSystem
idx, speaker, outdir = sys.argv[1], sys.argv[2], sys.argv[3]
import os; os.makedirs(outdir, exist_ok=True)
rows = [l.rstrip("\n").split("\t") for l in open(idx) if l.split("\t")[3] == speaker]
fs = HfFileSystem()
by_file = {}
for r in rows: by_file.setdefault(int(r[0]), []).append(r)
for fi, rs in by_file.items():
    with fs.open(f"datasets/synthbot/pony-speech/data/train-{fi:05d}-of-00031.parquet", block_size=1<<20) as f:
        pf = pq.ParquetFile(f)
        starts = [0]
        for g in range(pf.metadata.num_row_groups): starts.append(starts[-1] + pf.metadata.row_group(g).num_rows)
        for rg in sorted({int(r[1]) for r in rs}):
            t = pf.read_row_group(rg, columns=["audio"]).column("audio").to_pylist()
            for r in rs:
                if int(r[1]) != rg: continue
                k = int(r[2]) - starts[rg]
                data = t[k]["bytes"]
                a, sr = sf.read(io.BytesIO(data))
                name = f"{fi:02d}_{r[2]}_{r[4].replace(',', '+')}_{r[5] or 'clean'}.wav"
                sf.write(os.path.join(outdir, name), a, sr)
                print(name, sr, round(len(a)/sr, 2), r[8], flush=True)
