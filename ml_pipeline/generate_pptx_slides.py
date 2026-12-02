import os
import json
import numpy as np
import cv2
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.shapes import MSO_SHAPE
from pptx.enum.text import PP_ALIGN

PPTX_IN = r"E:\BAUST\ZH Projects\Agrismart\MXene_Wearable_ECG_System.pptx"
PPTX_OUT = r"E:\BAUST\ZH Projects\Agrismart\MXene_Wearable_ECG_System_with_AI_Results.pptx"
RESULTS_DIR = "ml_pipeline/results"
DATA_NPZ = "ml_pipeline/data/digitized_ecg_dataset.npz"

NAVY = RGBColor(0x12, 0x25, 0x50)
TEAL = RGBColor(0x00, 0x89, 0x7B)
CYAN = RGBColor(0x02, 0x84, 0xC7)
SLATE = RGBColor(0x47, 0x55, 0x69)
LIGHT_BG = RGBColor(0xF8, 0xFA, 0xFC)
CARD_BG = RGBColor(0xFF, 0xFF, 0xFF)
MINT_BG = RGBColor(0xEC, 0xFD, 0xF5)
BORDER_GRAY = RGBColor(0xCB, 0xD5, 0xE1)


def generate_light_charts():
    """Generate clean light-theme charts matching the #122550 Navy PPTX aesthetic."""
    with open(f"{RESULTS_DIR}/metrics_summary.json", "r", encoding="utf-8") as f:
        summary = json.load(f)

    # 1. Model Comparison Bar Chart (Light Theme)
    fig, ax = plt.subplots(figsize=(8.8, 4.4), dpi=200)
    fig.patch.set_facecolor("#FFFFFF")
    ax.set_facecolor("#F8FAFC")

    names = [
        "BD Paper-ECG:\n1D-CNN Only",
        "BD Paper-ECG:\nCNN-LSTM + HRV\n(Proposed)",
        "MIT-BIH Telemetry:\nCNN-LSTM + HRV\n(Proposed)",
    ]
    keys = [
        "1D-CNN (Scratch)",
        "CNN-LSTM + HRV (Scratch)",
        "MIT-BIH Pretraining Validation",
    ]
    accs = [summary[k]["accuracy"] for k in keys]
    precs = [summary[k]["precision"] for k in keys]
    recs = [summary[k]["recall"] for k in keys]
    f1s = [summary[k]["f1_score"] for k in keys]

    x = np.arange(len(names))
    w = 0.2
    b1 = ax.bar(x - 1.5 * w, accs, w, label="Accuracy", color="#0284C7")
    b2 = ax.bar(x - 0.5 * w, precs, w, label="Precision", color="#D97706")
    b3 = ax.bar(x + 0.5 * w, recs, w, label="Recall (Sensitivity)", color="#E11D48")
    b4 = ax.bar(x + 1.5 * w, f1s, w, label="F1-Score", color="#00897B")

    for bars in [b1, b2, b3, b4]:
        for bar in bars:
            h = bar.get_height()
            ax.text(bar.get_x() + bar.get_width() / 2, h + 1.2, f"{h:.1f}%", ha="center", va="bottom", color="#122550", fontsize=8, fontweight="bold")

    ax.set_ylim(0, 114)
    ax.set_xticks(x)
    ax.set_xticklabels(names, color="#122550", fontsize=9.5, fontweight="bold")
    ax.set_ylabel("Score (%)", color="#334155", fontsize=10, fontweight="bold")
    ax.set_title("Stage 4 Lightweight CNN-LSTM + HRV Benchmark (11,126 Params | 43.5 KB | 1.5 ms)", color="#122550", fontsize=10.5, fontweight="bold")
    ax.tick_params(colors="#334155")
    ax.grid(axis="y", color="#CBD5E1", linestyle="--", linewidth=0.6)
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)
    ax.legend(facecolor="#FFFFFF", edgecolor="#CBD5E1", labelcolor="#122550", fontsize=8.5, ncol=4, loc="upper left")
    plt.tight_layout()
    plt.savefig(f"{RESULTS_DIR}/light_model_comparison.png", facecolor="#FFFFFF")
    plt.close()

    # 2. Confusion Matrix (BD Cohort, N=48) Light Theme
    cm = np.array(summary["CNN-LSTM + HRV (Scratch)"]["confusion_matrix"])
    fig, ax = plt.subplots(figsize=(5.6, 4.4), dpi=200)
    fig.patch.set_facecolor("#FFFFFF")
    ax.imshow(cm, cmap="Blues", vmin=0, vmax=cm.max() * 1.15)
    ax.set_xticks([0, 1])
    ax.set_yticks([0, 1])
    ax.set_xticklabels(["Normal", "Abnormal / Risk"], color="#122550", fontsize=10, fontweight="bold")
    ax.set_yticklabels(["Normal", "Abnormal / Risk"], color="#122550", fontsize=10, fontweight="bold")
    ax.set_xlabel("Predicted Label", color="#334155", fontsize=10, fontweight="bold")
    ax.set_ylabel("True Clinical Label", color="#334155", fontsize=10, fontweight="bold")
    ax.set_title("BD Cohort Confusion Matrix (N=48, 5-Fold CV)", color="#122550", fontsize=10.5, fontweight="bold")
    for i in range(2):
        for j in range(2):
            val = cm[i, j]
            tc = "#FFFFFF" if val > cm.max() * 0.45 else "#122550"
            ax.text(j, i, str(val), ha="center", va="center", color=tc, fontsize=18, fontweight="bold")
    plt.tight_layout()
    plt.savefig(f"{RESULTS_DIR}/light_confusion_matrix.png", facecolor="#FFFFFF", bbox_inches="tight", pad_inches=0.15)
    plt.close()

    # 3. Light Digitization Preview
    d = np.load(DATA_NPZ)
    sig = d["signals"][0][1]
    hrv = d["hrv"][0]
    img = cv2.imread("ml_pipeline/data/ecg_reports/Image 1.jpeg")
    if img.shape[0] > img.shape[1]:
        img = cv2.rotate(img, cv2.ROTATE_90_CLOCKWISE)

    fig, axes = plt.subplots(2, 1, figsize=(8.8, 5.0), dpi=200)
    fig.patch.set_facecolor("#FFFFFF")
    axes[0].imshow(cv2.cvtColor(img, cv2.COLOR_BGR2RGB))
    axes[0].set_title("Raw 12-Lead Paper ECG Report (Image 1.jpeg | HR: 96 bpm | Borderline QT)", color="#122550", fontsize=10.5, fontweight="bold")
    axes[0].axis("off")

    ax = axes[1]
    ax.set_facecolor("#F8FAFC")
    t = np.linspace(0, 5.0, len(sig))
    ax.plot(t, sig, color="#00897B", linewidth=1.4, label="Digitized 1D ECG Trace")
    ax.set_title(f"Extracted 1D Signal + HRV Features (SDNN: {hrv[2]:.1f} ms | RMSSD: {hrv[3]:.1f} ms)", color="#122550", fontsize=10, fontweight="bold")
    ax.set_xlabel("Time (s)", color="#334155", fontsize=9.5)
    ax.set_ylabel("Normalized mV", color="#334155", fontsize=9.5)
    ax.tick_params(colors="#334155")
    ax.grid(color="#CBD5E1", linestyle="--", linewidth=0.6)
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)
    ax.legend(facecolor="#FFFFFF", edgecolor="#CBD5E1", labelcolor="#122550", fontsize=9)
    plt.tight_layout()
    plt.savefig(f"{RESULTS_DIR}/light_digitization_preview.png", facecolor="#FFFFFF")
    plt.close()


