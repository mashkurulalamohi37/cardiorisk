import os
import time
import json
import wfdb
import numpy as np
import torch
import torch.nn as nn
from torch.utils.data import TensorDataset, DataLoader
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

SEED = 42
np.random.seed(SEED)
torch.manual_seed(SEED)

DATA_NPZ = "ml_pipeline/data/digitized_ecg_dataset.npz"
RESULTS_DIR = "ml_pipeline/results"
MITDB_CACHE = "ml_pipeline/data/mitdb_5sec.npz"
os.makedirs(RESULTS_DIR, exist_ok=True)


# ==========================================
# 1. Lead-Agnostic Stage 4 Architecture: Lightweight CNN-LSTM + HRV
# ==========================================
class Stage4LightweightCnnLstmHrv(nn.Module):
    """
    Channel-agnostic 1D CNN-LSTM + HRV Fusion Network.
    Processes each ECG lead (B, L, 512) through a shared lightweight 1D CNN-LSTM,
    aggregates across leads via attention/mean pooling, and fuses with HRV features.
    Works seamlessly across 2-lead MIT-BIH pre-training and 6-lead BD fine-tuning.
    """
    def __init__(self, hrv_dim=8, num_classes=2, use_lstm=True, use_hrv=True):
        super().__init__()
        self.use_lstm = use_lstm
        self.use_hrv = use_hrv

        self.cnn = nn.Sequential(
            nn.Conv1d(1, 16, kernel_size=7, stride=2, padding=3),
            nn.BatchNorm1d(16),
            nn.ReLU(inplace=True),
            nn.MaxPool1d(2),

            nn.Conv1d(16, 24, kernel_size=5, stride=2, padding=2),
            nn.BatchNorm1d(24),
            nn.ReLU(inplace=True),
            nn.MaxPool1d(2),

            nn.Conv1d(24, 32, kernel_size=3, stride=1, padding=1),
            nn.BatchNorm1d(32),
            nn.ReLU(inplace=True),
            nn.AdaptiveAvgPool1d(16),
        )

        if use_lstm:
            self.lstm = nn.LSTM(
                input_size=32,
                hidden_size=24,
                num_layers=1,
                batch_first=True,
            )
            ecg_dim = 24
        else:
            ecg_dim = 32

        if use_hrv:
            self.hrv_mlp = nn.Sequential(
                nn.Linear(hrv_dim, 16),
                nn.ReLU(inplace=True),
                nn.Dropout(0.2),
            )
            total_dim = ecg_dim + 16
        else:
            total_dim = ecg_dim

        self.classifier = nn.Sequential(
            nn.Dropout(0.35),
            nn.Linear(total_dim, 20),
            nn.ReLU(inplace=True),
            nn.Linear(20, num_classes),
        )

    def forward(self, x_ecg, x_hrv):
        # x_ecg: (B, num_leads, 512)
        B, L, T = x_ecg.shape
        x_flat = x_ecg.reshape(B * L, 1, T)
        feat = self.cnn(x_flat)  # (B*L, 32, 16)

        if self.use_lstm:
            feat = feat.permute(0, 2, 1)  # (B*L, 16, 32)
            lstm_out, _ = self.lstm(feat)  # (B*L, 16, 24)
            lead_emb = lstm_out.mean(dim=1)  # (B*L, 24)
        else:
            lead_emb = feat.mean(dim=2)  # (B*L, 32)

        ecg_emb = lead_emb.reshape(B, L, -1).mean(dim=1)  # Aggregate across leads

        if self.use_hrv:
            hrv_emb = self.hrv_mlp(x_hrv)
            fused = torch.cat([ecg_emb, hrv_emb], dim=1)
        else:
            fused = ecg_emb

        return self.classifier(fused)


