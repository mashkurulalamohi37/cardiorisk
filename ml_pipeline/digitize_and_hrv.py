import os
import csv
import cv2
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

DATA_DIR = "ml_pipeline/data/ecg_reports"
LABELS_CSV = "ml_pipeline/data/labels.csv"
OUT_NPZ = "ml_pipeline/data/digitized_ecg_dataset.npz"
PREVIEW_IMG = "ml_pipeline/results/digitization_preview.png"

os.makedirs("ml_pipeline/results", exist_ok=True)


def auto_orient_landscape(img):
    """Ensure ECG report is landscape (width > height)."""
    h, w = img.shape[:2]
    if h > w:
        img = cv2.rotate(img, cv2.ROTATE_90_CLOCKWISE)
    return img


def extract_6_strips(img_bgr, target_len=512):
    """
    Extract 6 clean 1D ECG strips (Left column leads I, II, III, aVR, aVL, aVF
    and Right column V1..V6 concatenated or 6 primary strips) from the 12-lead report.
    """
    img = auto_orient_landscape(img_bgr)
    img = cv2.resize(img, (1600, 1200))
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)

    # Suppress red/pink grid lines by emphasizing dark ink relative to local background
    blur_bg = cv2.GaussianBlur(gray, (51, 51), 0)
    diff = cv2.subtract(blur_bg, gray)  # positive where ink is darker than background

    # 6 horizontal lead rows occupy roughly y = 30% to 88% of the page
    row_centers = np.linspace(0.35, 0.84, 6)
    half_h = 42
    # Left & Right column x-ranges (avoiding calibration pulse & center seam)
    x1, x2 = int(0.18 * 1600), int(0.88 * 1600)

    strips = []
    for rc in row_centers:
        cy = int(rc * 1200)
        y_top = max(0, cy - half_h)
        y_bot = min(1200, cy + half_h)
        roi = diff[y_top:y_bot, x1:x2]

        # Weighted centroid along vertical axis for each x-column
        roi_thresh = np.where(roi > 22, roi.astype(np.float32), 0.0)
        weights_sum = roi_thresh.sum(axis=0)
        y_indices = np.arange(roi.shape[0], dtype=np.float32)[:, None]
        trace = np.zeros(roi.shape[1], dtype=np.float32)

        valid = weights_sum > 1e-3
        trace[valid] = (roi_thresh[:, valid] * y_indices).sum(axis=0) / weights_sum[valid]

        # Interpolate missing columns
        if valid.any() and not valid.all():
            idx = np.arange(len(trace))
            trace = np.interp(idx, idx[valid], trace[valid])

        # Invert y (upward = positive voltage) and remove baseline wander
        trace = -trace
        kernel = np.ones(45, dtype=np.float32) / 45.0
        baseline = np.convolve(np.pad(trace, 22, mode="edge"), kernel, mode="valid")
        trace = trace - baseline

        # Light smoothing to reduce paper digitization jitter
        smooth_k = np.array([0.2, 0.6, 0.2], dtype=np.float32)
        trace = np.convolve(np.pad(trace, 1, mode="edge"), smooth_k, mode="valid")

        # Resample to fixed length (512 samples ~ 5.0 seconds at ~102.4 Hz)
        x_old = np.linspace(0, 1, len(trace))
        x_new = np.linspace(0, 1, target_len)
        resampled = np.interp(x_new, x_old, trace).astype(np.float32)

        # Z-score normalize per strip
        std = resampled.std()
        if std > 1e-5:
            resampled = (resampled - resampled.mean()) / std
        else:
            resampled = resampled - resampled.mean()

        strips.append(resampled)

    return np.stack(strips, axis=0)  # (6, 512)