def add_styled_box(slide, left, top, width, height, fill_color=CARD_BG, border_color=BORDER_GRAY):
    shape = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(left), Inches(top), Inches(width), Inches(height))
    shape.adjustments[0] = 0.03
    shape.fill.solid()
    shape.fill.fore_color.rgb = fill_color
    shape.line.color.rgb = border_color
    shape.line.width = Pt(1.2)
    return shape


def add_text_box(slide, left, top, width, height, text, font_size=16, bold=False, color=NAVY, align=PP_ALIGN.LEFT):
    tb = slide.shapes.add_textbox(Inches(left), Inches(top), Inches(width), Inches(height))
    tf = tb.text_frame
    tf.word_wrap = True
    p = tf.paragraphs[0]
    p.alignment = align
    run = p.add_run()
    run.text = text
    run.font.name = "Calibri"
    run.font.size = Pt(font_size)
    run.font.bold = bold
    run.font.color.rgb = color
    return tb


def move_slide(prs, old_index, new_index):
    xml_slides = prs.slides._sldIdLst
    slides = list(xml_slides)
    xml_slides.remove(slides[old_index])
    xml_slides.insert(new_index, slides[old_index])


def build_updated_pptx():
    generate_light_charts()
    prs = Presentation(PPTX_IN)
    blank_layout = prs.slide_layouts[6]  # Blank

    # ==========================================
    # New Slide A: Dataset Labeling & 1D Digitization
    # ==========================================
    s_data = prs.slides.add_slide(blank_layout)
    bg = s_data.background.fill
    bg.solid()
    bg.fore_color.rgb = LIGHT_BG

    add_text_box(s_data, 0.74, 0.55, 16.5, 0.85, "11. Clinical Dataset Labeling & 1D ECG Digitization", font_size=40, bold=True, color=NAVY)
    add_text_box(s_data, 0.74, 1.38, 15.0, 0.45, "Transforming 48 Hospital Paper ECG Reports into Labeled 1D Signals & HRV Features", font_size=20, bold=False, color=TEAL)

    # Left Card: Dataset & Labeling Pipeline
    add_styled_box(s_data, 0.74, 2.15, 7.6, 8.2, fill_color=CARD_BG)
    add_text_box(s_data, 1.05, 2.40, 7.0, 0.45, "BANGALADESHI ECG DATASET & LABELING", font_size=18, bold=True, color=NAVY)

    bullets = [
        "• Source Cohort: 48 Hospital 12-Lead Paper ECG Reports (SE-1200Express)",
        "• Automated OCR & Clinical Labeling (labels.csv):",
        "    - Normal Sinus Rhythm: 16 Cases (33.3%)",
        "    - Abnormal / Borderline Risk: 32 Cases (66.7%)",
        "      (Tachycardia, Bradycardia, Prolonged QT, T-Wave Abnormality, RBBB)",
        "• 1D Waveform Digitization Pipeline:",
        "    - Perspective & orientation normalization (1600×1200)",
        "    - Thermal grid suppression + weighted trace centroid extraction",
        "    - 6-Strip 1D resampling (6 × 512 samples) + Z-score normalization",
        "• Extracted HRV & Morphological Features (8 Features):",
        "    - HR (bpm), Mean RR (ms), SDNN (ms), RMSSD (ms), pNN50 (%),",
        "      QRS Slope Energy, Signal IQR, Spectral LF/HF Ratio",
    ]
    tb = s_data.shapes.add_textbox(Inches(1.05), Inches(2.95), Inches(7.0), Inches(7.1))
    tf = tb.text_frame
    tf.word_wrap = True
    for i, line in enumerate(bullets):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.space_after = Pt(8)
        r = p.add_run()
        r.text = line
        r.font.name = "Calibri"
        r.font.size = Pt(16.5)
        r.font.bold = line.startswith("•")
        r.font.color.rgb = NAVY if line.startswith("•") else SLATE

    # Right Card: Digitization Preview Image
    add_styled_box(s_data, 8.65, 2.15, 10.6, 8.2, fill_color=CARD_BG)
    add_text_box(s_data, 8.95, 2.40, 10.0, 0.45, "PAPER-TO-1D WAVEFORM EXTRACTION & R-PEAK HRV", font_size=18, bold=True, color=NAVY)
    s_data.shapes.add_picture(f"{RESULTS_DIR}/light_digitization_preview.png", Inches(8.90), Inches(2.95), width=Inches(10.1))
    add_text_box(s_data, 18.95, 10.45, 0.6, 0.5, "11", font_size=16, bold=True, color=SLATE, align=PP_ALIGN.RIGHT)

    # ==========================================
    # New Slide B: Stage 4 AI Model Performance & Benchmark Results
    # ==========================================
    s_res = prs.slides.add_slide(blank_layout)
    bg2 = s_res.background.fill
    bg2.solid()
    bg2.fore_color.rgb = LIGHT_BG

    add_text_box(s_res, 0.74, 0.55, 17.5, 0.85, "12. Stage 4 AI Model Results (Lightweight CNN-LSTM + HRV)", font_size=40, bold=True, color=NAVY)
    add_text_box(s_res, 0.74, 1.38, 16.5, 0.45, "5-Fold Stratified Cross-Validation on BD Cohort (N=48) & MIT-BIH Clinical Telemetry Benchmark", font_size=20, bold=False, color=TEAL)

    # Top KPI Strip (4 cards)
    kpis = [
        ("90.62%", "BD Cohort Recall (Sensitivity)", TEAL),
        ("81.69%", "BD Cohort F1-Score (72.9% Acc)", CYAN),
        ("94.34%", "MIT-BIH Telemetry Acc (0.989 AUC)", NAVY),
        ("43.5 KB", "11,126 Params • 1.50 ms Latency", RGBColor(0xD9, 0x77, 0x06)),
    ]
    for idx, (val, lbl, col) in enumerate(kpis):
        left = 0.74 + idx * 4.72
        add_styled_box(s_res, left, 2.05, 4.48, 1.45, fill_color=CARD_BG, border_color=col)
        add_text_box(s_res, left + 0.2, 2.18, 4.08, 0.65, val, font_size=34, bold=True, color=col)
        add_text_box(s_res, left + 0.2, 2.92, 4.08, 0.42, lbl, font_size=14.5, bold=True, color=SLATE)

    # Bottom Left: Benchmark Bar Chart
    add_styled_box(s_res, 0.74, 3.75, 11.4, 6.7, fill_color=CARD_BG)
    s_res.shapes.add_picture(f"{RESULTS_DIR}/light_model_comparison.png", Inches(0.92), Inches(3.95), width=Inches(11.0))

    # Bottom Right: Confusion Matrix + Key Insight
    add_styled_box(s_res, 12.40, 3.75, 6.85, 6.7, fill_color=CARD_BG)
    s_res.shapes.add_picture(f"{RESULTS_DIR}/light_confusion_matrix.png", Inches(12.75), Inches(3.88), width=Inches(6.15))

    add_styled_box(s_res, 12.65, 9.15, 6.35, 1.10, fill_color=MINT_BG, border_color=TEAL)
    add_text_box(
        s_res, 12.82, 9.25, 6.0, 0.90,
        "Edge-Ready (Stage 5 BLE): 43.5 KB footprint & 1.5 ms inference enables real-time smartphone abnormality alerts.",
        font_size=14, bold=True, color=NAVY
    )
    add_text_box(s_res, 18.95, 10.45, 0.6, 0.5, "12", font_size=16, bold=True, color=SLATE, align=PP_ALIGN.RIGHT)

    # Reorder: move the two newly added slides (indices 12 and 13) right after Slide 10 (index 9) -> indices 10 and 11
    move_slide(prs, 12, 10)
    move_slide(prs, 13, 11)

    prs.save(PPTX_OUT)
    print(f"Successfully saved updated presentation to: {PPTX_OUT}")
    print(f"Total slides now: {len(prs.slides)}")


if __name__ == "__main__":
    build_updated_pptx()