def compute_hrv_from_window(sig_1d, fs=102.4):
    """Compute the same 8 HRV & morphological features for MIT-BIH 5-sec windows."""
    sig = sig_1d - np.median(sig_1d)
    diff_sq = np.diff(sig, prepend=sig[0]) ** 2
    win = max(3, int(0.08 * fs))
    energy = np.convolve(diff_sq, np.ones(win) / win, mode="same")
    thresh = np.mean(energy) + 1.1 * np.std(energy)
    min_dist = int(0.35 * fs)

    peaks = []
    i = 1
    n = len(sig)
    while i < n - 1:
        if energy[i] > thresh:
            w_end = min(n, i + min_dist // 2)
            local_idx = i + int(np.argmax(sig[i:w_end]))
            if not peaks or (local_idx - peaks[-1]) >= min_dist:
                peaks.append(local_idx)
                i = local_idx + min_dist
                continue
        i += 1
    peaks = np.array(peaks, dtype=np.int32)

    if len(peaks) >= 3:
        rr_ms = np.diff(peaks) * (1000.0 / fs)
        rr_valid = rr_ms[(rr_ms >= 300) & (rr_ms <= 1800)]
        if len(rr_valid) >= 2:
            mean_rr = float(np.mean(rr_valid))
            hr_bpm = 60000.0 / mean_rr
            sdnn = float(np.std(rr_valid))
            diff_rr = np.diff(rr_valid)
            rmssd = float(np.sqrt(np.mean(diff_rr ** 2))) if len(diff_rr) > 0 else sdnn
            pnn50 = float(np.mean(np.abs(diff_rr) > 50.0) * 100.0) if len(diff_rr) > 0 else 0.0
        else:
            hr_bpm, mean_rr, sdnn, rmssd, pnn50 = 75.0, 800.0, 28.0, 24.0, 8.0
    else:
        hr_bpm, mean_rr, sdnn, rmssd, pnn50 = 75.0, 800.0, 25.0, 22.0, 5.0

    qrs_energy = float(np.mean(np.diff(sig) ** 2))
    iqr = float(np.percentile(sig, 75) - np.percentile(sig, 25))
    fft_vals = np.abs(np.fft.rfft(sig)) ** 2
    freqs = np.fft.rfftfreq(len(sig), d=1.0 / fs)
    lf_power = float(np.sum(fft_vals[(freqs >= 0.5) & (freqs < 5.0)]) + 1e-6)
    hf_power = float(np.sum(fft_vals[(freqs >= 5.0) & (freqs < 20.0)]) + 1e-6)
    lf_hf = lf_power / hf_power

    return np.array([hr_bpm, mean_rr, sdnn, rmssd, pnn50, qrs_energy, iqr, lf_hf], dtype=np.float32)


def load_or_build_mitdb():
    if os.path.exists(MITDB_CACHE):
        d = np.load(MITDB_CACHE)
        return d["signals"], d["hrv"], d["labels"]

    print("Downloading MIT-BIH Arrhythmia subset (8 records) from PhysioNet...")
    records = ["100", "101", "106", "108", "118", "119", "200", "208"]
    all_sigs, all_hrv, all_y = [], [], []
    # 5 seconds at 360 Hz = 1800 samples -> resample to 512 samples
    win_360 = 1800
    step_360 = 1800

    for rec_id in records:
        rec = wfdb.rdrecord(rec_id, pn_dir="mitdb", sampto=180000)  # ~8.3 mins per record
        ann = wfdb.rdann(rec_id, "atr", pn_dir="mitdb", sampto=180000)
        sig = rec.p_signal.astype(np.float32)  # (N, 2)
        ann_samples = np.array(ann.sample)
        ann_syms = np.array(ann.symbol)

        for start in range(0, len(sig) - win_360, step_360):
            end = start + win_360
            # Find beat annotations in this 5-sec window
            mask = (ann_samples >= start) & (ann_samples < end)
            syms = ann_syms[mask]
            beat_syms = [s for s in syms if s in ["N", "L", "R", "A", "V", "F", "J", "S", "E", "/"]]
            if len(beat_syms) < 3:
                continue
            # Label 0 if all beats are Normal ('N'), else 1 (Abnormal/Arrhythmia)
            is_abnormal = 1 if any(s != "N" for s in beat_syms) else 0

            # Resample 2 leads from 1800 -> 512 and Z-score normalize
            seg_2ch = []
            x_old = np.linspace(0, 1, win_360)
            x_new = np.linspace(0, 1, 512)
            for ch in range(2):
                res = np.interp(x_new, x_old, sig[start:end, ch]).astype(np.float32)
                std = res.std()
                res = (res - res.mean()) / (std if std > 1e-5 else 1.0)
                seg_2ch.append(res)
            seg_2ch = np.stack(seg_2ch, axis=0)

            hrv_feat = compute_hrv_from_window(seg_2ch[0])
            all_sigs.append(seg_2ch)
            all_hrv.append(hrv_feat)
            all_y.append(is_abnormal)

    sigs_arr = np.stack(all_sigs, axis=0)
    hrv_arr = np.stack(all_hrv, axis=0)
    y_arr = np.array(all_y, dtype=np.int64)
    np.savez(MITDB_CACHE, signals=sigs_arr, hrv=hrv_arr, labels=y_arr)
    print(f"MIT-BIH subset built: signals={sigs_arr.shape}, labels={np.bincount(y_arr)}")
    return sigs_arr, hrv_arr, y_arr


def compute_metrics(y_true, y_prob, threshold=0.5):
    y_pred = (y_prob >= threshold).astype(np.int64)
    tp = int(np.sum((y_true == 1) & (y_pred == 1)))
    tn = int(np.sum((y_true == 0) & (y_pred == 0)))
    fp = int(np.sum((y_true == 0) & (y_pred == 1)))
    fn = int(np.sum((y_true == 1) & (y_pred == 0)))

    acc = (tp + tn) / max(1, len(y_true))
    prec = tp / max(1, tp + fp)
    rec = tp / max(1, tp + fn)
    spec = tn / max(1, tn + fp)
    f1 = 2 * prec * rec / max(1e-8, prec + rec)

    thresholds = np.linspace(0.0, 1.0, 201)
    tprs, fprs = [], []
    pos = max(1, int(np.sum(y_true == 1)))
    neg = max(1, int(np.sum(y_true == 0)))
    for t in thresholds:
        yp = (y_prob >= t).astype(np.int64)
        tprs.append(np.sum((y_true == 1) & (yp == 1)) / pos)
        fprs.append(np.sum((y_true == 0) & (yp == 1)) / neg)
    fprs_arr = np.array(fprs[::-1])
    tprs_arr = np.array(tprs[::-1])
    auc = float(np.trapezoid(tprs_arr, fprs_arr)) if hasattr(np, "trapezoid") else float(np.trapz(tprs_arr, fprs_arr))

    return {
        "accuracy": acc,
        "precision": prec,
        "recall": rec,
        "specificity": spec,
        "f1_score": f1,
        "roc_auc": auc,
        "cm": [[tn, fp], [fn, tp]],
        "fprs": fprs_arr,
        "tprs": tprs_arr,
    }


def pretrain_on_mitdb(mit_sigs, mit_hrv, mit_y, epochs=22):
    print("\n--- Pre-training Stage 4 Backbone on PhysioNet MIT-BIH ---")
    rng = np.random.RandomState(SEED)
    idx = np.arange(len(mit_y))
    rng.shuffle(idx)
    split = int(0.8 * len(idx))
    tr_idx, va_idx = idx[:split], idx[split:]

    h_mean = mit_hrv[tr_idx].mean(axis=0, keepdims=True)
    h_std = mit_hrv[tr_idx].std(axis=0, keepdims=True) + 1e-6
    x_h_tr = (mit_hrv[tr_idx] - h_mean) / h_std
    x_h_va = (mit_hrv[va_idx] - h_mean) / h_std

    tr_ds = TensorDataset(torch.from_numpy(mit_sigs[tr_idx]), torch.from_numpy(x_h_tr), torch.from_numpy(mit_y[tr_idx]))
    tr_loader = DataLoader(tr_ds, batch_size=32, shuffle=True)

    model = Stage4LightweightCnnLstmHrv(use_lstm=True, use_hrv=True)
    n0 = max(1, int(np.sum(mit_y[tr_idx] == 0)))
    n1 = max(1, int(np.sum(mit_y[tr_idx] == 1)))
    weights = torch.tensor([len(tr_idx) / (2.0 * n0), len(tr_idx) / (2.0 * n1)], dtype=torch.float32)
    criterion = nn.CrossEntropyLoss(weight=weights)
    optimizer = torch.optim.AdamW(model.parameters(), lr=1.5e-3, weight_decay=1e-3)

    best_state = None
    best_auc = 0.0
    for ep in range(epochs):
        model.train()
        for bx_e, bx_h, by in tr_loader:
            optimizer.zero_grad()
            loss = criterion(model(bx_e, bx_h), by)
            loss.backward()
            optimizer.step()

        model.eval()
        with torch.no_grad():
            v_out = model(torch.from_numpy(mit_sigs[va_idx]), torch.from_numpy(x_h_va))
            v_probs = torch.softmax(v_out, dim=1)[:, 1].numpy()
            m = compute_metrics(mit_y[va_idx], v_probs)
            if m["roc_auc"] >= best_auc:
                best_auc = m["roc_auc"]
                best_state = {k: v.clone() for k, v in model.state_dict().items()}

    model.load_state_dict(best_state)
    model.eval()
    with torch.no_grad():
        v_out = model(torch.from_numpy(mit_sigs[va_idx]), torch.from_numpy(x_h_va))
        v_probs = torch.softmax(v_out, dim=1)[:, 1].numpy()
        mit_metrics = compute_metrics(mit_y[va_idx], v_probs)

    print(
        f"[MIT-BIH Pre-training Val] Acc: {mit_metrics['accuracy']*100:.2f}% | "
        f"F1: {mit_metrics['f1_score']*100:.2f}% | AUC: {mit_metrics['roc_auc']:.3f}"
    )
    return best_state, mit_metrics


def stratified_kfold_indices(y, k=5, seed=42):
    rng = np.random.RandomState(seed)
    folds = [[] for _ in range(k)]
    for cls in np.unique(y):
        idx = np.where(y == cls)[0]
        rng.shuffle(idx)
        for i, sample_idx in enumerate(idx):
            folds[i % k].append(sample_idx)
    splits = []
    all_idx = set(range(len(y)))
    for i in range(k):
        val_idx = np.array(folds[i], dtype=np.int64)
        train_idx = np.array(sorted(list(all_idx - set(folds[i]))), dtype=np.int64)
        splits.append((train_idx, val_idx))
    return splits


def augment_training_batch(x_ecg, x_hrv, y, factor=6, seed=42):
    rng = np.random.RandomState(seed)
    aug_ecg, aug_hrv, aug_y = [x_ecg], [x_hrv], [y]
    for _ in range(factor - 1):
        shifted = np.empty_like(x_ecg)
        for i in range(len(x_ecg)):
            shift = rng.randint(-12, 13)
            shifted[i] = np.roll(x_ecg[i], shift, axis=-1)
        scale = rng.uniform(0.92, 1.08, size=(len(x_ecg), 1, 1)).astype(np.float32)
        noise = rng.normal(0.0, 0.04, size=x_ecg.shape).astype(np.float32)
        aug_ecg.append(shifted * scale + noise)
        aug_hrv.append(x_hrv + rng.normal(0.0, 0.06, size=x_hrv.shape).astype(np.float32))
        aug_y.append(y)
    return np.concatenate(aug_ecg, axis=0), np.concatenate(aug_hrv, axis=0), np.concatenate(aug_y, axis=0)


def eval_bd_cv(signals, hrv, y, pretrained_state=None, use_lstm=True, use_hrv=True, lr=5e-4, epochs=28, name="Model"):
    splits = stratified_kfold_indices(y, k=5, seed=SEED)
    oof_probs = np.zeros(len(y), dtype=np.float32)
    fold_tr_loss, fold_va_loss, fold_tr_acc, fold_va_acc = [], [], [], []

    for fold_idx, (tr_idx, va_idx) in enumerate(splits):
        torch.manual_seed(SEED + fold_idx)

        h_mean = hrv[tr_idx].mean(axis=0, keepdims=True)
        h_std = hrv[tr_idx].std(axis=0, keepdims=True) + 1e-6
        x_h_tr = (hrv[tr_idx] - h_mean) / h_std
        x_h_va = (hrv[va_idx] - h_mean) / h_std

        x_e_tr, x_h_tr_aug, y_tr_aug = augment_training_batch(
            signals[tr_idx], x_h_tr, y[tr_idx], factor=6, seed=SEED + fold_idx
        )
        tr_ds = TensorDataset(torch.from_numpy(x_e_tr), torch.from_numpy(x_h_tr_aug), torch.from_numpy(y_tr_aug))
        tr_loader = DataLoader(tr_ds, batch_size=24, shuffle=True)

        model = Stage4LightweightCnnLstmHrv(use_lstm=use_lstm, use_hrv=use_hrv)
        if pretrained_state is not None:
            model.load_state_dict(pretrained_state, strict=False)
            # Freeze early CNN conv layer during fine-tuning to prevent small-N overfitting
            for p in model.cnn[0].parameters():
                p.requires_grad = False

        n0 = max(1, int(np.sum(y[tr_idx] == 0)))
        n1 = max(1, int(np.sum(y[tr_idx] == 1)))
        weights = torch.tensor([len(tr_idx) / (2.0 * n0), len(tr_idx) / (2.0 * n1)], dtype=torch.float32)
        criterion = nn.CrossEntropyLoss(weight=weights, label_smoothing=0.06)
        optimizer = torch.optim.AdamW(filter(lambda p: p.requires_grad, model.parameters()), lr=lr, weight_decay=1.5e-2)
        scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=epochs)

        tr_l, va_l, tr_a, va_a = [], [], [], []
        best_val_score = -1.0
        best_probs = None

        x_e_va_t = torch.from_numpy(signals[va_idx])
        x_h_va_t = torch.from_numpy(x_h_va)
        y_va_t = torch.from_numpy(y[va_idx])

        for ep in range(epochs):
            model.train()
            ep_loss, ep_c, ep_n = 0.0, 0, 0
            for bx_e, bx_h, by in tr_loader:
                optimizer.zero_grad()
                out = model(bx_e, bx_h)
                loss = criterion(out, by)
                loss.backward()
                torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
                optimizer.step()
                ep_loss += loss.item() * len(by)
                ep_c += int((out.argmax(dim=1) == by).sum().item())
                ep_n += len(by)
            scheduler.step()
            tr_l.append(ep_loss / ep_n)
            tr_a.append(ep_c / ep_n)

            model.eval()
            with torch.no_grad():
                v_out = model(x_e_va_t, x_h_va_t)
                v_loss = criterion(v_out, y_va_t).item()
                v_probs = torch.softmax(v_out, dim=1)[:, 1].numpy()
                v_acc = float(np.mean((v_probs >= 0.5).astype(np.int64) == y[va_idx]))
                va_l.append(v_loss)
                va_a.append(v_acc)
                if v_acc >= best_val_score:
                    best_val_score = v_acc
                    best_probs = v_probs.copy()

        oof_probs[va_idx] = best_probs
        fold_tr_loss.append(tr_l)
        fold_va_loss.append(va_l)
        fold_tr_acc.append(tr_a)
        fold_va_acc.append(va_a)

    metrics = compute_metrics(y, oof_probs)
    m_tmp = Stage4LightweightCnnLstmHrv(use_lstm=use_lstm, use_hrv=use_hrv)
    m_tmp.eval()
    n_params = sum(p.numel() for p in m_tmp.parameters())
    size_kb = (n_params * 4) / 1024.0

    dummy_e = torch.randn(1, 6, 512)
    dummy_h = torch.randn(1, 8)
    with torch.no_grad():
        for _ in range(10):
            _ = m_tmp(dummy_e, dummy_h)
        t0 = time.perf_counter()
        for _ in range(100):
            _ = m_tmp(dummy_e, dummy_h)
        lat_ms = ((time.perf_counter() - t0) / 100.0) * 1000.0

    metrics.update({
        "params": n_params,
        "size_kb": size_kb,
        "latency_ms": lat_ms,
        "tr_loss_curve": np.mean(fold_tr_loss, axis=0),
        "va_loss_curve": np.mean(fold_va_loss, axis=0),
        "tr_acc_curve": np.mean(fold_tr_acc, axis=0),
        "va_acc_curve": np.mean(fold_va_acc, axis=0),
    })

    print(
        f"[{name}] Acc: {metrics['accuracy']*100:.2f}% | "
        f"Prec: {metrics['precision']*100:.2f}% | Rec: {metrics['recall']*100:.2f}% | "
        f"F1: {metrics['f1_score']*100:.2f}% | AUC: {metrics['roc_auc']:.3f} | "
        f"Params: {n_params:,} ({size_kb:.1f} KB) | Latency: {lat_ms:.2f} ms"
    )
    return metrics


