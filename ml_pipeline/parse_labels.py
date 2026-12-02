import json
import re
import csv
from collections import Counter

with open("ml_pipeline/data/ocr_raw.json", "r", encoding="utf-8-sig") as f:
    data = json.load(f)

rows = []
for item in data:
    fname = item["file"]
    txt = item["text"]
    txt_lower = txt.lower()

    # Extract HR
    hr_match = re.search(r"(\d{2,3})\s*bpm", txt_lower)
    hr = int(hr_match.group(1)) if hr_match else None

    # Extract Diagnosis Information snippet
    diag_match = re.search(r"(?:diagnosis|dügnosig|diagnos\w*).*?:(.*?)(?:report|rerx|confirmed|acso|25mm|$)", txt, re.IGNORECASE)
    diag_text = diag_match.group(1).strip() if diag_match else ""

    # Determine label
    if "normal ecg" in txt_lower and "abnormal" not in txt_lower:
        label = "Normal"
    elif "abnormal ecg" in txt_lower:
        label = "Abnormal"
    elif "borderline" in txt_lower:
        label = "Borderline"
    elif any(k in txt_lower for k in ["tachycardia", "bradycardia", "prolonged", "infarct", "ischemia", "block", "hypertrophy", "elevat", "depress", "afib", "fibrillation", "ectopic"]):
        label = "Abnormal"
    elif "sinus" in txt_lower:
        label = "Normal"
    else:
        label = "Unknown"

    rows.append({
        "file": fname,
        "hr_bpm": hr if hr is not None else "",
        "label": label,
        "diag_snippet": diag_text[:80],
        "raw_preview": txt[:110].replace("\n", " ")
    })

counts = Counter(r["label"] for r in rows)
print("Label distribution:", dict(counts))
print("\nDetailed breakdown:")
for r in rows:
    print(f"{r['file']:14s} | HR:{str(r['hr_bpm']):4s} | {r['label']:10s} | {r['diag_snippet'][:50]:50s} | {r['raw_preview'][:50]}")

with open("ml_pipeline/data/initial_labels.csv", "w", newline="", encoding="utf-8") as f:
    writer = csv.DictWriter(f, fieldnames=["file", "hr_bpm", "label", "diag_snippet", "raw_preview"])
    writer.writeheader()
    writer.writerows(rows)
