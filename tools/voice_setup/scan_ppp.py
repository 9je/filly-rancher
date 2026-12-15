import sys, pyarrow.parquet as pq
from huggingface_hub import HfFileSystem
fs = HfFileSystem()
out = open(sys.argv[1], "w")
speakers = {}
for i in range(31):
    p = f"datasets/synthbot/pony-speech/data/train-{i:05d}-of-00031.parquet"
    with fs.open(p, block_size=1<<20) as f:
        pf = pq.ParquetFile(f)
        t = pf.read(columns=["speaker","source","style","noise","transcription","duration"])
        rg_sizes = [pf.metadata.row_group(r).num_rows for r in range(pf.metadata.num_row_groups)]
    rows = t.to_pylist()
    base = 0; rg_of = []
    for r, n in enumerate(rg_sizes): rg_of += [r]*n
    for k, row in enumerate(rows):
        speakers[row["speaker"]] = speakers.get(row["speaker"], 0) + 1
        if "derpy" in row["speaker"].lower() or "maud" in row["speaker"].lower():
            out.write(f'{i}\t{rg_of[k]}\t{k}\t{row["speaker"]}\t{row["style"]}\t{row["noise"]}\t{row["duration"]:.2f}\t{row["source"]}\t{row["transcription"]}\n')
    out.flush(); print(i, len(rows), flush=True)
print(sorted(speakers.items(), key=lambda x:-x[1])[:80])
