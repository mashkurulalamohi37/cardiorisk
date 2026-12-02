import os
import json
import numpy as np
import torch
import torch.nn as nn
from torch.utils.data import TensorDataset, DataLoader
from train_transfer_stage4 import Stage4LightweightCnnLstmHrv, augment_training_batch

SEED = 42
np.random.seed(SEED)
torch.manual_seed(SEED)

DATA_NPZ = "ml_pipeline/data/digitized_ecg_dataset.npz"
OUT_PT = "ml_pipeline/results/stage4_model.pt"


def main():
    d = np.load(DATA_NPZ)
    signals, hrv, y = d["signals"], d["hrv"], d["binary_labels"]

    hrv_mean = hrv.mean(axis=0, keepdims=True)
    hrv_std = hrv.std(axis=0, keepdims=True) + 1e-6
    x_hrv = (hrv - hrv_mean) / hrv_std

    x_e_aug, x_h_aug, y_aug = augment_training_batch(signals, x_hrv, y, factor=8, seed=SEED)
    ds = TensorDataset(torch.from_numpy(x_e_aug), torch.from_numpy(x_h_aug), torch.from_numpy(y_aug))
    loader = DataLoader(ds, batch_size=24, shuffle=True)

    model = Stage4LightweightCnnLstmHrv(use_lstm=True, use_hrv=True)
    n0 = max(1, int(np.sum(y == 0)))
    n1 = max(1, int(np.sum(y == 1)))
    weights = torch.tensor([len(y) / (2.0 * n0), len(y) / (2.0 * n1)], dtype=torch.float32)
    criterion = nn.CrossEntropyLoss(weight=weights, label_smoothing=0.06)
    optimizer = torch.optim.AdamW(model.parameters(), lr=5e-4, weight_decay=1.5e-2)
    scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=28)

    for ep in range(28):
        model.train()
        for bx_e, bx_h, by in loader:
            optimizer.zero_grad()
            loss = criterion(model(bx_e, bx_h), by)
            loss.backward()
            torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
            optimizer.step()
        scheduler.step()

    model.eval()
    torch.save({
        "model_state_dict": model.state_dict(),
        "hrv_mean": hrv_mean.squeeze(0),
        "hrv_std": hrv_std.squeeze(0),
        "params": sum(p.numel() for p in model.parameters()),
    }, OUT_PT)
    print(f"Saved trained Stage 4 model to {OUT_PT} ({os.path.getsize(OUT_PT) / 1024:.1f} KB)")


if __name__ == "__main__":
    main()
