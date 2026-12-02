import 'package:flutter/material.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_typography.dart';
import '../../core/design_system/app_spacing.dart';
import '../../core/widgets/card_surface.dart';
import '../../core/widgets/severity_badge.dart';
import '../../core/widgets/async_button.dart';
import '../../core/painters/ecg_waveform_painter.dart';
import '../../data/models/patient.dart';
import '../../data/mock_cardiorisk_data.dart';

class CommandCenterScreen extends StatefulWidget {
  final Function(Patient) onSelectPatient;

  const CommandCenterScreen({
    super.key,
    required this.onSelectPatient,
  });

  @override
  State<CommandCenterScreen> createState() => _CommandCenterScreenState();
}

class _CommandCenterScreenState extends State<CommandCenterScreen> {
  String _selectedFilter = "ALL";
  String _searchQuery = "";

  List<Patient> get _filteredPatients {
    return MockCardioRiskData.patients.where((p) {
      final matchesSearch = p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.wardBed.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.mrn.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.rhythmName.toLowerCase().contains(_searchQuery.toLowerCase());

      if (!matchesSearch) return false;

      if (_selectedFilter == "CRITICAL") return p.severity == ClinicalSeverity.critical;
      if (_selectedFilter == "WARNING") return p.severity == ClinicalSeverity.warning;
      if (_selectedFilter == "STABLE") return p.severity == ClinicalSeverity.stable;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: AppSpacing.paddingScreen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopTelemetryBar(),
            const SizedBox(height: 20),
            _buildKpiSummaryGrid(),
            const SizedBox(height: 24),
            _buildControlsAndFilters(),
            const SizedBox(height: 16),
            _buildPatientMonitoringList(),
            const SizedBox(height: 24),
            _buildDhakaReferralQueueWidget(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopTelemetryBar() {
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
              Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  color: AppColors.severityStable,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: AppColors.severityStable, blurRadius: 6),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                "SYSTEM: ONLINE (305 PATIENTS CONNECTED)",
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.severityStable,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 14, color: AppColors.brandTeal),
              const SizedBox(width: 4),
              Text(
                "Dhaka Medical College Hospital (CCU Unit)",
                style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(width: 16),
              Container(width: 1, height: 14, color: AppColors.borderStrong),
              const SizedBox(width: 16),
              Text(
                "Dr. Masfakuzzaman (On-Duty)",
                style: AppTypography.bodySm.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiSummaryGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > 900;
        final cardWidth = isDesktop ? (constraints.maxWidth - 36) / 4 : (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _buildKpiCard(
              title: "CRITICAL ALERTS",
              value: "12",
              subtitle: "Requires immediate CCU bedside review",
              color: AppColors.severityCritical,
              icon: Icons.error_outline_rounded,
              width: cardWidth,
            ),
            _buildKpiCard(
              title: "WARNINGS",
              value: "45",
              subtitle: "Borderline telemetry & rising BNP",
              color: AppColors.severityWarning,
              icon: Icons.warning_amber_rounded,
              width: cardWidth,
            ),
            _buildKpiCard(
              title: "ACTIVE MONITORING",
              value: "305",
              subtitle: "Live telemetry across 6 wards",
              color: AppColors.brandTeal,
              icon: Icons.monitor_heart_outlined,
              width: cardWidth,
            ),
            _buildKpiCard(
              title: "AVG RESPONSE TIME",
              value: "2.5 min",
              subtitle: "From AI early warning to doctor review",
              color: AppColors.brandCyan,
              icon: Icons.timer_outlined,
              width: cardWidth,
            ),
          ],
        );
      },
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    required IconData icon,
    required double width,
  }) {
    return SizedBox(
      width: width,
      child: CardSurface(
        padding: const EdgeInsets.all(14),
        borderColor: color.withOpacity(0.3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                    letterSpacing: 0.5,
                  ),
                ),
                Icon(icon, size: 16, color: color),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: AppTypography.bodySm.copyWith(fontSize: 11, color: AppColors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsAndFilters() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: AppSpacing.minTouchTarget,
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: const InputDecoration(
                hintText: "Search patient by name, MRN, bed ID, or rhythm...",
                prefixIcon: Icon(Icons.search, size: 18, color: AppColors.textTertiary),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        _buildFilterChip("ALL", "305"),
        const SizedBox(width: 8),
        _buildFilterChip("CRITICAL", "12", color: AppColors.severityCritical),
        const SizedBox(width: 8),
        _buildFilterChip("WARNING", "45", color: AppColors.severityWarning),
        const SizedBox(width: 8),
        _buildFilterChip("STABLE", "248", color: AppColors.severityStable),
        const SizedBox(width: 12),
        AsyncButton(
          onPressed: () async {
            await Future.delayed(const Duration(milliseconds: 900));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Ward telemetry report exported successfully."),
                  backgroundColor: AppColors.bgSurfaceSecondary,
                ),
              );
            }
          },
          label: "Export Roster",
          icon: Icons.file_download_outlined,
          isSecondary: true,
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String count, {Color? color}) {
    final isSelected = _selectedFilter == label;
    final activeColor = color ?? AppColors.brandTeal;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _selectedFilter = label),
        borderRadius: AppSpacing.roundedSm,
        child: Container(
          height: AppSpacing.minTouchTarget,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? activeColor.withOpacity(0.18) : AppColors.bgSurfaceSecondary,
            borderRadius: AppSpacing.roundedSm,
            border: Border.all(
              color: isSelected ? activeColor : AppColors.borderSubtle,
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? activeColor : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected ? activeColor.withOpacity(0.3) : AppColors.bgSurfaceTertiary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  count,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : AppColors.textTertiary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPatientMonitoringList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "High-Risk Patient Telemetry Roster (${_filteredPatients.length} Active)",
              style: AppTypography.heading2,
            ),
            Text(
              "Click row to view longitudinal chart & SHAP attribution",
              style: AppTypography.bodySm.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _filteredPatients.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final patient = _filteredPatients[index];
            return _buildPatientRowCard(patient);
          },
        ),
      ],
    );
  }

  Widget _buildPatientRowCard(Patient patient) {
    Color cardBorder = AppColors.borderSubtle;
    if (patient.severity == ClinicalSeverity.critical) {
      cardBorder = AppColors.severityCritical.withOpacity(0.4);
    } else if (patient.severity == ClinicalSeverity.warning) {
      cardBorder = AppColors.severityWarning.withOpacity(0.3);
    }

    return CardSurface(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderColor: cardBorder,
      onTap: () => widget.onSelectPatient(patient),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 850;

          if (isWide) {
            return Row(
              children: [
                // Patient Name & Identifiers
                SizedBox(
                  width: 170,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SeverityBadge(
                            label: patient.severity.name,
                            severity: patient.severity,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            patient.wardBed,
                            style: AppTypography.bodySm.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.brandCyan,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        patient.name,
                        style: AppTypography.heading3.copyWith(fontWeight: FontWeight.w700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        "${patient.age}y ${patient.gender} • MRN: ${patient.mrn}",
                        style: AppTypography.bodySm.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Fluid Status Bar
                SizedBox(
                  width: 150,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("FLUID OVERLOAD", style: AppTypography.bodySm.copyWith(fontSize: 10)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: (patient.fluidOverloadLiters / 1.5).clamp(0.1, 1.0),
                                backgroundColor: AppColors.bgSurfaceSecondary,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  patient.fluidOverloadLiters > 0.8
                                      ? AppColors.severityCritical
                                      : patient.fluidOverloadLiters > 0.3
                                          ? AppColors.severityWarning
                                          : AppColors.severityStable,
                                ),
                                minHeight: 6,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "${patient.fluidOverloadLiters > 0 ? '+' : ''}${patient.fluidOverloadLiters}L",
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: patient.fluidOverloadLiters > 0.8
                                  ? AppColors.severityCritical
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        patient.fluidStatusLabel,
                        style: AppTypography.bodySm.copyWith(fontSize: 9.5, color: AppColors.textTertiary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),

                // Live Animated ECG Rhythm Strip
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("LIVE ECG RHYTHM", style: AppTypography.bodySm.copyWith(fontSize: 10)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.bgSurfaceSecondary,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: Text(
                              patient.rhythmName,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: patient.rhythmType == EcgRhythmType.normalSinus
                                    ? AppColors.severityStable
                                    : AppColors.severityCritical,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: AppSpacing.roundedSm,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.bgCanvas,
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: EcgWaveformWidget(
                            rhythm: patient.rhythmType,
                            height: 48,
                            color: patient.rhythmType == EcgRhythmType.normalSinus
                                ? AppColors.telemetryEcg
                                : AppColors.severityCritical,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),

                // Heart Rate Telemetry
                SizedBox(
                  width: 90,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("HEART RATE", style: AppTypography.bodySm.copyWith(fontSize: 10)),
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            "${patient.heartRate}",
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: patient.heartRate > 120 || patient.heartRate < 50
                                  ? AppColors.severityCritical
                                  : AppColors.severityStable,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text("bpm", style: TextStyle(fontSize: 10, color: AppColors.textTertiary)),
                        ],
                      ),
                      Text(
                        patient.heartRate > 120 ? "CRITICAL HIGH" : patient.heartRate < 50 ? "LOW" : "NORMAL",
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: patient.heartRate > 120 || patient.heartRate < 50
                              ? AppColors.severityCritical
                              : AppColors.severityStable,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Respiration Rate
                SizedBox(
                  width: 80,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("RESPIRATION", style: AppTypography.bodySm.copyWith(fontSize: 10)),
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            "${patient.respirationRate}",
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Text("rpm", style: TextStyle(fontSize: 10, color: AppColors.textTertiary)),
                        ],
                      ),
                      Text(
                        patient.respirationRate > 24 ? "RAPID" : "NORMAL",
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: patient.respirationRate > 24 ? AppColors.severityWarning : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // CTA Button
                ElevatedButton(
                  onPressed: () => widget.onSelectPatient(patient),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.bgSurfaceSecondary,
                    foregroundColor: AppColors.brandTeal,
                    side: const BorderSide(color: AppColors.borderStrong),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Row(
                    children: [
                      Text("Chart"),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward_ios_rounded, size: 12),
                    ],
                  ),
                ),
              ],
            );
          } else {
            // Mobile Stacked View
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SeverityBadge(
                      label: patient.severity.name,
                      severity: patient.severity,
                    ),
                    Text(
                      patient.wardBed,
                      style: AppTypography.bodySm.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.brandCyan,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  patient.name,
                  style: AppTypography.heading2,
                ),
                Text(
                  "${patient.age}y ${patient.gender} • MRN: ${patient.mrn}",
                  style: AppTypography.bodySm,
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: AppSpacing.roundedSm,
                  child: EcgWaveformWidget(
                    rhythm: patient.rhythmType,
                    height: 50,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("HR: ${patient.heartRate} bpm", style: AppTypography.telemetryValue.copyWith(fontSize: 16)),
                    Text("RR: ${patient.respirationRate} rpm", style: AppTypography.telemetryValue.copyWith(fontSize: 16)),
                    ElevatedButton(
                      onPressed: () => widget.onSelectPatient(patient),
                      child: const Text("View Chart"),
                    ),
                  ],
                ),
              ],
            );
          }
        },
      ),
    );
  }

  Widget _buildDhakaReferralQueueWidget() {
    return CardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.hub_outlined, size: 18, color: AppColors.brandCyan),
                  const SizedBox(width: 8),
                  Text("Dhaka Medical College Hospital — Incoming Regional Referrals", style: AppTypography.heading3),
                ],
              ),
              const SeverityBadge(label: "Live Queue (5 Pending)", severity: ClinicalSeverity.warning),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            "Telemedicine triage queue connecting peripheral district hospitals (Manikganj, Gazipur, Narayanganj) to DMCH CCU:",
            style: AppTypography.bodySm,
          ),
          const SizedBox(height: 12),
          Table(
            columnWidths: const {
              0: FlexColumnWidth(1.2),
              1: FlexColumnWidth(2.0),
              2: FlexColumnWidth(2.5),
              3: FlexColumnWidth(1.5),
              4: FlexColumnWidth(1.2),
            },
            children: [
              TableRow(
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.borderSubtle))),
                children: [
                  _tableHeader("TIME"),
                  _tableHeader("REFERRING CLINIC"),
                  _tableHeader("CHIEF SUSPICION"),
                  _tableHeader("ESTIMATED ETA"),
                  _tableHeader("ACTION"),
                ],
              ),
              _referralRow("06:30 PM", "Manikganj Sadar Hospital", "Severe Troponin Surge (0.088 ng/L)", "35 mins", "Accept Bed"),
              _referralRow("06:45 PM", "Gazipur Sadar Hospital", "Recurrent Syncope & Ventricular Ectopics", "20 mins", "Triage CCU"),
              _referralRow("07:10 PM", "Narayanganj 300-Bed Hospital", "Hypertensive Urgency with Pulmonary Edema", "45 mins", "Prepare ICU"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tableHeader(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textTertiary)),
    );
  }

  TableRow _referralRow(String time, String clinic, String condition, String eta, String action) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(time, style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppColors.textSecondary)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(clinic, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(condition, style: const TextStyle(fontSize: 12, color: AppColors.severityWarning)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(eta, style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppColors.brandCyan)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: const Size(60, 32),
            ),
            child: Text(action, style: const TextStyle(fontSize: 11)),
          ),
        ),
      ],
    );
  }
}
