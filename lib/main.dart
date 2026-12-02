import 'package:flutter/material.dart';
import 'core/design_system/app_theme.dart';
import 'features/navigation/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CardioRiskApp());
}

class CardioRiskApp extends StatelessWidget {
  const CardioRiskApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CardioRisk-BD: Clinical Telemetry & Explainable AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AppShell(),
    );
  }
}
