import os
import sys
import json
import time
import base64
import threading
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
import cv2
import numpy as np
import torch

# Ensure ml_pipeline imports work regardless of CWD
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from digitize_and_hrv import extract_6_strips, compute_hrv_features
from train_transfer_stage4 import Stage4LightweightCnnLstmHrv

MODEL_PATH = os.path.join(SCRIPT_DIR, "results", "stage4_model.pt")
SAMPLE_DIR = os.path.join(SCRIPT_DIR, "samples")
if not os.path.exists(SAMPLE_DIR):
    SAMPLE_DIR = os.path.join(SCRIPT_DIR, "data", "ecg_reports")
PORT = int(os.environ.get("PORT", 8050))

# Load trained PyTorch model globally
checkpoint = torch.load(MODEL_PATH, map_location="cpu", weights_only=False)
MODEL = Stage4LightweightCnnLstmHrv(use_lstm=True, use_hrv=True)
MODEL.load_state_dict(checkpoint["model_state_dict"])
MODEL.eval()
HRV_MEAN = checkpoint["hrv_mean"].astype(np.float32)
HRV_STD = checkpoint["hrv_std"].astype(np.float32)
MODEL_PARAMS = int(checkpoint["params"])

HTML_PAGE = r"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>CardioRisk-BD | Stage 4 AI ECG Diagnostic & Workflow Framework</title>
  <style>
    :root {
      --bg: #F4F6F9;
      --surface: #FFFFFF;
      --surface-alt: #F8FAFC;
      --border: #E2E8F0;
      --navy: #122550;
      --teal: #0D9488;
      --cyan: #0284C7;
      --crimson: #DC2626;
      --crimson-bg: #FEF2F2;
      --emerald: #059669;
      --emerald-bg: #ECFDF5;
      --amber: #D97706;
      --text: #0F172A;
      --muted: #475569;
      --subtle: #64748B;
    }
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
      background: var(--bg);
      color: var(--text);
      line-height: 1.5;
    }
    header {
      background: var(--surface);
      border-bottom: 1px solid var(--border);
      padding: 16px 32px;
      display: flex;
      justify-content: space-between;
      align-items: center;
      flex-wrap: wrap;
      gap: 12px;
    }
    .brand { display: flex; align-items: center; gap: 12px; }
    .brand-badge {
      width: 40px; height: 40px; border-radius: 10px;
      background: rgba(13, 148, 136, 0.1); border: 1px solid var(--teal);
      display: flex; align-items: center; justify-content: center;
      color: var(--teal); font-weight: 800; font-size: 18px;
    }
    .brand h1 { font-size: 20px; color: var(--navy); font-weight: 700; }
    .brand p { font-size: 12.5px; color: var(--subtle); }
    .model-pill {
      background: var(--emerald-bg); color: var(--emerald);
      border: 1px solid rgba(5,150,105,0.3);
      padding: 6px 12px; border-radius: 999px;
      font-size: 12px; font-weight: 600; font-family: monospace;
    }
    main { max-width: 1280px; margin: 24px auto; padding: 0 24px 48px; }
    .grid-2 { display: grid; grid-template-columns: 1fr 1.45fr; gap: 20px; }
    @media (max-width: 960px) { .grid-2 { grid-template-columns: 1fr; } }
    .card {
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 14px;
      padding: 20px;
      box-shadow: 0 2px 8px rgba(15, 23, 42, 0.04);
    }
    .card-title { font-size: 15px; font-weight: 700; color: var(--navy); margin-bottom: 12px; display: flex; justify-content: space-between; align-items: center; }
    .drop-zone {
      border: 2px dashed #CBD5E1;
      border-radius: 12px;
      background: var(--surface-alt);
      padding: 28px 18px;
      text-align: center;
      cursor: pointer;
      transition: all 0.2s ease;
    }
    .drop-zone:hover, .drop-zone.dragover {
      border-color: var(--teal);
      background: rgba(13, 148, 136, 0.05);
    }
    .drop-zone p { font-size: 14px; color: var(--muted); margin-top: 8px; }
    .drop-zone small { font-size: 12px; color: var(--subtle); }
    .btn {
      display: inline-flex; align-items: center; justify-content: center; gap: 8px;
      min-height: 44px; padding: 0 18px; border-radius: 8px; border: none;
      font-size: 13.5px; font-weight: 600; cursor: pointer; transition: 0.15s;
    }
    .btn-primary { background: var(--navy); color: #FFF; }
    .btn-primary:hover { background: #1E3A8A; }
    .btn-outline { background: var(--surface); color: var(--navy); border: 1px solid #CBD5E1; }
    .btn-outline:hover { border-color: var(--teal); color: var(--teal); }
    .samples-row { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 12px; }
    .preview-img {
      width: 100%; max-height: 230px; object-fit: contain;
      border-radius: 8px; border: 1px solid var(--border);
      margin-top: 14px; display: none; background: #FFF;
    }
    .status-banner {
      padding: 16px; border-radius: 10px; border: 1px solid var(--border);
      display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px;
      margin-bottom: 16px;
    }
    .status-critical { background: var(--crimson-bg); border-color: rgba(220,38,38,0.35); }
    .status-normal { background: var(--emerald-bg); border-color: rgba(5,150,105,0.35); }
    .status-label { font-size: 20px; font-weight: 800; }
    .metrics-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 10px; margin-bottom: 16px; }
    @media (max-width: 700px) { .metrics-grid { grid-template-columns: repeat(2, 1fr); } }
    .metric-box {
      background: var(--surface-alt); border: 1px solid var(--border);
      border-radius: 8px; padding: 10px 12px;
    }
    .metric-box .lbl { font-size: 11px; color: var(--subtle); font-weight: 600; text-transform: uppercase; }
    .metric-box .val { font-size: 17px; font-weight: 700; color: var(--navy); font-family: monospace; margin-top: 2px; }
    canvas#ecgCanvas {
      width: 100%; height: 190px; background: #F8FAFC;
      border: 1px solid var(--border); border-radius: 8px;
    }
    .spinner {
      width: 18px; height: 18px; border: 2.5px solid rgba(255,255,255,0.3);
      border-top-color: #FFF; border-radius: 50%;
      animation: spin 0.8s linear infinite; display: none;
    }
    @keyframes spin { to { transform: rotate(360deg); } }

    /* Diagrams Section */
    .section-header { margin-top: 32px; margin-bottom: 14px; }
    .section-header h2 { font-size: 19px; color: var(--navy); font-weight: 700; }
    .section-header p { font-size: 13.5px; color: var(--muted); }
    .workflow-row {
      display: grid; grid-template-columns: repeat(5, 1fr); gap: 12px; align-items: stretch;
    }
    @media (max-width: 960px) { .workflow-row { grid-template-columns: 1fr; } }
    .stage-box {
      background: var(--surface); border: 1px solid var(--border);
      border-top: 4px solid var(--teal); border-radius: 10px; padding: 14px;
      position: relative;
    }
    .stage-box.active-stage { border-top-color: var(--cyan); background: #F0F9FF; }
    .stage-num { font-size: 11px; font-weight: 800; color: var(--teal); text-transform: uppercase; letter-spacing: 0.5px; }
    .stage-title { font-size: 14px; font-weight: 700; color: var(--navy); margin: 4px 0; }
    .stage-desc { font-size: 12px; color: var(--muted); }

    .roadmap-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; margin-top: 14px; }
    @media (max-width: 960px) { .roadmap-grid { grid-template-columns: 1fr 1fr; } }
    @media (max-width: 600px) { .roadmap-grid { grid-template-columns: 1fr; } }
    .phase-card {
      background: var(--surface); border: 1px solid var(--border);
      border-left: 4px solid var(--navy); border-radius: 10px; padding: 16px;
    }
    .phase-tag {
      display: inline-block; font-size: 10.5px; font-weight: 700;
      padding: 2px 8px; border-radius: 4px; background: rgba(18,37,80,0.08); color: var(--navy);
      margin-bottom: 6px;
    }
    .phase-card h4 { font-size: 14px; color: var(--navy); margin-bottom: 6px; }
    .phase-card ul { padding-left: 16px; font-size: 12.5px; color: var(--muted); }
    .phase-card li { margin-bottom: 4px; }
  </style>
</head>
<body>
  <header>
    <div class="brand">
      <div class="brand-badge">CR</div>
      <div>
        <h1>CardioRisk-BD | AI ECG Diagnostic Framework</h1>
        <p>Stage 4 Inference Engine: Lightweight 1D CNN-LSTM + HRV Analysis</p>
      </div>
    </div>
    <div class="model-pill" id="modelInfo">MODEL LOADED: stage4_model.pt (11,126 Params • 43.5 KB)</div>
  </header>

  <main>
    <div class="grid-2">
      <!-- Left: Upload & Sample Selection -->
      <div class="card">
        <div class="card-title">
          <span>1. Upload Test ECG Report Image</span>
          <span style="font-size:12px; color:var(--subtle); font-weight:500;">JPEG / PNG</span>
        </div>

        <div class="drop-zone" id="dropZone" onclick="document.getElementById('fileInput').click()">
          <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="#0D9488" stroke-width="1.8">
            <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/>
            <polyline points="17 8 12 3 7 8"/>
            <line x1="12" y1="3" x2="12" y2="15"/>
          </svg>
          <p><strong>Drag & Drop</strong> an ECG paper image here, or <strong>click to browse</strong></p>
          <small>Supports 12-lead thermal/paper ECG photographs</small>
          <input type="file" id="fileInput" accept="image/*" style="display:none" />
        </div>

        <div style="margin-top:14px;">
          <div style="font-size:12px; font-weight:600; color:var(--muted);">Or test instantly with Hospital Cohort Samples:</div>
          <div class="samples-row">
            <button class="btn btn-outline" onclick="runSample('Image 1.jpeg')">Sample 1 (Borderline QT)</button>
            <button class="btn btn-outline" onclick="runSample('Image 13.jpeg')">Sample 2 (Tachycardia)</button>
            <button class="btn btn-outline" onclick="runSample('Image 16.jpeg')">Sample 3 (Normal ECG)</button>
            <button class="btn btn-outline" onclick="runSample('Image 26.jpeg')">Sample 4 (Normal Sinus)</button>
          </div>
        </div>

        <img id="previewImg" class="preview-img" alt="Uploaded ECG Preview" />

        <div style="margin-top:14px; display:flex; justify-content:flex-end;">
          <button class="btn btn-primary" id="analyzeBtn" onclick="analyzeUploaded()" disabled>
            <span class="spinner" id="btnSpinner"></span>
            <span id="btnText">Run Stage 4 AI Analysis</span>
          </button>
        </div>
      </div>

      <!-- Right: Live Diagnostic Report -->
      <div class="card">
        <div class="card-title">
          <span>2. Stage 4 AI Diagnostic & HRV Report</span>
          <span id="latencyBadge" style="font-family:monospace; font-size:12px; color:var(--teal); font-weight:700;">READY</span>
        </div>

        <div id="emptyState" style="padding: 60px 20px; text-align:center; color:var(--subtle);">
          Upload or select a sample ECG image on the left to run 1D waveform digitization, R-peak HRV extraction, and Lightweight CNN-LSTM inference.
        </div>

        <div id="reportPanel" style="display:none;">
          <div id="statusBanner" class="status-banner">
            <div>
              <div style="font-size:11px; font-weight:700; text-transform:uppercase; color:var(--muted);">AI Screening Classification</div>
              <div id="predLabel" class="status-label">--</div>
            </div>
            <div style="text-align:right;">
              <div style="font-size:11px; font-weight:700; text-transform:uppercase; color:var(--muted);">Abnormal Risk Probability</div>
              <div id="riskProb" style="font-size:24px; font-weight:800; font-family:monospace;">--%</div>
            </div>
          </div>

          <div class="metrics-grid">
            <div class="metric-box"><div class="lbl">Est. Heart Rate</div><div class="val" id="mHr">--</div></div>
            <div class="metric-box"><div class="lbl">Mean RR</div><div class="val" id="mRr">--</div></div>
            <div class="metric-box"><div class="lbl">SDNN (HRV)</div><div class="val" id="mSdnn">--</div></div>
            <div class="metric-box"><div class="lbl">RMSSD (HRV)</div><div class="val" id="mRmssd">--</div></div>
            <div class="metric-box"><div class="lbl">pNN50</div><div class="val" id="mPnn50">--</div></div>
            <div class="metric-box"><div class="lbl">QRS Energy</div><div class="val" id="mQrs">--</div></div>
            <div class="metric-box"><div class="lbl">LF / HF Ratio</div><div class="val" id="mLfhf">--</div></div>
            <div class="metric-box"><div class="lbl">Confidence</div><div class="val" id="mConf">--</div></div>
          </div>

          <div style="font-size:12px; font-weight:700; color:var(--navy); margin-bottom:6px;">
            Digitized 1D ECG Trace & Detected R-Peaks (Best Lead Strip)
          </div>
          <canvas id="ecgCanvas" width="760" height="190"></canvas>
          <p style="font-size:11px; color:var(--subtle); margin-top:8px;">
            Clinical Disclaimer: Research &amp; early-warning decision-support prototype only. Not an independent clinical diagnosis.
          </p>
        </div>
      </div>
    </div>

    <!-- Proposed System Workflow Diagram -->
    <div class="section-header">
      <h2>3. Proposed System End-to-End Workflow</h2>
      <p>From MXene flexible sensor hardware acquisition to Stage 4 Lightweight CNN-LSTM + HRV analysis and Stage 5 BLE alerts</p>
    </div>
    <div class="workflow-row">
      <div class="stage-box">
        <div class="stage-num">Stage 1</div>
        <div class="stage-title">Advanced Material</div>
        <div class="stage-desc">Multilayer Ti₃C₂Tₓ MXene composite synthesis for high conductivity &amp; mechanical flexibility.</div>
      </div>
      <div class="stage-box">
        <div class="stage-num">Stage 2</div>
        <div class="stage-title">Flexible Electrode</div>
        <div class="stage-desc">Dry, gel-free skin-conformal electrode with low contact impedance &amp; oxidation protection.</div>
      </div>
      <div class="stage-box">
        <div class="stage-num">Stage 3</div>
        <div class="stage-title">Wearable Acquisition</div>
        <div class="stage-desc">Continuous ECG Analog Front-End + bandpass filtering &amp; motion artifact reduction.</div>
      </div>
      <div class="stage-box active-stage">
        <div class="stage-num">Stage 4 (Active Here)</div>
        <div class="stage-title">AI-Assisted Analysis</div>
        <div class="stage-desc">Lightweight 1D CNN-LSTM + 8 HRV features (11,126 params, 43.5 KB, ~1.5 ms inference).</div>
      </div>
      <div class="stage-box">
        <div class="stage-num">Stage 5</div>
        <div class="stage-title">Wireless Integration</div>
        <div class="stage-desc">BLE 5.0 streaming to Smartphone App &amp; real-time abnormal rhythm alerts for clinicians.</div>
      </div>
    </div>

    <!-- Future Upgradation Roadmap -->
    <div class="section-header">
      <h2>4. Next Upgradation &amp; Scale-Up Plan</h2>
      <p>Planned engineering and clinical validation milestones to transition from prototype to hospital deployment</p>
    </div>
    <div class="roadmap-grid">
      <div class="phase-card">
        <span class="phase-tag">Phase 1 • Hardware-AI Sync</span>
        <h4>Live BLE MXene Streaming</h4>
        <ul>
          <li>Stream raw 250–500 Hz 1D ECG directly from MXene wearable via BLE GATT.</li>
          <li>Eliminate paper-digitization noise to unlock 94%+ telemetry accuracy.</li>
        </ul>
      </div>
      <div class="phase-card">
        <span class="phase-tag">Phase 2 • Multi-Modal AI</span>
        <h4>Multi-Class &amp; Echo Fusion</h4>
        <ul>
          <li>Expand binary screening to 5-class AAMI arrhythmias (NSR, AFIB, PVC, VT, Block).</li>
          <li>Fuse Echocardiography (EF%, LVIDd) with longitudinal ECG biomarkers.</li>
        </ul>
      </div>
      <div class="phase-card">
        <span class="phase-tag">Phase 3 • TinyML Edge</span>
        <h4>INT8 Quantized On-Device</h4>
        <ul>
          <li>Convert PyTorch model to ONNX / TFLite Micro (&lt;20 KB footprint).</li>
          <li>Run offline inference on ESP32 / nRF52 MCU and Flutter mobile app.</li>
        </ul>
      </div>
      <div class="phase-card">
        <span class="phase-tag">Phase 4 • Clinical Trial</span>
        <h4>Multi-Center BD Validation</h4>
        <ul>
          <li>Expand cohort from 48 to 1,000+ patients across DMCH, NICVD, and Dinajpur MCH.</li>
          <li>Integrate SHAP explainability alerts into hospital referral dashboards.</li>
        </ul>
      </div>
    </div>
  </main>

  <script>
    let currentBase64 = null;
    let currentFilename = "uploaded_ecg.jpeg";

    const dropZone = document.getElementById("dropZone");
    const fileInput = document.getElementById("fileInput");
    const previewImg = document.getElementById("previewImg");
    const analyzeBtn = document.getElementById("analyzeBtn");

    dropZone.addEventListener("dragover", (e) => { e.preventDefault(); dropZone.classList.add("dragover"); });
    dropZone.addEventListener("dragleave", () => dropZone.classList.remove("dragover"));
    dropZone.addEventListener("drop", (e) => {
      e.preventDefault();
      dropZone.classList.remove("dragover");
      if (e.dataTransfer.files.length > 0) handleFile(e.dataTransfer.files[0]);
    });
    fileInput.addEventListener("change", (e) => {
      if (e.target.files.length > 0) handleFile(e.target.files[0]);
    });

    function handleFile(file) {
      currentFilename = file.name;
      const reader = new FileReader();
      reader.onload = (ev) => {
        currentBase64 = ev.target.result;
        previewImg.src = currentBase64;
        previewImg.style.display = "block";
        analyzeBtn.disabled = false;
      };
      reader.readAsDataURL(file);
    }

    async function runSample(sampleName) {
      setLoading(true);
      try {
        const resp = await fetch("/predict", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ sample_name: sampleName })
        });
        const data = await resp.json();
        if (data.preview_base64) {
          previewImg.src = data.preview_base64;
          previewImg.style.display = "block";
        }
        renderReport(data);
      } finally {
        setLoading(false);
      }
    }

    async function analyzeUploaded() {
      if (!currentBase64) return;
      setLoading(true);
      try {
        const resp = await fetch("/predict", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ filename: currentFilename, image_base64: currentBase64 })
        });
        const data = await resp.json();
        renderReport(data);
      } finally {
        setLoading(false);
      }
    }

    function setLoading(isLoading) {
      analyzeBtn.disabled = isLoading;
      document.getElementById("btnSpinner").style.display = isLoading ? "inline-block" : "none";
      document.getElementById("btnText").textContent = isLoading ? "Analyzing ECG..." : "Run Stage 4 AI Analysis";
    }

    function renderReport(data) {
      if (data.error) { alert(data.error); return; }
      document.getElementById("emptyState").style.display = "none";
      document.getElementById("reportPanel").style.display = "block";
      document.getElementById("latencyBadge").textContent = `INFERENCE: ${data.latency_ms.toFixed(2)} ms`;

      const isAbnormal = data.predicted_class === 1;
      const banner = document.getElementById("statusBanner");
      banner.className = "status-banner " + (isAbnormal ? "status-critical" : "status-normal");
      const predEl = document.getElementById("predLabel");
      predEl.textContent = isAbnormal ? "ABNORMAL / AT-RISK ECG" : "NORMAL SINUS RHYTHM";
      predEl.style.color = isAbnormal ? "var(--crimson)" : "var(--emerald)";

      const riskEl = document.getElementById("riskProb");
      riskEl.textContent = `${(data.risk_probability * 100).toFixed(1)}%`;
      riskEl.style.color = isAbnormal ? "var(--crimson)" : "var(--emerald)";

      const h = data.hrv;
      document.getElementById("mHr").textContent = `${h.hr_bpm.toFixed(0)} bpm`;
      document.getElementById("mRr").textContent = `${h.mean_rr.toFixed(0)} ms`;
      document.getElementById("mSdnn").textContent = `${h.sdnn.toFixed(1)} ms`;
      document.getElementById("mRmssd").textContent = `${h.rmssd.toFixed(1)} ms`;
      document.getElementById("mPnn50").textContent = `${h.pnn50.toFixed(1)}%`;
      document.getElementById("mQrs").textContent = h.qrs_energy.toFixed(3);
      document.getElementById("mLfhf").textContent = h.lf_hf.toFixed(2);
      document.getElementById("mConf").textContent = `${(data.confidence * 100).toFixed(1)}%`;

      drawEcg(data.trace, data.peaks, isAbnormal);
    }

    function drawEcg(trace, peaks, isAbnormal) {
      const canvas = document.getElementById("ecgCanvas");
      const ctx = canvas.getContext("2d");
      const w = canvas.width, h = canvas.height;
      ctx.clearRect(0, 0, w, h);

      // Subtle medical grid
      ctx.strokeStyle = "#E2E8F0";
      ctx.lineWidth = 0.7;
      for (let x = 0; x < w; x += 20) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, h); ctx.stroke(); }
      for (let y = 0; y < h; y += 20) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(w, y); ctx.stroke(); }

      const minV = Math.min(...trace), maxV = Math.max(...trace);
      const span = Math.max(1e-4, maxV - minV);
      const mapX = (i) => (i / (trace.length - 1)) * (w - 20) + 10;
      const mapY = (v) => h - 18 - ((v - minV) / span) * (h - 36);

      ctx.strokeStyle = isAbnormal ? "#DC2626" : "#0D9488";
      ctx.lineWidth = 1.8;
      ctx.beginPath();
      for (let i = 0; i < trace.length; i++) {
        const px = mapX(i), py = mapY(trace[i]);
        if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
      }
      ctx.stroke();

      // R-peaks
      ctx.fillStyle = "#122550";
      for (const p of peaks) {
        const px = mapX(p), py = mapY(trace[p]);
        ctx.beginPath(); ctx.arc(px, py, 4, 0, Math.PI * 2); ctx.fill();
      }
    }
  </script>