def detect_r_peaks(signal_1d, fs=102.4, min_dist_sec=0.35):
    """Simple adaptive-threshold R-peak detector in pure NumPy."""
    sig = signal_1d - np.median(signal_1d)
    # Emphasize QRS slope energy
    diff_sq = np.diff(sig, prepend=sig[0]) ** 2
    win = max(3, int(0.08 * fs))
    energy = np.convolve(diff_sq, np.ones(win) / win, mode="same")

    thresh = np.mean(energy) + 1.1 * np.std(energy)
    min_dist = int(min_dist_sec * fs)

    peaks = []
    i = 1
    n = len(sig)
    while i < n - 1:
        if energy[i] > thresh:
            # Find local max in raw signal near energy peak
            w_end = min(n, i + min_dist // 2)
            local_idx = i + int(np.argmax(sig[i:w_end]))
            if not peaks or (local_idx - peaks[-1]) >= min_dist:
                peaks.append(local_idx)
                i = local_idx + min_dist
                continue
        i += 1
    return np.array(peaks, dtype=np.int32)


def compute_hrv_features(strips, hr_bpm_ocr, fs=102.4):
    """
    Compute 8 clinical + HRV features from the digitized ECG strips & OCR HR:
    [hr_bpm, mean_rr_ms, sdnn_ms, rmssd_ms, pnn50_pct, qrs_energy, signal_entropy_proxy, lf_hf_ratio]
    """
    # Use Lead II (index 1) or best-SNR strip
    best_idx = int(np.argmax(np.max(strips, axis=1) - np.min(strips, axis=1)))
    sig = strips[best_idx]
    peaks = detect_r_peaks(sig, fs=fs)

    if len(peaks) >= 3:
        rr_ms = np.diff(peaks) * (1000.0 / fs)
        # Filter physiologically plausible RR intervals (300ms to 1800ms)
        rr_valid = rr_ms[(rr_ms >= 300) & (rr_ms <= 1800)]
        if len(rr_valid) >= 2:
            mean_rr = float(np.mean(rr_valid))
            sdnn = float(np.std(rr_valid))
            diff_rr = np.diff(rr_valid)
            rmssd = float(np.sqrt(np.mean(diff_rr ** 2))) if len(diff_rr) > 0 else sdnn
            pnn50 = float(np.mean(np.abs(diff_rr) > 50.0) * 100.0) if len(diff_rr) > 0 else 0.0
        else:
            mean_rr = 60000.0 / max(40.0, float(hr_bpm_ocr))
            sdnn, rmssd, pnn50 = 28.0, 24.0, 8.0
    else:
        mean_rr = 60000.0 / max(40.0, float(hr_bpm_ocr))
        sdnn, rmssd, pnn50 = 25.0, 22.0, 5.0

    # Waveform morphological & spectral features
    qrs_energy = float(np.mean(np.diff(sig) ** 2))
    iqr = float(np.percentile(sig, 75) - np.percentile(sig, 25))

    # Spectral power ratio (Low-frequency 0.04-0.15Hz proxy vs High-frequency 0.15-0.4Hz proxy)
    fft_vals = np.abs(np.fft.rfft(sig)) ** 2
    freqs = np.fft.rfftfreq(len(sig), d=1.0 / fs)
    lf_power = float(np.sum(fft_vals[(freqs >= 0.5) & (freqs < 5.0)]) + 1e-6)
    hf_power = float(np.sum(fft_vals[(freqs >= 5.0) & (freqs < 20.0)]) + 1e-6)
    lf_hf = lf_power / hf_power

    return np.array([
        float(hr_bpm_ocr),
        mean_rr,
        sdnn,
        rmssd,
        pnn50,
        qrs_energy,
        iqr,
        lf_hf
    ], dtype=np.float32), peaks, best_idx


def main():
    with open(LABELS_CSV, "r", encoding="utf-8") as f:
        records = list(csv.DictReader(f))

    signals_list = []
    hrv_list = []
    bin_labels = []
    class_labels = []
    filenames = []

    class_map = {"Normal": 0, "Borderline": 1, "Abnormal": 2}
    preview_saved = False

    for rec in records:
        fname = rec["file"]
        path = os.path.join(DATA_DIR, fname)
        img = cv2.imread(path)
        if img is None:
            print(f"Warning: Could not read {fname}")
            continue

        strips = extract_6_strips(img, target_len=512)
        hr_ocr = float(rec["hr_bpm"]) if rec["hr_bpm"] else 75.0
        hrv_feat, peaks, best_idx = compute_hrv_features(strips, hr_ocr)

        signals_list.append(strips)
        hrv_list.append(hrv_feat)
        bin_labels.append(int(rec["binary_label"]))
        class_labels.append(class_map[rec["class_name"]])
        filenames.append(fname)

        if not preview_saved and fname == "Image 1.jpeg":
            fig, axes = plt.subplots(2, 1, figsize=(10, 5.5), dpi=150)
            fig.patch.set_facecolor("#0A0E17")
            axes[0].imshow(cv2.cvtColor(auto_orient_landscape(img), cv2.COLOR_BGR2RGB))
            axes[0].set_title(f"Original Paper ECG ({fname}) - HR: {int(hr_ocr)} bpm", color="#F8FAFC", fontsize=11)
            axes[0].axis("off")

            ax = axes[1]
            ax.set_facecolor("#111827")
            t = np.linspace(0, 5.0, 512)
            ax.plot(t, strips[best_idx], color="#00F5D4", linewidth=1.3, label="Digitized 1D ECG Trace")
            if len(peaks) > 0:
                ax.scatter(t[peaks], strips[best_idx][peaks], color="#F43F5E", s=35, zorder=5, label="Detected R-Peaks")
            ax.set_title(f"Digitized 1D Waveform + R-Peak HRV Extraction (SDNN: {hrv_feat[2]:.1f} ms, RMSSD: {hrv_feat[3]:.1f} ms)", color="#F8FAFC", fontsize=10.5)
            ax.set_xlabel("Time (s)", color="#94A3B8")
            ax.set_ylabel("Normalized mV", color="#94A3B8")
            ax.tick_params(colors="#94A3B8")
            ax.grid(color="#1E293B", linestyle="--", linewidth=0.6)
            ax.legend(facecolor="#182234", edgecolor="#334155", labelcolor="#F8FAFC", fontsize=9)
            plt.tight_layout()
            plt.savefig(PREVIEW_IMG, facecolor="#0A0E17")
            plt.close()
            preview_saved = True

    signals_arr = np.stack(signals_list, axis=0)
    hrv_arr = np.stack(hrv_list, axis=0)
    bin_arr = np.array(bin_labels, dtype=np.int64)
    cls_arr = np.array(class_labels, dtype=np.int64)

    np.savez(
        OUT_NPZ,
        signals=signals_arr,
        hrv=hrv_arr,
        binary_labels=bin_arr,
        class_labels=cls_arr,
        filenames=np.array(filenames),
    )
    print(f"Digitization complete! Signals shape: {signals_arr.shape}, HRV shape: {hrv_arr.shape}")
    print(f"Saved dataset to {OUT_NPZ}")
    print(f"Saved preview to {PREVIEW_IMG}")


if __name__ == "__main__":
    main()
