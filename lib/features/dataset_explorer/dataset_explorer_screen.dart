import 'package:flutter/material.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_typography.dart';
import '../../core/design_system/app_spacing.dart';
import '../../core/widgets/card_surface.dart';
import '../../core/widgets/severity_badge.dart';
import '../../core/widgets/async_button.dart';

class DatasetExplorerScreen extends StatefulWidget {
  const DatasetExplorerScreen({super.key});

  @override
  State<DatasetExplorerScreen> createState() => _DatasetExplorerScreenState();
}

class _DatasetExplorerScreenState extends State<DatasetExplorerScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: AppSpacing.paddingScreen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDatasetHeader(),
            const SizedBox(height: 18),
            _buildCohortStatsRow(),
            const SizedBox(height: 20),
            _buildTabsContainer(),
          ],
        ),
      ),
    );
  }

  Widget _buildDatasetHeader() {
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
              const Icon(Icons.analytics_outlined, size: 20, color: AppColors.brandTeal),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("CardioRisk-BD Multimodal Longitudinal Dataset Explorer", style: AppTypography.heading3),
                  const Text(
                    "Standardized National Research Architecture • Ethical De-identification • Open Science Platform",
                    style: AppTypography.bodySm,
                  ),
                ],
              ),
            ],
          ),
          AsyncButton(
            onPressed: () async {
              await Future.delayed(const Duration(milliseconds: 1200));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("CardioRisk-BD Research Schema & Synthetic Sample (CSV/Parquet) downloaded."),
                    backgroundColor: AppColors.bgSurfaceSecondary,
                  ),
                );
              }
            },
            label: "Export Research Schema (CSV)",
            icon: Icons.download_outlined,
            isSecondary: true,
          ),
        ],
      ),
    );
  }

  Widget _buildCohortStatsRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > 900;
        final cardWidth = isDesktop ? (constraints.maxWidth - 36) / 4 : (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _buildStatCard("TOTAL COHORT SIZE", "12,450", "Multi-center longitudinal records", AppColors.brandTeal, cardWidth),
            _buildStatCard("LONGITUDINAL VISITS", "48,920", "Avg 3.9 timepoints per patient", AppColors.brandCyan, cardWidth),
            _buildStatCard("12-LEAD ECG TRACINGS", "36,800", "500 Hz high-fidelity raw strips", AppColors.telemetryEcg, cardWidth),
            _buildStatCard("MULTIMODAL FUSION AUC", "0.924", "vs. 0.812 unimodal baseline", AppColors.severityStable, cardWidth),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String title, String value, String sub, Color color, double width) {
    return SizedBox(
      width: width,
      child: CardSurface(
        padding: const EdgeInsets.all(14),
        borderColor: color.withOpacity(0.3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.5)),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontFamily: 'monospace', fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            Text(sub, style: AppTypography.bodySm.copyWith(fontSize: 10.5, color: AppColors.textTertiary)),
          ],
        ),
      ),
    );
  }

  Widget _buildTabsContainer() {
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
              Tab(child: Text("Multimodal Schema Dictionary")),
              Tab(child: Text("Bangladesh Demographics & Geography")),
              Tab(child: Text("Model Benchmarks & Validation")),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 400,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSchemaDictionaryTab(),
                _buildDemographicsTab(),
                _buildBenchmarksTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSchemaDictionaryTab() {
    final modalities = [
      {
        "modality": "EHR & Clinical History",
        "variables": "Age, Sex, Hypertension, T2DM, Tobacco history, Prior MI/PCI, Medications",
        "rate": "Per visit",
        "completeness": "98.8%",
      },
      {
        "modality": "Physiological & Vitals",
        "variables": "Systolic BP, Diastolic BP, Heart Rate, Respiration Rate, BMI, Body Temp",
        "rate": "10-min telemetry / Outpatient",
        "completeness": "97.2%",
      },
      {
        "modality": "Biochemical Biomarkers",
        "variables": "hs-Troponin I (ng/L), NT-proBNP (pg/mL), Fasting & Post-meal Glucose, Lipid Panel",
        "rate": "Baseline, 1M, 3M, 6M",
        "completeness": "95.2%",
      },
      {
        "modality": "Electrophysiology (ECG)",
        "variables": "12-Lead ECG (500 Hz), 24h Holter strips, Arrhythmia tags (AFIB, V-TACH, PVC)",
        "rate": "500 Hz continuous",
        "completeness": "91.5%",
      },
      {
        "modality": "Wearables & Activity",
        "variables": "IMU accelerometry, Sedentary hours, Daily step count, Fluid balance (ICW/ECW)",
        "rate": "Continuous telemetry",
        "completeness": "88.6%",
      },
    ];

    return ListView.separated(
      itemCount: modalities.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final m = modalities[index];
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
              SizedBox(
                width: 170,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m["modality"]!, style: AppTypography.heading3.copyWith(fontSize: 13, color: AppColors.brandTeal)),
                    const SizedBox(height: 2),
                    Text(m["rate"]!, style: AppTypography.bodySm.copyWith(fontSize: 10.5, color: AppColors.textTertiary)),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(m["variables"]!, style: AppTypography.bodyMd.copyWith(color: AppColors.textPrimary)),
              ),
              const SizedBox(width: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.severityStableBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.severityStable.withOpacity(0.4)),
                ),
                child: Text(
                  "${m["completeness"]} QA Passed",
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.severityStable),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDemographicsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Geographic Distribution across Bangladesh Divisions", style: AppTypography.heading3),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 5,
              child: Column(
                children: [
                  _buildDivisionBar("Dhaka Division (DMCH, NICVD, BSMMU)", 0.42, "5,230 (42%)", AppColors.brandTeal),
                  _buildDivisionBar("Chittagong Division (CMCH)", 0.24, "2,988 (24%)", AppColors.brandCyan),
                  _buildDivisionBar("Rajshahi Division (RMCH)", 0.16, "1,992 (16%)", AppColors.telemetrySystolic),
                  _buildDivisionBar("Sylhet Division (SOMCH)", 0.10, "1,245 (10%)", AppColors.severityWarning),
                  _buildDivisionBar("Khulna / Barisal / Rangpur", 0.08, "995 (8%)", AppColors.textTertiary),
                ],
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 4,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.bgSurfaceSecondary,
                  borderRadius: AppSpacing.roundedSm,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Demographic Profile", style: AppTypography.heading3),
                    const SizedBox(height: 12),
                    _buildDemoRow("Mean Age", "56.4 ± 11.2 Years"),
                    _buildDemoRow("Gender Ratio", "58% Male / 42% Female"),
                    _buildDemoRow("Hypertension Prevalence", "64.2%"),
                    _buildDemoRow("Type 2 Diabetes Prevalence", "41.8%"),
                    _buildDemoRow("Tobacco / Smoking History", "38.5%"),
                    _buildDemoRow("Rural vs. Urban Enrollment", "45% Rural / 55% Urban"),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDivisionBar(String label, double ratio, String count, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textPrimary)),
              Text(count, style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: AppColors.bgSurfaceSecondary,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDemoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.bodySm),
          Text(value, style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.brandTeal)),
        ],
      ),
    );
  }

  Widget _buildBenchmarksTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Model Discrimination & Calibration Benchmarks (5-Fold Temporal CV)", style: AppTypography.heading3),
        const SizedBox(height: 12),
        Table(
          columnWidths: const {
            0: FlexColumnWidth(2.5),
            1: FlexColumnWidth(1.2),
            2: FlexColumnWidth(1.2),
            3: FlexColumnWidth(1.2),
            4: FlexColumnWidth(1.2),
          },
          children: [
            TableRow(
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.borderSubtle))),
              children: [
                _tableHeader("MODEL ARCHITECTURE"),
                _tableHeader("AUROC"),
                _tableHeader("PR-AUC"),
                _tableHeader("F1-SCORE"),
                _tableHeader("BRIER SCORE"),
              ],
            ),
            _benchmarkRow("CardioRisk-BD Multimodal Fusion (Proposed)", "0.924", "0.891", "0.876", "0.082", true),
            _benchmarkRow("Temporal Transformer (ECG + Vitals)", "0.886", "0.842", "0.830", "0.104", false),
            _benchmarkRow("Unimodal ResNet-1D (ECG Only)", "0.835", "0.784", "0.772", "0.128", false),
            _benchmarkRow("XGBoost Baseline (EHR Only)", "0.812", "0.760", "0.748", "0.142", false),
            _benchmarkRow("Framingham CVD Risk Score (Clinical)", "0.718", "0.645", "0.620", "0.186", false),
          ],
        ),
      ],
    );
  }

  Widget _tableHeader(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(text, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textTertiary)),
    );
  }

  TableRow _benchmarkRow(String name, String auroc, String prauc, String f1, String brier, bool isProposed) {
    final textColor = isProposed ? AppColors.brandTeal : AppColors.textPrimary;
    final fontWeight = isProposed ? FontWeight.w700 : FontWeight.w400;

    return TableRow(
      decoration: BoxDecoration(
        color: isProposed ? AppColors.brandTeal.withOpacity(0.08) : Colors.transparent,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Text(name, style: TextStyle(fontSize: 12, fontWeight: fontWeight, color: textColor)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(auroc, style: TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: fontWeight, color: textColor)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(prauc, style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: AppColors.textSecondary)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(f1, style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: AppColors.textSecondary)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(brier, style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: AppColors.textSecondary)),
        ),
      ],
    );
  }
}
