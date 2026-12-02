import os
import time
import json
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
os.makedirs(RESULTS_DIR, exist_ok=True)


# ==========================================
# 1. Stage 4 Architecture: Lightweight CNN-LSTM + HRV
# ==========================================
class LightweightCnnLstmHrv(nn.Module):
    def __init__(self, in_channels=6, hrv_dim=8, num_classes=2, use_lstm=True, use_hrv=True):
        super().__init__()
        self.use_lstm = use_lstm
        self.use_hrv = use_hrv

        self.cnn = nn.Sequential(
            nn.Conv1d(in_channels, 12, kernel_size=7, stride=2, padding=3),
            nn.BatchNorm1d(12),
            nn.ReLU(inplace=True),
            nn.MaxPool1d(2),
            nn.Dropout(0.15),

            nn.Conv1d(12, 24, kernel_size=5, stride=2, padding=2),
            nn.BatchNorm1d(24),
            nn.ReLU(inplace=True),
            nn.MaxPool1d(2),
            nn.Dropout(0.20),

            nn.Conv1d(24, 32, kernel_size=3, stride=1, padding=1),
            nn.BatchNorm1d(32),
            nn.ReLU(inplace=True),
            nn.AdaptiveAvgPool1d(16),
        )

        if use_lstm:
            self.lstm = nn.LSTM(
                input_size=32,
                hidden_size=16,
                num_layers=1,
                batch_first=True,
                bidirectional=False,
            )
            ecg_feat_dim = 16
        else:
            ecg_feat_dim = 32

        if use_hrv:
            self.hrv_mlp = nn.Sequential(
                nn.Linear(hrv_dim, 12),
                nn.ReLU(inplace=True),
                nn.Dropout(0.25),
            )
            total_dim = ecg_feat_dim + 12
        else:
            total_dim = ecg_feat_dim

        self.classifier = nn.Sequential(
            nn.Dropout(0.45),
            nn.Linear(total_dim, 16),
            nn.ReLU(inplace=True),
            nn.Dropout(0.25),
            nn.Linear(16, num_classes),
        )

    def forward(self, x_ecg, x_hrv):
        feat = self.cnn(x_ecg)  # (B, 32, 16)
        if self.use_lstm:
            feat = feat.permute(0, 2, 1)  # (B, 16, 32)
            lstm_out, _ = self.lstm(feat)  # (B, 16, 16)
            ecg_emb = lstm_out.mean(dim=1)
        else:
            ecg_emb = feat.mean(dim=2)

        if self.use_hrv:
            hrv_emb = self.hrv_mlp(x_hrv)
            fused = torch.cat([ecg_emb, hrv_emb], dim=1)
        else:
            fused = ecg_emb

        return self.classifier(fused)


class HrvOnlyMlp(nn.Module):
    def __init__(self, hrv_dim=8, num_classes=2):
        super().__init__()
        self.net = nn.Sequential(
            nn.Linear(hrv_dim, 16),
            nn.ReLU(inplace=True),
            nn.Dropout(0.3),
            nn.Linear(16, 12),
            nn.ReLU(inplace=True),
            nn.Linear(12, num_classes),
        )

    def forward(self, x_ecg, x_hrv):
        return self.net(x_hrv)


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
    aug_ecg = [x_ecg]
    aug_hrv = [x_hrv]
    aug_y = [y]

    for _ in range(factor - 1):
        shifted = np.empty_like(x_ecg)
        for i in range(len(x_ecg)):
            shift = rng.randint(-15, 16)
            shifted[i] = np.roll(x_ecg[i], shift, axis=-1)
        scale = rng.uniform(0.90, 1.10, size=(len(x_ecg), 1, 1)).astype(np.float32)
        noise = rng.normal(0.0, 0.05, size=x_ecg.shape).astype(np.float32)
        ecg_new = shifted * scale + noise
        hrv_new = x_hrv + rng.normal(0.0, 0.08, size=x_hrv.shape).astype(np.float32)

        aug_ecg.append(ecg_new)
        aug_hrv.append(hrv_new)
        aug_y.append(y)

    return np.concatenate(aug_ecg, axis=0), np.concatenate(aug_hrv, axis=0), np.concatenate(aug_y, axis=0)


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


