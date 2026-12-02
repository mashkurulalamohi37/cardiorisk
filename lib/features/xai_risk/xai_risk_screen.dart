import 'package:flutter/material.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_typography.dart';
import '../../core/design_system/app_spacing.dart';
import '../../core/widgets/card_surface.dart';
import '../../core/widgets/severity_badge.dart';
import '../../core/painters/radial_risk_gauge.dart';
import '../../core/painters/anatomical_heart_painter.dart';
import '../../core/painters/shap_waterfall_painter.dart';
import '../../core/painters/beeswarm_plot_painter.dart';
import '../../data/models/patient.dart';
import '../../data/mock_cardiorisk_data.dart';

class XaiRiskScreen extends StatefulWidget {
  final Patient patient;
  final VoidCallback onNavigateToSimulator;

  const XaiRiskScreen({
    super.key,
    required this.patient,
    required this.onNavigateToSimulator,
  });

  @override
  State<XaiRiskScreen> createState() => _XaiRiskScreenState();
}

class _XaiRiskScreenState extends State<XaiRiskScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;

    return Scaffold(
      body: SingleChildScrollView(
        padding: AppSpacing.paddingScreen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPatientBanner(p),
            const SizedBox(height: 18),
            _buildHeroAnalyticsRow(p),
            const SizedBox(height: 20),
            _buildMultimodalFusionWeightBar(),
            const SizedBox(height: 20),
            _buildXaiTabContainer(p),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientBanner(Patient p) {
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
              const Icon(Icons.psychology_alt_rounded, size: 20, color: AppColors.brandTeal),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Explainable AI (XAI) Risk Stratification Engine", style: AppTypography.heading3),
                  Text(
                    "SHAP feature attributions calibrated for ${p.name} (${p.wardBed})",
                    style: AppTypography.bodySm,
                  ),
                ],
              ),
            ],
          ),
          ElevatedButton.icon(
            onPressed: widget.onNavigateToSimulator,
            icon: const Icon(Icons.tune_rounded, size: 16),
            label: const Text("Launch What-If Simulator"),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroAnalyticsRow(Patient p) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > 900;

        if (isDesktop) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Total Risk Gauge Card
              Expanded(
                flex: 5,
                child: CardSurface(
                  padding: const EdgeInsets.all(20),
                  borderColor: AppColors.severityCritical.withOpacity(0.4),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Total Cardiovascular Risk Level", style: AppTypography.heading3),
                          SeverityBadge(label: "Critical 8.5/10", severity: p.severity),
                        ],
                      ),
                      const SizedBox(height: 8),
                      RadialRiskGauge(
                        score: p.riskScore,
                        confidence: p.modelConfidence,
                        size: 240,
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatItem("5-Yr CVD Event Probability", "68.4%", AppColors.severityCritical),
                          _buildStatItem("Model Discrimination (AUC)", "0.924", AppColors.brandTeal),
                          _buildStatItem("Calibration Error (Brier)", "0.082", AppColors.brandCyan),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 18),

              // Anatomical Heart Stress Visualizer
              Expanded(
                flex: 4,
                child: CardSurface(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Anatomical Cardiac Stress Map", style: AppTypography.heading3),
                          Text("Real-Time", style: AppTypography.bodySm.copyWith(color: AppColors.brandTeal)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AnatomicalHeartWidget(
                        stressLevel: p.riskScore,
                        size: 190,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.bgSurfaceSecondary,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Detected Ischemia: Left Ventricular & LAD Coronary",
                              style: AppTypography.bodySm.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.severityCritical,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Elevated Troponin and AFIB episodes correlate with regional wall motion abnormalities.",
                              style: AppTypography.bodySm.copyWith(fontSize: 10.5, color: AppColors.textTertiary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        } else {
          return Column(
            children: [
              CardSurface(
                child: RadialRiskGauge(
                  score: p.riskScore,
                  confidence: p.modelConfidence,
                  size: 220,
                ),
              ),
              const SizedBox(height: 16),
              CardSurface(
                child: AnatomicalHeartWidget(
                  stressLevel: p.riskScore,
                  size: 180,
                ),
              ),
            ],
          );
        }
      },
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTypography.bodySm.copyWith(fontSize: 10, color: AppColors.textTertiary),
        ),
      ],
    );
  }

  Widget _buildMultimodalFusionWeightBar() {
    return CardSurface(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.account_tree_outlined, size: 16, color: AppColors.brandTeal),
                  const SizedBox(width: 8),
                  Text("Multimodal Neural Network Attention Weights (Data Fusion)", style: AppTypography.heading3),
                ],
              ),
              Text("Total Modality Contribution: 100%", style: AppTypography.bodySm),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  Expanded(flex: 32, child: Container(color: AppColors.telemetrySystolic)), // Clinical
                  Expanded(flex: 30, child: Container(color: AppColors.telemetryEcg)), // Continuous ECG
                  Expanded(flex: 26, child: Container(color: AppColors.telemetryTroponin)), // Lab & Biomarkers
                  Expanded(flex: 12, child: Container(color: AppColors.telemetryGlucoseFasting)), // Lifestyle
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildFusionLegend("Clinical EHR (32%)", AppColors.telemetrySystolic),
              _buildFusionLegend("Continuous ECG (30%)", AppColors.telemetryEcg),
              _buildFusionLegend("Biomarkers & Labs (26%)", AppColors.telemetryTroponin),
              _buildFusionLegend("Wearables & Lifestyle (12%)", AppColors.telemetryGlucoseFasting),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFusionLegend(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: AppTypography.bodySm.copyWith(fontSize: 11)),
      ],
    );
  }

  Widget _buildXaiTabContainer(Patient p) {
    return CardSurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            dividerColor: AppColors.borderSubtle,
            indicatorColor: AppColors.brandTeal,
            labelColor: AppColors.brandTeal,
            unselectedLabelColor: AppColors.textSecondary,
            tabs: const [
              Tab(
                child: Row(
                  children: [
                    Icon(Icons.person_pin_outlined, size: 16),
                    SizedBox(width: 8),
                    Text("Local Patient SHAP Attribution"),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  children: [
                    Icon(Icons.bubble_chart_outlined, size: 16),
                    SizedBox(width: 8),
                    Text("Global Cohort SHAP Summary (Beeswarm)"),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 380,
            child: TabBarView(
              controller: _tabController,
              children: [
                SingleChildScrollView(
                  child: ShapWaterfallWidget(
                    features: p.shapFeatures,
                    baseRisk: 0.18,
                    finalRisk: p.riskScore,
                  ),
                ),
                SingleChildScrollView(
                  child: BeeswarmPlotWidget(
                    features: MockCardioRiskData.globalBeeswarmFeatures,
                    height: 320,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