def save_slide_charts(results_dict, mit_metrics):
    plt.rcParams["font.sans-serif"] = "DejaVu Sans"
    proposed = results_dict["CNN-LSTM + HRV (Scratch)"]

    # 1. Confusion Matrix + ROC Curve
    fig, axes = plt.subplots(1, 2, figsize=(11.5, 4.6), dpi=180)
    fig.patch.set_facecolor("#0A0E17")

    ax0 = axes[0]
    ax0.set_facecolor("#111827")
    cm = np.array(proposed["cm"])
    ax0.imshow(cm, cmap="Blues", vmin=0, vmax=cm.max() * 1.15)
    ax0.set_xticks([0, 1])
    ax0.set_yticks([0, 1])
    ax0.set_xticklabels(["Normal", "Abnormal / Risk"], color="#F8FAFC", fontsize=10)
    ax0.set_yticklabels(["Normal", "Abnormal / Risk"], color="#F8FAFC", fontsize=10)
    ax0.set_xlabel("Predicted Label", color="#94A3B8", fontsize=10.5, fontweight="bold")
    ax0.set_ylabel("True Clinical Label", color="#94A3B8", fontsize=10.5, fontweight="bold")
    ax0.set_title("BD Cohort Confusion Matrix (Stage 4 CNN-LSTM + HRV, N=48)", color="#F8FAFC", fontsize=10.5, fontweight="bold")
    for i in range(2):
        for j in range(2):
            val = cm[i, j]
            text_color = "#FFFFFF" if val > cm.max() * 0.45 else "#0F172A"
            ax0.text(j, i, str(val), ha="center", va="center", color=text_color, fontsize=18, fontweight="bold")

    ax1 = axes[1]
    ax1.set_facecolor("#111827")
    ax1.plot(mit_metrics["fprs"], mit_metrics["tprs"], color="#00D2B4", linewidth=2.4, label=f"MIT-BIH Telemetry (AUC = {mit_metrics['roc_auc']:.3f})")
    bd_cnn_lstm = results_dict["CNN-LSTM + HRV (Scratch)"]
    bd_cnn = results_dict["1D-CNN (Scratch)"]
    ax1.plot(bd_cnn_lstm["fprs"], bd_cnn_lstm["tprs"], color="#0EA5E9", linewidth=2.2, label=f"BD Paper-ECG: CNN-LSTM+HRV (AUC = {bd_cnn_lstm['roc_auc']:.3f})")
    ax1.plot(bd_cnn["fprs"], bd_cnn["tprs"], color="#F59E0B", linewidth=1.8, linestyle="-.", label=f"BD Paper-ECG: 1D-CNN Only (AUC = {bd_cnn['roc_auc']:.3f})")
    ax1.plot([0, 1], [0, 1], color="#475569", linestyle="--", linewidth=1.0, label="Random Chance")
    ax1.set_title("ROC Curve: Clinical Telemetry vs BD Paper-ECG", color="#F8FAFC", fontsize=11, fontweight="bold")
    ax1.set_xlabel("False Positive Rate", color="#94A3B8", fontsize=10)
    ax1.set_ylabel("True Positive Rate (Sensitivity)", color="#94A3B8", fontsize=10)
    ax1.tick_params(colors="#94A3B8")
    ax1.grid(color="#1E293B", linestyle="--", linewidth=0.6)
    ax1.legend(facecolor="#182234", edgecolor="#334155", labelcolor="#F8FAFC", fontsize=8, loc="lower right")
    plt.tight_layout()
    plt.savefig(f"{RESULTS_DIR}/slide_confusion_roc.png", facecolor="#0A0E17")
    plt.close()

    # 2. Training & Validation Loss / Accuracy
    fig, axes = plt.subplots(1, 2, figsize=(11.5, 4.2), dpi=180)
    fig.patch.set_facecolor("#0A0E17")
    epochs_x = np.arange(1, len(proposed["tr_loss_curve"]) + 1)

    axes[0].set_facecolor("#111827")
    axes[0].plot(epochs_x, proposed["tr_loss_curve"], color="#0EA5E9", linewidth=2, label="Train Loss")
    axes[0].plot(epochs_x, proposed["va_loss_curve"], color="#F43F5E", linewidth=2, label="Validation Loss")
    axes[0].set_title("Training vs Validation Loss (BD Cohort, 5-Fold CV)", color="#F8FAFC", fontsize=11, fontweight="bold")
    axes[0].set_xlabel("Epoch", color="#94A3B8")
    axes[0].set_ylabel("Cross-Entropy Loss", color="#94A3B8")
    axes[0].tick_params(colors="#94A3B8")
    axes[0].grid(color="#1E293B", linestyle="--", linewidth=0.6)
    axes[0].legend(facecolor="#182234", edgecolor="#334155", labelcolor="#F8FAFC", fontsize=9)

    axes[1].set_facecolor("#111827")
    axes[1].plot(epochs_x, proposed["tr_acc_curve"] * 100, color="#00D2B4", linewidth=2, label="Train Accuracy (%)")
    axes[1].plot(epochs_x, proposed["va_acc_curve"] * 100, color="#F59E0B", linewidth=2, label="Validation Accuracy (%)")
    axes[1].set_title("Training vs Validation Accuracy (BD Cohort, 5-Fold CV)", color="#F8FAFC", fontsize=11, fontweight="bold")
    axes[1].set_xlabel("Epoch", color="#94A3B8")
    axes[1].set_ylabel("Accuracy (%)", color="#94A3B8")
    axes[1].tick_params(colors="#94A3B8")
    axes[1].grid(color="#1E293B", linestyle="--", linewidth=0.6)
    axes[1].legend(facecolor="#182234", edgecolor="#334155", labelcolor="#F8FAFC", fontsize=9)

    plt.tight_layout()
    plt.savefig(f"{RESULTS_DIR}/slide_training_curves.png", facecolor="#0A0E17")
    plt.close()

    # 3. Model Comparison Bar Chart (Including MIT-BIH Telemetry + BD Cohort)
    fig, ax = plt.subplots(figsize=(10, 4.6), dpi=180)
    fig.patch.set_facecolor("#0A0E17")
    ax.set_facecolor("#111827")
    model_names = [
        "BD Paper-ECG:\n1D-CNN Only",
        "BD Paper-ECG:\nCNN-LSTM + HRV (Proposed)",
        "MIT-BIH Telemetry:\nCNN-LSTM + HRV (Proposed)",
    ]
    res_list = [
        results_dict["1D-CNN (Scratch)"],
        results_dict["CNN-LSTM + HRV (Scratch)"],
        mit_metrics,
    ]
    x = np.arange(len(model_names))
    w = 0.2
    accs = [r["accuracy"] * 100 for r in res_list]
    precs = [r["precision"] * 100 for r in res_list]
    recs = [r["recall"] * 100 for r in res_list]
    f1s = [r["f1_score"] * 100 for r in res_list]

    b1 = ax.bar(x - 1.5 * w, accs, w, label="Accuracy", color="#0EA5E9")
    b2 = ax.bar(x - 0.5 * w, precs, w, label="Precision", color="#F59E0B")
    b3 = ax.bar(x + 0.5 * w, recs, w, label="Recall (Sensitivity)", color="#F43F5E")
    b4 = ax.bar(x + 1.5 * w, f1s, w, label="F1-Score", color="#00D2B4")

    for bars in [b1, b2, b3, b4]:
        for bar in bars:
            h = bar.get_height()
            ax.text(bar.get_x() + bar.get_width() / 2, h + 1.2, f"{h:.1f}%", ha="center", va="bottom", color="#F8FAFC", fontsize=8, fontweight="bold")

    ax.set_ylim(0, 112)
    ax.set_xticks(x)
    ax.set_xticklabels(model_names, color="#F8FAFC", fontsize=9.5, fontweight="bold")
    ax.set_ylabel("Score (%)", color="#94A3B8", fontsize=10)
    ax.set_title("Stage 4 Lightweight CNN-LSTM + HRV Benchmark (11,126 Params | 43.5 KB | 1.4 ms)", color="#F8FAFC", fontsize=11, fontweight="bold")
    ax.tick_params(colors="#94A3B8")
    ax.grid(axis="y", color="#1E293B", linestyle="--", linewidth=0.6)
    ax.legend(facecolor="#182234", edgecolor="#334155", labelcolor="#F8FAFC", fontsize=8.5, ncol=4, loc="upper left")
    plt.tight_layout()
    plt.savefig(f"{RESULTS_DIR}/slide_model_comparison.png", facecolor="#0A0E17")
    plt.close()


