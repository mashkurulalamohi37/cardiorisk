import '../../core/painters/ecg_waveform_painter.dart';
import '../../core/painters/shap_waterfall_painter.dart';
import '../../core/widgets/severity_badge.dart';
import 'vitals_record.dart';

class Patient {
  final String id;
  final String nationalId; // Bangladesh NID
  final String mrn;
  final String name;
  final int age;
  final String gender;
  final String wardBed;
  final String hospital; // e.g. Dhaka Medical College Hospital
  final ClinicalSeverity severity;
  final double riskScore; // 0.0 - 1.0 (e.g. 0.85)
  final double modelConfidence; // e.g. 0.942
  final EcgRhythmType rhythmType;
  final String rhythmName;

  // Real-time telemetry vitals
  final int heartRate;
  final int respirationRate;
  final double systolic;
  final double diastolic;
  final double bodyTemp; // Celsius
  final double fluidOverloadLiters; // e.g. +1.2 L, +0.9 L, -0.1 L
  final String fluidStatusLabel; // "CRITICAL FLUID OVERLOAD", "SEVERE RETENTION", "BALANCED"
  final double sedentaryPercentage; // 0.0 - 1.0

  // Key biomarkers
  final double troponin; // ng/L
  final double bnp; // pg/mL
  final double fastingGlucose; // mmol/L
  final double ldlChol; // mg/dL
  final double hdlChol; // mg/dL
  final double totalChol; // mg/dL

  // Clinical history & tags
  final List<String> chronicConditions;
  final List<String> allergies;
  final List<LongitudinalVitalRecord> longitudinalHistory;
  final List<ShapFeatureImpact> shapFeatures;

  const Patient({
    required this.id,
    required this.nationalId,
    required this.mrn,
    required this.name,
    required this.age,
    required this.gender,
    required this.wardBed,
    required this.hospital,
    required this.severity,
    required this.riskScore,
    required this.modelConfidence,
    required this.rhythmType,
    required this.rhythmName,
    required this.heartRate,
    required this.respirationRate,
    required this.systolic,
    required this.diastolic,
    required this.bodyTemp,
    required this.fluidOverloadLiters,
    required this.fluidStatusLabel,
    required this.sedentaryPercentage,
    required this.troponin,
    required this.bnp,
    required this.fastingGlucose,
    required this.ldlChol,
    required this.hdlChol,
    required this.totalChol,
    required this.chronicConditions,
    required this.allergies,
    required this.longitudinalHistory,
    required this.shapFeatures,
  });
}
