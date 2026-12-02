# CardioRisk-BD Design System Specification (Awesome DESIGN.md)
**Version:** 1.0.0  
**Archetype:** Clinical Intelligence & High-Density Telemetry (Linear / Stripe inspired medical interface)  
**Target Platform:** Flutter (Mobile, Tablet, Desktop/Web Responsive)

---

## 1. Design System Grounding & Philosophy
CardioRisk-BD provides clinical-grade cardiovascular risk stratification and explainable early-warning AI for the healthcare ecosystem in Bangladesh. The design language balances **ultra-high diagnostic clarity, clinical seriousness, and ergonomic density**, avoiding consumer gimmicks or distracting visual clutter.

---

## 2. Color Palette & Semantic Tokens

### 2.1 Backgrounds & Surfaces (Dark Obsidian Mode - Default)
- `bg-canvas`: `#0A0E17` (Deep Obsidian / Canvas background)
- `bg-surface-primary`: `#111827` (Card & container surface)
- `bg-surface-secondary`: `#182234` (Elevated card / modal / drawer)
- `bg-surface-tertiary`: `#1F2E45` (Hover & active states)
- `border-subtle`: `#1E293B` (Hairline container borders, 1px)
- `border-strong`: `#334155` (Active / focused borders)
- `border-accent`: `#00D2B4` (Selection indicator)

### 2.2 Clinical Severity & Status Tokens
- `severity-critical`: `#F43F5E` (Rose Red — High risk, AFIB, ST elevation, urgent alert)
- `severity-critical-bg`: `rgba(244, 63, 94, 0.12)`
- `severity-warning`: `#F59E0B` (Amber — Moderate risk, borderline vitals, watch condition)
- `severity-warning-bg`: `rgba(245, 158, 11, 0.12)`
- `severity-stable`: `#10B981` (Emerald Teal — Normal sinus rhythm, stable risk < 20%)
- `severity-stable-bg`: `rgba(16, 185, 129, 0.12)`
- `telemetry-cyan`: `#0EA5E9` (Clinical Cyan — Oxygen saturation, primary actions)
- `brand-teal`: `#00D2B4` (Cyber Mint / CardioPulse primary brand accent)

### 2.3 Text & Icon Hierarchy
- `text-primary`: `#F8FAFC` (High contrast headers and primary metrics)
- `text-secondary`: `#94A3B8` (Labels, metadata, descriptive text)
- `text-tertiary`: `#64748B` (Timestamps, units, disabled states)
- `text-brand`: `#00D2B4` (Key highlight numbers, active tab indicators)

### 2.4 Multimodal Telemetry Data Palette
- `telemetry-ecg`: `#00F5D4` (High-definition glowing rhythm line)
- `telemetry-systolic`: `#38BDF8` (Systolic BP trajectory)
- `telemetry-diastolic`: `#FB7185` (Diastolic BP trajectory)
- `telemetry-glucose-fasting`: `#FBBF24` (Fasting glucose curve)
- `telemetry-glucose-postmeal`: `#C084FC` (Post-meal spike trajectory)
- `telemetry-troponin`: `#E11D48` (Cardiac injury biomarker)
- `telemetry-bnp`: `#6366F1` (Heart strain biomarker)

---

## 3. Typography Scale & Monospace Telemetry

Font Family: `Inter` / `Roboto Flex` for interface UI; `JetBrains Mono` / `Roboto Mono` for numbers, ECG values, and coordinates.

| Token | Size | Line Height | Weight | Usage |
|---|---|---|---|---|
| `display-lg` | 32px | 38px | 700 (Bold) | Hero Risk Percentage (e.g. `85%`) |
| `heading-1` | 24px | 30px | 600 (SemiBold) | Screen Titles, Section Headers |
| `heading-2` | 18px | 24px | 600 (SemiBold) | Card Headers, Triage Categories |
| `heading-3` | 15px | 20px | 500 (Medium) | Subheaders, Metric Names |
| `body-md` | 14px | 20px | 400 (Regular) | Primary Descriptions, Patient Info |
| `body-sm` | 12px | 16px | 400 (Regular) | Field Labels, Units, Secondary Notes |
| `mono-telemetry` | 16px - 28px | Auto | 600 (SemiBold) | Live Heart Rate, Blood Pressure, Respiration |

---

## 4. Spacing, Layout & Touch Targets (Vercel Guidelines)

### 4.1 Spacing Scale (4px Base Grid)
- `space-1`: 4px
- `space-2`: 8px
- `space-3`: 12px
- `space-4`: 16px (Standard card padding)
- `space-5`: 20px
- `space-6`: 24px (Section spacing)
- `space-8`: 32px (Screen gutters on desktop)
- `space-12`: 48px

### 4.2 Touch Targets & Accessibility
- **Minimum Interactive Hit Target**: `44x44px` on mobile/touch interfaces for all icon buttons, chips, tabs, and action links.
- **Card Hit Areas**: Entire card rows in triage are pressable.
- **Focus Rings**: 2px solid `#00D2B4` with 2px offset for keyboard accessibility.
- **Loading State Standard**: Every async calculation, risk prediction, filter change, or export button MUST display an explicit circular progress indicator (`<CircularProgressIndicator />`) with disabled interactive state.

---

## 5. Elevation, Borders & Glassmorphism

- `radius-sm`: 6px (Badges, tag chips)
- `radius-md`: 10px (Buttons, text fields)
- `radius-lg`: 16px (Patient cards, telemetry panels, modal sheets)
- `radius-full`: 9999px (Pills, user avatars)
- `shadow-subtle`: `0 1px 3px rgba(0, 0, 0, 0.4)`
- `shadow-glow-teal`: `0 0 20px rgba(0, 210, 180, 0.15)`
- `shadow-glow-critical`: `0 0 24px rgba(244, 63, 94, 0.25)`

---

## 6. Anti-Slop Governance & Taste Calibration

1. **No Purple-to-Blue Gradients**: Headlines are rendered in solid crisp white (`#F8FAFC`) or subtle slate gradients with high contrast ratio (> 7:1 against dark canvas).
2. **No Generic Emoji Feature Headers**: Zero emoji tiles as navigation headers. Strict use of clean SVG / Material Symbols (e.g. `Icons.monitor_heart_rounded`, `Icons.timeline_rounded`, `Icons.psychology_alt_rounded`).
3. **Calibrated Taste Parameters**:
   - `BOLD`: High visual confidence, crisp divider lines, clear demarcation between vitals.
   - `MOTION`: 200–300ms cubic-bezier easing for page transitions, tab switches, and live ECG sweeping beam.
   - `DENSITY`: High clinical density (hospital-grade monitor density) without sacrificing touch target accessibility.