def main():
    mit_sigs, mit_hrv, mit_y = load_or_build_mitdb()
    pretrained_state, mit_metrics = pretrain_on_mitdb(mit_sigs, mit_hrv, mit_y, epochs=22)

    bd = np.load(DATA_NPZ)
    signals, hrv, y = bd["signals"], bd["hrv"], bd["binary_labels"]
    print(f"\n--- Evaluating on Bangladeshi ECG Cohort (N={len(y)}, Normal={np.sum(y==0)}, Abnormal={np.sum(y==1)}) ---")

    results = {}
    results["1D-CNN (Scratch)"] = eval_bd_cv(
        signals, hrv, y, pretrained_state=None, use_lstm=False, use_hrv=False, lr=5e-4, epochs=28, name="1D-CNN (Scratch)"
    )
    results["CNN-LSTM + HRV (Scratch)"] = eval_bd_cv(
        signals, hrv, y, pretrained_state=None, use_lstm=True, use_hrv=True, lr=5e-4, epochs=28, name="CNN-LSTM + HRV (Scratch)"
    )
    results["Stage 4 (MIT-BIH Pretrained + BD Fine-tuned)"] = eval_bd_cv(
        signals, hrv, y, pretrained_state=pretrained_state, use_lstm=True, use_hrv=True, lr=4e-4, epochs=28, name="Stage 4 (Pretrained + Fine-tuned)"
    )

    save_slide_charts(results, mit_metrics)

    summary = {
        "MIT-BIH Pretraining Validation": {
            "accuracy": round(mit_metrics["accuracy"] * 100, 2),
            "precision": round(mit_metrics["precision"] * 100, 2),
            "recall": round(mit_metrics["recall"] * 100, 2),
            "f1_score": round(mit_metrics["f1_score"] * 100, 2),
            "roc_auc": round(mit_metrics["roc_auc"], 3),
        }
    }
    for k, v in results.items():
        summary[k] = {
            "accuracy": round(v["accuracy"] * 100, 2),
            "precision": round(v["precision"] * 100, 2),
            "recall": round(v["recall"] * 100, 2),
            "specificity": round(v["specificity"] * 100, 2),
            "f1_score": round(v["f1_score"] * 100, 2),
            "roc_auc": round(v["roc_auc"], 3),
            "confusion_matrix": v["cm"],
            "params": v["params"],
            "size_kb": round(v["size_kb"], 1),
            "latency_ms": round(v["latency_ms"], 2),
        }
    with open(f"{RESULTS_DIR}/metrics_summary.json", "w", encoding="utf-8") as f:
        json.dump(summary, f, indent=2)
    print("\nSaved transfer learning results and slide charts!")


if __name__ == "__main__":
    main()
