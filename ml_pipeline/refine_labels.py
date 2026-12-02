import json
import re
import csv
from collections import Counter

with open("ml_pipeline/data/ocr_raw.json", "r", encoding="utf-8-sig") as f:
    data = json.load(f)

rows = []
for item in data:
    fname = item["file"]
    txt = item["text"].replace("\n", " ")
    tl = txt.lower()

    # Extract HR
    hr_match = re.search(r"(\d{2,3})\s*bpm", tl)
    hr = int(hr_match.group(1)) if hr_match else None
    if hr is not None and (hr < 35 or hr > 220):
        hr = None

    # Clinical abnormality keywords (ONLY real diagnostic terms, NOT header labels like QT/QTc!)
    abnormal_kw = [
        "abnormal ecg", "abnormality", "atmormality", "ubnormality",
        "tachycardia", "bradycardia", "prolonged", "infarct",
        "ischemia", "bundle branch", "hypertrophy", "elevat", "depress",
        "afib", "fibrillation", "ectopic", "axis deviation", "short pr",
        "low voltage", "high voltage", "sinus arrhythmia"
    ]
    has_abnormal_kw = any(k in tl for k in abnormal_kw)
    is_normal_ecg = ("normal ecg" in tl or "norma1 ecg" in tl or "normal eco" in tl) and not has_abnormal_kw
    is_borderline = "borderline" in tl or "bordcrline" in tl or "bordcrlioc" in tl

    if is_normal_ecg and (hr is None or (60 <= hr <= 100)):
        binary_label = 0
        class_name = "Normal"
    elif is_borderline and not any(k in tl for k in ["abnormal ecg", "tachycardia", "bradycardia", "bundle branch", "infarct"]):
        binary_label = 1
        class_name = "Borderline"
    elif has_abnormal_kw or (hr is not None and (hr < 60 or hr > 100)):
        binary_label = 1
        class_name = "Abnormal"
    else:
        binary_label = 0
        class_name = "Normal"

    rows.append({
        "file": fname,
        "hr_bpm": hr if hr is not None else 75,
        "binary_label": binary_label,
        "class_name": class_name,
        "ocr_text": txt
    })

print("3-Class Distribution:", dict(Counter(r["class_name"] for r in rows)))
print("Binary Distribution (0=Normal, 1=Abnormal/Borderline):", dict(Counter(r["binary_label"] for r in rows)))

with open("ml_pipeline/data/labels.csv", "w", newline="", encoding="utf-8") as f:
    writer = csv.DictWriter(f, fieldnames=["file", "hr_bpm", "binary_label", "class_name", "ocr_text"])
    writer.writeheader()
    writer.writerows(rows)
