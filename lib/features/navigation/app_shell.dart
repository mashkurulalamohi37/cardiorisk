import 'package:flutter/material.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_typography.dart';
import '../../core/design_system/app_spacing.dart';
import '../../core/widgets/severity_badge.dart';
import '../../data/models/patient.dart';
import '../../data/mock_cardiorisk_data.dart';
import '../command_center/command_center_screen.dart';
import '../patient_chart/patient_chart_screen.dart';
import '../xai_risk/xai_risk_screen.dart';
import '../simulator/simulator_screen.dart';
import '../dataset_explorer/dataset_explorer_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;
  late Patient _activePatient;

  @override
  void initState() {
    super.initState();
    // Default to the first critical patient (Md. Rahim Uddin)
    _activePatient = MockCardioRiskData.patients.first;
  }

  void _handleSelectPatient(Patient p) {
    setState(() {
      _activePatient = p;
      _currentIndex = 1; // Seamlessly transition to Patient Chart
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        final screens = [
          CommandCenterScreen(onSelectPatient: _handleSelectPatient),
          PatientChartScreen(
            patient: _activePatient,
            onNavigateToXai: () => setState(() => _currentIndex = 2),
            onNavigateToSimulator: () => setState(() => _currentIndex = 3),
          ),
          XaiRiskScreen(
            patient: _activePatient,
            onNavigateToSimulator: () => setState(() => _currentIndex = 3),
          ),
          SimulatorScreen(patient: _activePatient),
          const DatasetExplorerScreen(),
        ];

        if (isDesktop) {
          return Scaffold(
            body: Row(
              children: [
                _buildSidebarRail(),
                Expanded(
                  child: Column(
                    children: [
                      _buildTopHeaderBar(),
                      Expanded(
                        child: IndexedStack(
                          index: _currentIndex,
                          children: screens,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        } else {
          return Scaffold(
            appBar: AppBar(
              title: Text(_screenTitle(_currentIndex)),
              actions: [
                _buildPatientSelectorDropdown(isCompact: true),
                const SizedBox(width: 8),
              ],
            ),
            body: IndexedStack(
              index: _currentIndex,
              children: screens,
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard, color: AppColors.brandTeal),
                  label: "Triage",
                ),
                NavigationDestination(
                  icon: Icon(Icons.timeline_outlined),
                  selectedIcon: Icon(Icons.timeline, color: AppColors.brandTeal),
                  label: "Chart",
                ),
                NavigationDestination(
                  icon: Icon(Icons.psychology_outlined),
                  selectedIcon: Icon(Icons.psychology, color: AppColors.brandTeal),
                  label: "XAI",
                ),
                NavigationDestination(
                  icon: Icon(Icons.tune_outlined),
                  selectedIcon: Icon(Icons.tune, color: AppColors.brandTeal),
                  label: "Sim",
                ),
                NavigationDestination(
                  icon: Icon(Icons.analytics_outlined),
                  selectedIcon: Icon(Icons.analytics, color: AppColors.brandTeal),
                  label: "Dataset",
                ),
              ],
            ),
          );
        }
      },
    );
  }

  String _screenTitle(int index) {
    switch (index) {
      case 0:
        return "Command Center";
      case 1:
        return "Patient Chart";
      case 2:
        return "Explainable AI (XAI)";
      case 3:
        return "What-If Simulator";
      case 4:
        return "Dataset Explorer";
      default:
        return "CardioRisk-BD";
    }
  }

  Widget _buildSidebarRail() {
    return Container(
      width: 250,
      decoration: const BoxDecoration(
        color: AppColors.bgSurfacePrimary,
        border: Border(right: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Brand Logo & Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.brandTeal.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.brandTeal),
                  ),
                  child: const Icon(Icons.monitor_heart_rounded, color: AppColors.brandTeal, size: 20),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "CardioRisk-BD",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Row(
                      children: [
                        Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.severityStable, shape: BoxShape.circle)),
                        const SizedBox(width: 4),
                        Text(
                          "Precision AI v1.0",
                          style: AppTypography.bodySm.copyWith(fontSize: 10, color: AppColors.textTertiary),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(),

          // Navigation Links
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Text(
              "CLINICAL WORKSPACES",
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textTertiary, letterSpacing: 0.6),
            ),
          ),
          _navItem(0, Icons.dashboard_outlined, Icons.dashboard, "Command Center & Triage"),
          _navItem(1, Icons.timeline_outlined, Icons.timeline, "Patient Chart & Trends"),
          _navItem(2, Icons.psychology_outlined, Icons.psychology, "Explainable AI (SHAP)"),
          _navItem(3, Icons.tune_outlined, Icons.tune, "What-If Simulator"),
          _navItem(4, Icons.analytics_outlined, Icons.analytics, "Dataset & Benchmarks"),

          const Spacer(),
          const Divider(),

          // Active Patient Context Indicator
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.bgSurfaceSecondary,
                borderRadius: AppSpacing.roundedSm,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("ACTIVE PATIENT FOCUS", style: AppTypography.bodySm.copyWith(fontSize: 9.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(_activePatient.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  Text("${_activePatient.wardBed} • ${_activePatient.mrn}", style: AppTypography.bodySm.copyWith(fontSize: 11)),
                ],
              ),
            ),
          ),

          // Doctor Profile
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.brandTeal.withOpacity(0.2),
                  child: const Text("MZ", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.brandTeal)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Dr. Masfakuzzaman",
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text("DMCH CCU Consultant", style: AppTypography.bodySm.copyWith(fontSize: 10)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(int index, IconData icon, IconData activeIcon, String label) {
    final isSelected = _currentIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppSpacing.roundedSm,
        child: InkWell(
          onTap: () => setState(() => _currentIndex = index),
          borderRadius: AppSpacing.roundedSm,
          hoverColor: AppColors.bgSurfaceTertiary,
          child: Container(
            height: AppSpacing.minTouchTarget,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.brandTeal.withOpacity(0.12) : Colors.transparent,
              borderRadius: AppSpacing.roundedSm,
              border: isSelected ? Border.all(color: AppColors.brandTeal.withOpacity(0.4)) : null,
            ),
            child: Row(
              children: [
                Icon(
                  isSelected ? activeIcon : icon,
                  size: 18,
                  color: isSelected ? AppColors.brandTeal : AppColors.textSecondary,
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? AppColors.brandTeal : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeaderBar() {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.bgSurfacePrimary,
        border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _screenTitle(_currentIndex),
            style: AppTypography.heading2,
          ),
          Row(
            children: [
              Text("Switch Patient Focus:", style: AppTypography.bodySm.copyWith(color: AppColors.textTertiary)),
              const SizedBox(width: 10),
              _buildPatientSelectorDropdown(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPatientSelectorDropdown({bool isCompact = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.bgSurfaceSecondary,
        borderRadius: AppSpacing.roundedSm,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Patient>(
          value: _activePatient,
          dropdownColor: AppColors.bgSurfaceSecondary,
          isDense: true,
          icon: const Icon(Icons.arrow_drop_down, color: AppColors.brandTeal),
          items: MockCardioRiskData.patients.map((p) {
            return DropdownMenuItem<Patient>(
              value: p,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: p.severity == ClinicalSeverity.critical
                          ? AppColors.severityCritical
                          : p.severity == ClinicalSeverity.warning
                              ? AppColors.severityWarning
                              : AppColors.severityStable,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isCompact ? p.name.split(' ').first : "${p.name} (${p.wardBed})",
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (Patient? newPatient) {
            if (newPatient != null) {
              setState(() => _activePatient = newPatient);
            }
          },
        ),
      ),
    );
  }
}
