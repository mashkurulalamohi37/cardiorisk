import 'package:flutter/material.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_typography.dart';
import '../../core/design_system/app_spacing.dart';
import '../../core/widgets/card_surface.dart';
import '../../core/widgets/severity_badge.dart';
import '../../core/painters/longitudinal_chart_painter.dart';
import '../../data/models/patient.dart';

class PatientChartScreen extends StatefulWidget {
  final Patient patient;
  final VoidCallback onNavigateToXai;
  final VoidCallback onNavigateToSimulator;

  const PatientChartScreen({
    super.key,
    required this.patient,
    required this.onNavigateToXai,
    required this.onNavigateToSimulator,
  });

  @override
  State<PatientChartScreen> createState() => _PatientChartScreenState();
}

class _PatientChartScreenState extends State<PatientChartScreen> {
  String _selectedTimeframe = "6 Months";

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;

    return Scaffold(
      body: SingleChildScrollView(
        padding: AppSpacing.paddingScreen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPatientHeader(p),
            const SizedBox(height: 18),
            _buildTimeframeFilterBar(),
            const SizedBox(height: 18),
            _buildBloodPressureSection(p),
            const SizedBox(height: 18),
            _buildBiomarkerAndMetabolicGrid(p),
            const SizedBox(height: 18),
            _buildEncounterTimelineSection(p),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientHeader(Patient p) {
    return CardSurface(
      padding: const EdgeInsets.all(18),
      borderColor: p.severity == ClinicalSeverity.critical
          ? AppColors.severityCritical.withOpacity(0.4)
          : AppColors.borderSubtle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.bgSurfaceSecondary,
                    child: Text(
                      p.name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join(),
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.brandTeal),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(p.name, style: AppTypography.heading1),
                          const SizedBox(width: 10),
                          SeverityBadge(label: p.severity.name, severity: p.severity),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${p.age} Years • ${p.gender} • NID: ${p.nationalId} • MRN: ${p.mrn} • ${p.wardBed}",
                        style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: widget.onNavigateToSimulator,
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: const Text("What-If Simulator"),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: widget.onNavigateToXai,
                    icon: const Icon(Icons.psychology_alt_rounded, size: 16),
                    label: const Text("Explainable AI & SHAP"),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("CHRONIC CONDITIONS", style: AppTypography.bodySm.copyWith(fontSize: 10)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: p.chronicConditions.map((c) => _buildChip(c, AppColors.brandCyan)).toList(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("DOCUMENTED ALLERGIES", style: AppTypography.bodySm.copyWith(fontSize: 10)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: p.allergies.isEmpty
                          ? [Text("No known drug allergies (NKDA)", style: AppTypography.bodySm)]
                          : p.allergies.map((a) => _buildChip(a, AppColors.severityCritical)).toList(),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("CURRENT RISK SCORE", style: AppTypography.bodySm.copyWith(fontSize: 10)),
                  const SizedBox(height: 2),
                  Text(
                    "${(p.riskScore * 100).toInt()}% High Risk",
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: p.riskScore > 0.75 ? AppColors.severityCritical : AppColors.severityWarning,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  Widget _buildTimeframeFilterBar() {
    final timeframes = ["24h Telemetry", "7 Days", "1 Month", "3 Months", "6 Months", "All Visits"];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: timeframes.map((tf) {
            final isSelected = _selectedTimeframe == tf;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(tf),
                selected: isSelected,
                onSelected: (val) => setState(() => _selectedTimeframe = tf),
                selectedColor: AppColors.brandTeal.withOpacity(0.2),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.brandTeal : AppColors.textSecondary,
                ),
                side: BorderSide(
                  color: isSelected ? AppColors.brandTeal : AppColors.borderSubtle,
                ),
              ),
            );
          }).toList(),
        ),
        Text(
          "Longitudinal Observations: ${widget.patient.longitudinalHistory.length} Timepoints",
          style: AppTypography.bodySm.copyWith(color: AppColors.textTertiary),
        ),
      ],
    );
  }

  Widget _buildBloodPressureSection(Patient p) {
    final bpPoints = p.longitudinalHistory.map((v) {
      return BpDataPoint(
        dateLabel: "${v.visitLabel}\n(${v.date})",
        systolic: v.systolic,
        diastolic: v.diastolic,
      );
    }).toList();

    return CardSurface(
      child: LongitudinalChartWidget(
        points: bpPoints,
        height: 220,
      ),
    );
  }

  Widget _buildBiomarkerAndMetabolicGrid(Patient p) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > 900;
        final cardWidth = isDesktop ? (constraints.maxWidth - 16) / 2 : constraints.maxWidth;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: cardWidth,
              child: _buildBiomarkerCard(p),
            ),
            SizedBox(
              width: cardWidth,
              child: _buildMetabolicCard(p),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBiomarkerCard(Patient p) {
    return CardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Cardiac Biomarkers (Injury & Strain)", style: AppTypography.heading3),
              const SeverityBadge(label: "Critical Elevation", severity: ClinicalSeverity.critical),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  title: "hs-Troponin I",
                  current: "${p.troponin} ng/L",
                  baseline: "0.012 ng/L",
                  status: "+583% Surge",
                  color: AppColors.severityCritical,
                  threshold: "Normal: < 0.014 ng/L",
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricTile(
                  title: "NT-proBNP",
                  current: "${p.bnp.toInt()} pg/mL",
                  baseline: "110 pg/mL",
                  status: "+663% Surge",
                  color: AppColors.severityCritical,
                  threshold: "Normal: < 125 pg/mL",
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            "Rapid biomarker escalation confirms acute myocardial wall strain under persistent hypertensive load.",
            style: AppTypography.bodySm.copyWith(fontSize: 11, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }

  Widget _buildMetabolicCard(Patient p) {
    return CardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Metabolic & Glycemic Profile", style: AppTypography.heading3),
              const SeverityBadge(label: "Uncontrolled DM2", severity: ClinicalSeverity.warning),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  title: "Fasting Glucose",
                  current: "${p.fastingGlucose} mmol/L",
                  baseline: "7.2 mmol/L",
                  status: "+44% High",
                  color: AppColors.severityWarning,
                  threshold: "Target: 4.0 - 7.0 mmol/L",
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricTile(
                  title: "LDL Cholesterol",
                  current: "${p.ldlChol.toInt()} mg/dL",
                  baseline: "130 mg/dL",
                  status: "+32% High",
                  color: AppColors.severityWarning,
                  threshold: "Target: < 70 mg/dL (High Risk)",
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            "Atherogenic dyslipidemia and glycemic variability exacerbate microvascular cardiac remodeling.",
            style: AppTypography.bodySm.copyWith(fontSize: 11, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String current,
    required String baseline,
    required String status,
    required Color color,
    required String threshold,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgSurfaceSecondary,
        borderRadius: AppSpacing.roundedSm,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.bodySm.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(
            current,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Base: $baseline", style: AppTypography.bodySm.copyWith(fontSize: 10)),
              Text(
                status,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            threshold,
            style: AppTypography.bodySm.copyWith(fontSize: 9.5, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }

  Widget _buildEncounterTimelineSection(Patient p) {
    return CardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.history_edu_outlined, size: 18, color: AppColors.brandTeal),
                  const SizedBox(width: 8),
                  Text("Clinical Encounters & Intervention Log", style: AppTypography.heading3),
                ],
              ),
              Text("Source: DMCH Integrated EHR", style: AppTypography.bodySm),
            ],
          ),
          const SizedBox(height: 14),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: p.longitudinalHistory.length,
            separatorBuilder: (context, index) => const Divider(height: 16),
            itemBuilder: (context, index) {
              final v = p.longitudinalHistory[p.longitudinalHistory.length - 1 - index];
              final isCurrent = index == 0;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 100,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.visitLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isCurrent ? AppColors.severityCritical : AppColors.brandTeal,
                          ),
                        ),
                        Text(v.date, style: AppTypography.bodySm.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: isCurrent ? AppColors.severityCritical : AppColors.brandTeal,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.clinicalNote,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
                            color: isCurrent ? AppColors.textPrimary : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              "BP: ${v.systolic.toInt()}/${v.diastolic.toInt()} mmHg",
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppColors.telemetrySystolic),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              "HR: ${v.heartRate} bpm",
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppColors.telemetryHeartRate),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              "Troponin: ${v.troponin} ng/L",
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppColors.severityCritical),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