def run_cv_experiment(model_fn, signals, hrv, y, epochs=30, lr=4e-4, name="Model"):
    splits = stratified_kfold_indices(y, k=5, seed=SEED)
    oof_probs = np.zeros(len(y), dtype=np.float32)
    fold_train_losses, fold_val_losses = [], []
    fold_train_accs, fold_val_accs = [], []

    for fold_idx, (tr_idx, va_idx) in enumerate(splits):
        torch.manual_seed(SEED + fold_idx)

        hrv_mean = hrv[tr_idx].mean(axis=0, keepdims=True)
        hrv_std = hrv[tr_idx].std(axis=0, keepdims=True) + 1e-6
        x_hrv_tr = (hrv[tr_idx] - hrv_mean) / hrv_std
        x_hrv_va = (hrv[va_idx] - hrv_mean) / hrv_std

        x_ecg_tr, x_hrv_tr_aug, y_tr_aug = augment_training_batch(
            signals[tr_idx], x_hrv_tr, y[tr_idx], factor=6, seed=SEED + fold_idx
        )

        train_ds = TensorDataset(
            torch.from_numpy(x_ecg_tr),
            torch.from_numpy(x_hrv_tr_aug),
            torch.from_numpy(y_tr_aug),
        )
        train_loader = DataLoader(train_ds, batch_size=24, shuffle=True)

        x_ecg_va_t = torch.from_numpy(signals[va_idx])
        x_hrv_va_t = torch.from_numpy(x_hrv_va)
        y_va_t = torch.from_numpy(y[va_idx])

        model = model_fn()
        n0 = max(1, int(np.sum(y[tr_idx] == 0)))
        n1 = max(1, int(np.sum(y[tr_idx] == 1)))
        weights = torch.tensor([len(tr_idx) / (2.0 * n0), len(tr_idx) / (2.0 * n1)], dtype=torch.float32)
        criterion = nn.CrossEntropyLoss(weight=weights, label_smoothing=0.08)
        optimizer = torch.optim.AdamW(model.parameters(), lr=lr, weight_decay=2e-2)
        scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=epochs)

        tr_losses, va_losses, tr_accs, va_accs = [], [], [], []
        best_val_loss = float("inf")
        best_probs = None

        for ep in range(epochs):
            model.train()
            ep_loss, ep_correct, ep_total = 0.0, 0, 0
            for bx_e, bx_h, by in train_loader:
                optimizer.zero_grad()
                out = model(bx_e, bx_h)
                loss = criterion(out, by)
                loss.backward()
                torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
                optimizer.step()
                ep_loss += loss.item() * len(by)
                ep_correct += int((out.argmax(dim=1) == by).sum().item())
                ep_total += len(by)
            scheduler.step()

            tr_losses.append(ep_loss / ep_total)
            tr_accs.append(ep_correct / ep_total)

            model.eval()
            with torch.no_grad():
                v_out = model(x_ecg_va_t, x_hrv_va_t)
                v_loss = criterion(v_out, y_va_t).item()
                v_probs = torch.softmax(v_out, dim=1)[:, 1].numpy()
                v_acc = float(np.mean((v_probs >= 0.5).astype(np.int64) == y[va_idx]))
                va_losses.append(v_loss)
                va_accs.append(v_acc)

                if v_loss < best_val_loss:
                    best_val_loss = v_loss
                    best_probs = v_probs.copy()

        oof_probs[va_idx] = best_probs
        fold_train_losses.append(tr_losses)
        fold_val_losses.append(va_losses)
        fold_train_accs.append(tr_accs)
        fold_val_accs.append(va_accs)

    metrics = compute_metrics(y, oof_probs)
    sample_model = model_fn()
    sample_model.eval()
    n_params = sum(p.numel() for p in sample_model.parameters())
    size_kb = (n_params * 4) / 1024.0

    dummy_ecg = torch.randn(1, 6, 512)
    dummy_hrv = torch.randn(1, 8)
    with torch.no_grad():
        for _ in range(10):
            _ = sample_model(dummy_ecg, dummy_hrv)
        t0 = time.perf_counter()
        for _ in range(100):
            _ = sample_model(dummy_ecg, dummy_hrv)
        latency_ms = ((time.perf_counter() - t0) / 100.0) * 1000.0

    metrics["params"] = n_params
    metrics["size_kb"] = size_kb
    metrics["latency_ms"] = latency_ms
    metrics["tr_loss_curve"] = np.mean(fold_train_losses, axis=0)
    metrics["va_loss_curve"] = np.mean(fold_val_losses, axis=0)
    metrics["tr_acc_curve"] = np.mean(fold_train_accs, axis=0)
    metrics["va_acc_curve"] = np.mean(fold_val_accs, axis=0)

    print(
        f"[{name}] Acc: {metrics['accuracy']*100:.2f}% | "
        f"Prec: {metrics['precision']*100:.2f}% | Rec: {metrics['recall']*100:.2f}% | "
        f"F1: {metrics['f1_score']*100:.2f}% | AUC: {metrics['roc_auc']:.3f} | "
        f"Params: {n_params:,} ({size_kb:.1f} KB) | Latency: {latency_ms:.2f} ms"
    )
    return metrics


