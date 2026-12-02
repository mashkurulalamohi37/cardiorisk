# CardioRisk-BD (Flutter Prototype Application)

> **CardioRisk-BD**: A Multimodal, Longitudinal Dataset for Cardiovascular Risk Stratification and Explainable Early-Warning AI.  
> Tailored for the clinical healthcare ecosystem in Bangladesh (Dhaka Medical College Hospital, CCU, and Regional Referral Networks).

---

## 🌟 Implemented Screens & Features

1. **Screen 1: Clinical Command Center & Triage Hub (`command_center_screen.dart`)**
   - Live telemetry status (`305 Connected Beds`, `12 Critical Alerts`, `45 Warnings`, `2.5 min response time`).
   - Patient triage roster with search and severity filters (`All`, `Critical`, `Warning`, `Stable`).
   - Animated 60 FPS real-time ECG rhythm strip (`AFIB (RVR)`, `V-TACH`, `PVCs`, `BRADYCARDIA`, `NSR`).
   - Fluid overload status bars (ICW / ECW liters over target).
   - Dhaka Medical College Hospital incoming district referral queue (Manikganj, Gazipur, Narayanganj).

2. **Screen 2: Longitudinal Patient Chart & Health Journey (`patient_chart_screen.dart`)**
   - Patient demographic header with Bangladesh National ID (NID), MRN, chronic conditions, and allergy flags.
   - Interactive dual-band Blood Pressure spline chart (Systolic & Diastolic) with shaded normal target corridor (120/80 mmHg).
   - Cardiac injury & strain biomarkers trajectory (hs-Troponin I & NT-proBNP surge indicators).
   - Metabolic profile (Fasting Glucose vs. Post-Meal Glucose & Lipid panel).
   - Chronological clinical encounter and intervention log.

3. **Screen 3: Explainable AI (XAI) & Risk Stratification Dashboard (`xai_risk_screen.dart`)**
   - Calibrated Total Cardiovascular Risk Arc Speedometer (85% High Risk, 8.5/10).
   - Animated anatomical 3D heart with pulsating Left Ventricular Ischemia alert.
   - Local Patient SHAP Attribution Waterfall breakdown (+24% SBP, +19% Troponin, +15% AFIB, etc.).
   - Global Cohort SHAP Summary Beeswarm distribution across 10 clinical features.
   - Multimodal Neural Network Attention Weights (Clinical EHR 32%, ECG 30%, Biomarkers 26%, Lifestyle 12%).

4. **Screen 4: Interactive "What-If" Clinical Simulator (`simulator_screen.dart`)**
   - Dynamic clinical target sliders: SBP, LDL-C, Fasting Glucose, Medication Adherence, Smoking Cessation, Exercise.
   - Live real-time risk recalculation showing absolute risk reduction (e.g. 85% down to 32%).
   - Bangladesh Clinical Guideline Recommendations (GDMT Protocols: Telmisartan + Amlodipine, High-intensity Statin, Holter monitoring).

5. **Screen 5: Multimodal Dataset & Research Analytics Explorer (`dataset_explorer_screen.dart`)**
   - Cohort summary (`N = 12,450 subjects`, `48,920 longitudinal visits`, `36,800 ECGs`).
   - Multimodal data schema dictionary and QA audit.
   - Geographic distribution across Bangladesh divisions (Dhaka, Chittagong, Rajshahi, Sylhet, Khulna, etc.).
   - Model benchmark evaluation tables (AUROC 0.924 vs. unimodal baselines).
   - One-click research schema export.

---

## 🎨 Design Engineering Principles Followed

- **Awesome DESIGN.md Grounding**: Strict token governance defined in [`DESIGN.md`](./DESIGN.md) (Deep Obsidian `#0A0E17`, Cyber Mint `#00D2B4`, Clinical Cyan `#0EA5E9`, Rose Critical `#F43F5E`).
- **Anti-Slop Governance (Impeccable & Taste-Skill)**: No cheap purple-to-blue text gradients, no emoji icons above headings (pure medical vector icons), high information density, calibrated 60 FPS animations.
- **Vercel UX & Accessibility Guidelines**:
  - Minimum 44×44px interactive hit targets for all touch controls and action buttons.
  - No zoom disabling in viewport (`web/index.html`).
  - Explicit loading spinner indicators (`AsyncButton`) on all asynchronous operations.
- **Architectural Rules (`CLAUDE.md`)**: Embedded in [`CLAUDE.md`](./CLAUDE.md).

---

## 🚀 Running the Application

To launch on Chrome / Web:
```bash
flutter run -d chrome
```

To launch on Windows Desktop:
```bash
flutter run -d windows
```

To launch on an Android or iOS device/emulator:
```bash
flutter run
```