</body>
</html>
"""


class CardioRiskHandler(BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        pass  # keep console clean

    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.end_headers()
        self.wfile.write(HTML_PAGE.encode("utf-8"))

    def do_POST(self):
        if self.path != "/predict":
            self.send_error(404)
            return

        length = int(self.headers.get("Content-Length", 0))
        body = self.rfile.read(length)
        try:
            payload = json.loads(body.decode("utf-8"))
            preview_b64 = None

            if "sample_name" in payload:
                sample_path = os.path.join(SAMPLE_DIR, os.path.basename(payload["sample_name"]))
                if not os.path.exists(sample_path):
                    raise FileNotFoundError(f"Sample not found: {sample_path}")
                with open(sample_path, "rb") as f:
                    raw_bytes = f.read()
                preview_b64 = "data:image/jpeg;base64," + base64.b64encode(raw_bytes).decode("ascii")
            elif "image_base64" in payload:
                b64_str = payload["image_base64"]
                if "," in b64_str:
                    b64_str = b64_str.split(",", 1)[1]
                raw_bytes = base64.b64decode(b64_str)
            else:
                raise ValueError("Missing image_base64 or sample_name")

            arr = np.frombuffer(raw_bytes, dtype=np.uint8)
            img = cv2.imdecode(arr, cv2.IMREAD_COLOR)
            if img is None:
                raise ValueError("Could not decode uploaded image")

            # 1. Digitize 6 strips & compute HRV
            strips = extract_6_strips(img, target_len=512)
            hrv_raw, peaks, best_idx = compute_hrv_features(strips, hr_bpm_ocr=75.0)
            # If R-peaks detected, update HR estimate from Mean RR
            if len(peaks) >= 3 and hrv_raw[1] > 0:
                hrv_raw[0] = float(60000.0 / hrv_raw[1])

            # 2. Standardize HRV & run Stage 4 PyTorch inference
            hrv_norm = (hrv_raw - HRV_MEAN) / HRV_STD
            x_ecg = torch.from_numpy(strips[None, :, :])
            x_hrv = torch.from_numpy(hrv_norm[None, :])

            t0 = time.perf_counter()
            with torch.no_grad():
                logits = MODEL(x_ecg, x_hrv)
                probs = torch.softmax(logits, dim=1).squeeze(0).numpy()
            latency_ms = (time.perf_counter() - t0) * 1000.0

            pred_cls = int(np.argmax(probs))
            resp = {
                "predicted_class": pred_cls,
                "risk_probability": float(probs[1]),
                "confidence": float(np.max(probs)),
                "latency_ms": float(latency_ms),
                "hrv": {
                    "hr_bpm": float(hrv_raw[0]),
                    "mean_rr": float(hrv_raw[1]),
                    "sdnn": float(hrv_raw[2]),
                    "rmssd": float(hrv_raw[3]),
                    "pnn50": float(hrv_raw[4]),
                    "qrs_energy": float(hrv_raw[5]),
                    "lf_hf": float(hrv_raw[7]),
                },
                "trace": strips[best_idx].tolist(),
                "peaks": peaks.tolist(),
                "preview_base64": preview_b64,
            }
            out = json.dumps(resp).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(out)

        except Exception as e:
            err = json.dumps({"error": str(e)}).encode("utf-8")
            self.send_response(400)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(err)


if __name__ == "__main__":
    server = ThreadingHTTPServer(("0.0.0.0", PORT), CardioRiskHandler)
    print(f"CardioRisk-BD AI Inference Web Framework running at http://0.0.0.0:{PORT}")
    server.serve_forever()