def save_slide_charts(results_dict):
    plt.rcParams["font.sans-serif"] = "DejaVu Sans"

    # Pick best deep model for confusion matrix & training curves
    proposed = results_dict["Stage 4: CNN-LSTM + HRV"]
    fig, axes = plt.subplots(1, 2, figsize=(11, 4.5), dpi=180)
    fig.patch.set_facecolor("#0A0E17")

    # Left: High-contrast Confusion Matrix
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
    ax0.set_title("Confusion Matrix (5-Fold CV, N=48)", color="#F8FAFC", fontsize=11.5, fontweight="bold")
    for i in range(2):
        for j in range(2):
            val = cm[i, j]
            text_color = "#FFFFFF" if val > cm.max() * 0.45 else "#0F172A"
            ax0.text(j, i, str(val), ha="center", va="center", color=text_color, fontsize=18, fontweight="bold")

    # Right: ROC Curves
    ax1 = axes[1]
    ax1.set_facecolor("#111827")
    colors = ["#F59E0B", "#0EA5E9", "#00D2B4"]
    for (name, res), c in zip(results_dict.items(), colors):
        ax1.plot(res["fprs"], res["tprs"], color=c, linewidth=2.2, label=f"{name} (AUC = {res['roc_auc']:.3f})")
    ax1.plot([0, 1], [0, 1], color="#475569", linestyle="--", linewidth=1.0, label="Random Chance")
    ax1.set_title("ROC Curve Comparison (Stage 4 Ablation)", color="#F8FAFC", fontsize=11.5, fontweight="bold")
    ax1.set_xlabel("False Positive Rate", color="#94A3B8", fontsize=10)
    ax1.set_ylabel("True Positive Rate (Sensitivity)", color="#94A3B8", fontsize=10)
    ax1.tick_params(colors="#94A3B8")
    ax1.grid(color="#1E293B", linestyle="--", linewidth=0.6)
    ax1.legend(facecolor="#182234", edgecolor="#334155", labelcolor="#F8FAFC", fontsize=8.5, loc="lower right")

    plt.tight_layout()
    plt.savefig(f"{RESULTS_DIR}/slide_confusion_roc.png", facecolor="#0A0E17")
    plt.close()

    # 2. Training & Validation Loss / Accuracy
    fig, axes = plt.subplots(1, 2, figsize=(11, 4.2), dpi=180)
    fig.patch.set_facecolor("#0A0E17")
    epochs_x = np.arange(1, len(proposed["tr_loss_curve"]) + 1)

    axes[0].set_facecolor("#111827")
    axes[0].plot(epochs_x, proposed["tr_loss_curve"], color="#0EA5E9", linewidth=2, label="Train Loss")
    axes[0].plot(epochs_x, proposed["va_loss_curve"], color="#F43F5E", linewidth=2, label="Validation Loss")
    axes[0].set_title("Training vs Validation Loss (CNN-LSTM + HRV)", color="#F8FAFC", fontsize=11, fontweight="bold")
    axes[0].set_xlabel("Epoch", color="#94A3B8")
    axes[0].set_ylabel("Cross-Entropy Loss", color="#94A3B8")
    axes[0].tick_params(colors="#94A3B8")
    axes[0].grid(color="#1E293B", linestyle="--", linewidth=0.6)
    axes[0].legend(facecolor="#182234", edgecolor="#334155", labelcolor="#F8FAFC", fontsize=9)

    axes[1].set_facecolor("#111827")
    axes[1].plot(epochs_x, proposed["tr_acc_curve"] * 100, color="#00D2B4", linewidth=2, label="Train Accuracy (%)")
    axes[1].plot(epochs_x, proposed["va_acc_curve"] * 100, color="#F59E0B", linewidth=2, label="Validation Accuracy (%)")
    axes[1].set_title("Training vs Validation Accuracy", color="#F8FAFC", fontsize=11, fontweight="bold")
    axes[1].set_xlabel("Epoch", color="#94A3B8")
    axes[1].set_ylabel("Accuracy (%)", color="#94A3B8")
    axes[1].tick_params(colors="#94A3B8")
    axes[1].grid(color="#1E293B", linestyle="--", linewidth=0.6)
    axes[1].legend(facecolor="#182234", edgecolor="#334155", labelcolor="#F8FAFC", fontsize=9)

    plt.tight_layout()
    plt.savefig(f"{RESULTS_DIR}/slide_training_curves.png", facecolor="#0A0E17")
    plt.close()

    # 3. Model Comparison Bar Chart
    fig, ax = plt.subplots(figsize=(9, 4.5), dpi=180)
    fig.patch.set_facecolor("#0A0E17")
    ax.set_facecolor("#111827")
    model_names = list(results_dict.keys())
    x = np.arange(len(model_names))
    w = 0.2
    accs = [results_dict[m]["accuracy"] * 100 for m in model_names]
    precs = [results_dict[m]["precision"] * 100 for m in model_names]
    recs = [results_dict[m]["recall"] * 100 for m in model_names]
    f1s = [results_dict[m]["f1_score"] * 100 for m in model_names]

    b1 = ax.bar(x - 1.5 * w, accs, w, label="Accuracy", color="#0EA5E9")
    b2 = ax.bar(x - 0.5 * w, precs, w, label="Precision", color="#F59E0B")
    b3 = ax.bar(x + 0.5 * w, recs, w, label="Recall", color="#F43F5E")
    b4 = ax.bar(x + 1.5 * w, f1s, w, label="F1-Score", color="#00D2B4")

    for bars in [b1, b2, b3, b4]:
        for bar in bars:
            h = bar.get_height()
            ax.text(bar.get_x() + bar.get_width() / 2, h + 1.2, f"{h:.1f}%", ha="center", va="bottom", color="#F8FAFC", fontsize=7.5, fontweight="bold")

    ax.set_ylim(0, 108)
    ax.set_xticks(x)
    ax.set_xticklabels(model_names, color="#F8FAFC", fontsize=9.5, fontweight="bold")
    ax.set_ylabel("Score (%)", color="#94A3B8", fontsize=10)
    ax.set_title("Stage 4 Architecture Ablation Benchmark (5-Fold CV)", color="#F8FAFC", fontsize=11.5, fontweight="bold")
    ax.tick_params(colors="#94A3B8")
    ax.grid(axis="y", color="#1E293B", linestyle="--", linewidth=0.6)
    ax.legend(facecolor="#182234", edgecolor="#334155", labelcolor="#F8FAFC", fontsize=9, ncol=4, loc="upper left")
    plt.tight_layout()
    plt.savefig(f"{RESULTS_DIR}/slide_model_comparison.png", facecolor="#0A0E17")
    plt.close()


def main():
    data = np.load(DATA_NPZ)
    signals = data["signals"]
    hrv = data["hrv"]
    y = data["binary_labels"]
    print(f"Loaded dataset: signals={signals.shape}, hrv={hrv.shape}, labels={np.bincount(y)}")

    results = {}
    results["HRV-Only Baseline"] = run_cv_experiment(
        lambda: HrvOnlyMlp(hrv_dim=8), signals, hrv, y, epochs=35, lr=1e-3, name="HRV-Only Baseline"
    )
    results["Lightweight 1D-CNN"] = run_cv_experiment(
        lambda: LightweightCnnLstmHrv(use_lstm=False, use_hrv=False), signals, hrv, y, epochs=30, lr=4e-4, name="Lightweight 1D-CNN"
    )
    results["Stage 4: CNN-LSTM + HRV"] = run_cv_experiment(
        lambda: LightweightCnnLstmHrv(use_lstm=True, use_hrv=True), signals, hrv, y, epochs=30, lr=4e-4, name="Stage 4: CNN-LSTM + HRV"
    )

    save_slide_charts(results)

    summary = {}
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
    print("Updated slide charts and metrics_summary.json saved!")


if __name__ == "__main__":
    main()
