import 'package:flutter/material.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_typography.dart';
import '../../core/design_system/app_spacing.dart';
import '../../core/widgets/card_surface.dart';
import '../../core/widgets/severity_badge.dart';
import '../../core/widgets/async_button.dart';
import '../../core/painters/radial_risk_gauge.dart';
import '../../data/models/patient.dart';

class SimulatorScreen extends StatefulWidget {
  final Patient patient;

  const SimulatorScreen({
    super.key,
    required this.patient,
  });

  @override
  State<SimulatorScreen> createState() => _SimulatorScreenState();
}

class _SimulatorScreenState extends State<SimulatorScreen> {
  // Intervention slider parameters
  late double _simSystolic;
  late double _simLdl;
  late double _simGlucose;
  late double _simAdherence;
  bool _isNonSmoker = true;
  bool _isActiveExercise = false;

  @override
  void initState() {
    super.initState();
    _resetToBaseline();
  }

  void _resetToBaseline() {
    setState(() {
      _simSystolic = widget.patient.systolic;
      _simLdl = widget.patient.ldlChol;
      _simGlucose = widget.patient.fastingGlucose;
      _simAdherence = 0.45; // 45% baseline adherence
      _isNonSmoker = true;
      _isActiveExercise = false;
    });
  }

  /// Dynamic risk recalculator based on multi-variable clinical regression model
  double get _projectedRiskScore {
    double risk = widget.patient.riskScore;

    // Systolic effect (Target 120 mmHg)
    final bpDelta = _simSystolic - widget.patient.systolic;
    risk += (bpDelta / 100.0) * 0.40;

    // LDL effect (Target 70 mg/dL)
    final ldlDelta = _simLdl - widget.patient.ldlChol;
    risk += (ldlDelta / 100.0) * 0.25;

    // Glycemic effect (Target 6.0 mmol/L)
    final gluDelta = _simGlucose - widget.patient.fastingGlucose;
    risk += (gluDelta / 10.0) * 0.15;

    // Medication adherence improvement
    final adhDelta = _simAdherence - 0.45;
    risk -= (adhDelta) * 0.25;

    // Smoking status
    if (!_isNonSmoker) risk += 0.12;

    // Exercise conditioning
    if (_isActiveExercise) risk -= 0.08;

    return risk.clamp(0.12, 0.98);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;
    final projected = _projectedRiskScore;
    final riskDelta = projected - p.riskScore;
    final isReduced = riskDelta < 0;

    return Scaffold(
      body: SingleChildScrollView(
        padding: AppSpacing.paddingScreen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSimulatorHeader(p),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth > 900;

                if (isDesktop) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: _buildInterventionControlsCard(),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        flex: 5,
                        child: _buildRiskProjectionOutputCard(p, projected, riskDelta, isReduced),
                      ),
                    ],
                  );
                } else {
                  return Column(
                    children: [
                      _buildRiskProjectionOutputCard(p, projected, riskDelta, isReduced),
                      const SizedBox(height: 18),
                      _buildInterventionControlsCard(),
                    ],
                  );
                }
              },
            ),
            const SizedBox(height: 20),
            _buildGuidelineRecommendationsCard(projected),
          ],
        ),
      ),
    );
  }

  Widget _buildSimulatorHeader(Patient p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bgSurfacePrimary,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.tune_rounded, size: 20, color: AppColors.brandCyan),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Interactive 'What-If' Clinical Decision Simulator", style: AppTypography.heading3),
                  Text(
                    "Simulate therapeutic outcomes for ${p.name} • Live AI Recalculation",
                    style: AppTypography.bodySm,
                  ),
                ],
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: _resetToBaseline,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text("Reset to Baseline"),
          ),
        ],
      ),
    );
  }

  Widget _buildInterventionControlsCard() {
    return CardSurface(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Adjust Clinical Target Parameters", style: AppTypography.heading3),
              const Text("Drag sliders to model drug response", style: AppTypography.bodySm),
            ],
          ),
          const SizedBox(height: 16),

          // Systolic BP Slider
          _buildSlider(
            label: "Systolic Blood Pressure",
            value: _simSystolic,
            min: 110,
            max: 200,
            unit: "mmHg",
            baseline: "${widget.patient.systolic.toInt()} mmHg",
            activeColor: AppColors.telemetrySystolic,
            onChanged: (val) => setState(() => _simSystolic = val),
          ),
          const SizedBox(height: 16),

          // LDL Cholesterol Slider
          _buildSlider(
            label: "LDL-C Atherogenic Burden",
            value: _simLdl,
            min: 50,
            max: 220,
            unit: "mg/dL",
            baseline: "${widget.patient.ldlChol.toInt()} mg/dL",
            activeColor: AppColors.severityWarning,
            onChanged: (val) => setState(() => _simLdl = val),
          ),
          const SizedBox(height: 16),

          // Fasting Glucose Slider
          _buildSlider(
            label: "Fasting Blood Glucose",
            value: _simGlucose,
            min: 4.0,
            max: 15.0,
            unit: "mmol/L",
            baseline: "${widget.patient.fastingGlucose} mmol/L",
            activeColor: AppColors.telemetryGlucoseFasting,
            onChanged: (val) => setState(() => _simGlucose = val),
          ),
          const SizedBox(height: 16),

          // Medication Adherence Slider
          _buildSlider(
            label: "Guideline-Directed Medical Therapy Adherence",
            value: _simAdherence * 100,
            min: 20,
            max: 100,
            unit: "%",
            baseline: "45% (Sub-optimal)",
            activeColor: AppColors.brandTeal,
            onChanged: (val) => setState(() => _simAdherence = val / 100),
          ),
          const SizedBox(height: 18),
          const Divider(),
          const SizedBox(height: 14),

          // Lifestyle Toggles
          Row(
            children: [
              Expanded(
                child: CheckboxListTile(
                  value: _isNonSmoker,
                  onChanged: (val) => setState(() => _isNonSmoker = val ?? true),
                  title: const Text("Smoking Cessation Sustained", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: const Text("Endothelial recovery", style: TextStyle(fontSize: 11, color: AppColors.textTertiary)),
                  activeColor: AppColors.brandTeal,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ),
              Expanded(
                child: CheckboxListTile(
                  value: _isActiveExercise,
                  onChanged: (val) => setState(() => _isActiveExercise = val ?? false),
                  title: const Text("Cardiac Rehabilitation (150 min/wk)", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: const Text("Structured exercise plan", style: TextStyle(fontSize: 11, color: AppColors.textTertiary)),
                  activeColor: AppColors.brandTeal,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required String unit,
    required String baseline,
    required Color activeColor,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTypography.bodyMd.copyWith(fontWeight: FontWeight.w600)),
            Row(
              children: [
                Text("Base: $baseline", style: AppTypography.bodySm.copyWith(color: AppColors.textTertiary)),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: activeColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: activeColor.withOpacity(0.5)),
                  ),
                  child: Text(
                    "${value.toStringAsFixed(value > 20 ? 0 : 1)} $unit",
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: activeColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: activeColor,
            thumbColor: activeColor,
            overlayColor: activeColor.withOpacity(0.2),
            inactiveTrackColor: AppColors.borderSubtle,
            trackHeight: 4,
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildRiskProjectionOutputCard(Patient p, double projected, double delta, bool isReduced) {
    return CardSurface(
      padding: const EdgeInsets.all(20),
      borderColor: (projected > 0.75) ? AppColors.severityCritical.withOpacity(0.4) : AppColors.brandTeal.withOpacity(0.4),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Projected Cardiovascular Risk", style: AppTypography.heading3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isReduced ? AppColors.severityStableBg : AppColors.severityCriticalBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isReduced ? AppColors.severityStable : AppColors.severityCritical),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isReduced ? Icons.trending_down_rounded : Icons.trending_up_rounded,
                      size: 14,
                      color: isReduced ? AppColors.severityStable : AppColors.severityCritical,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      "${(delta.abs() * 100).toStringAsFixed(1)}% ${isReduced ? 'RISK REDUCTION' : 'RISK SURGE'}",
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: isReduced ? AppColors.severityStable : AppColors.severityCritical,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          RadialRiskGauge(
            score: projected,
            size: 220,
            confidence: 0.945,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.bgSurfaceSecondary,
              borderRadius: AppSpacing.roundedSm,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text("Baseline Risk", style: AppTypography.bodySm.copyWith(fontSize: 11)),
                    const SizedBox(height: 2),
                    Text(
                      "${(p.riskScore * 100).toInt()}%",
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.severityCritical),
                    ),
                  ],
                ),
                const Icon(Icons.arrow_forward_rounded, color: AppColors.textTertiary, size: 20),
                Column(
                  children: [
                    Text("Projected Risk", style: AppTypography.bodySm.copyWith(fontSize: 11)),
                    const SizedBox(height: 2),
                    Text(
                      "${(projected * 100).toInt()}%",
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: isReduced ? AppColors.severityStable : AppColors.severityCritical,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          AsyncButton(
            width: double.infinity,
            onPressed: () async {
              await Future.delayed(const Duration(milliseconds: 900));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Simulated prescription and care plan saved to DMCH CCU EHR."),
                    backgroundColor: AppColors.bgSurfaceSecondary,
                  ),
                );
              }
            },
            label: "Commit Care Plan to EHR",
            icon: Icons.check_circle_outline_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildGuidelineRecommendationsCard(double projected) {
    return CardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.medical_services_outlined, size: 18, color: AppColors.brandTeal),
              const SizedBox(width: 8),
              Text(
                "Bangladesh Clinical Guideline Recommendations (GDMT Protocol)",
                style: AppTypography.heading3,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            "Evidence-based therapeutic actions tailored for high-risk cardiovascular patients in Bangladesh:",
            style: AppTypography.bodySm,
          ),
          const SizedBox(height: 12),
          _buildRecommendationTile(
            number: "1",
            title: "Dual Anti-Hypertensive Intensification",
            detail: "Initiate Telmisartan 80mg + Amlodipine 5mg combination. Target SBP < 130 mmHg within 4 weeks.",
            badge: "Priority 1",
            color: AppColors.severityCritical,
          ),
          const SizedBox(height: 8),
          _buildRecommendationTile(
            number: "2",
            title: "High-Intensity Statin & Plaque Stabilization",
            detail: "Prescribe Atorvastatin 40mg nightly. Re-evaluate fasting lipid panel in 6 weeks to confirm LDL < 70 mg/dL.",
            badge: "Class I Rec",
            color: AppColors.brandTeal,
          ),
          const SizedBox(height: 8),
          _buildRecommendationTile(
            number: "3",
            title: "Holter Monitoring & Arrhythmia Surveillance",
            detail: "Schedule repeat 24-hour Holter telemetry at DMCH to assess AFIB burden and rate control efficacy.",
            badge: "Telemetry",
            color: AppColors.brandCyan,
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationTile({
    required String number,
    required String title,
    required String detail,
    required String badge,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgSurfaceSecondary,
        borderRadius: AppSpacing.roundedSm,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: color.withOpacity(0.18),
            child: Text(number, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(title, style: AppTypography.bodyMd.copyWith(fontWeight: FontWeight.w700)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: color.withOpacity(0.3)),
                      ),
                      child: Text(badge, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: color)),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(detail, style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
