import os
import re
import requests

FOLDER_ID = "12rioY6vtxKubkzPqpuEIe-3kVmvLXstg"
OUT_DIR = "ml_pipeline/data/ecg_reports"
os.makedirs(OUT_DIR, exist_ok=True)

print("Fetching Google Drive folder listing...")
r = requests.get(f"https://drive.google.com/drive/folders/{FOLDER_ID}", timeout=30)
matches = re.findall(r'data-id="([a-zA-Z0-9_-]{20,})".*?aria-label="([^"]+)"', r.text)

seen = set()
files = []
for fid, label in matches:
    if fid in seen or label.startswith("Modified") or label.startswith("শেয়ার"):
        continue
    seen.add(fid)
    fname = label.replace(" Image Shared", "").replace(" Shared", "").strip()
    if fname.lower().endswith((".jpeg", ".jpg", ".png")):
        files.append((fid, fname))

print(f"Found {len(files)} ECG report images.")
for idx, (fid, fname) in enumerate(files, 1):
    out_path = os.path.join(OUT_DIR, fname)
    if os.path.exists(out_path) and os.path.getsize(out_path) > 5000:
        continue
    dl = requests.get(f"https://drive.google.com/uc?export=download&id={fid}", timeout=30)
    with open(out_path, "wb") as f:
        f.write(dl.content)
    if idx % 10 == 0 or idx == len(files):
        print(f"Downloaded {idx}/{len(files)}")

print("Total files saved:", len(os.listdir(OUT_DIR)))
