class LongitudinalVitalRecord {
  final String visitLabel;
  final String date;
  final double systolic;
  final double diastolic;
  final int heartRate;
  final double troponin; // ng/L (normal < 0.014)
  final double bnp; // pg/mL (normal < 100)
  final double fastingGlucose; // mmol/L
  final double postMealGlucose; // mmol/L
  final double ldlCholesterol; // mg/dL
  final String clinicalNote;

  const LongitudinalVitalRecord({
    required this.visitLabel,
    required this.date,
    required this.systolic,
    required this.diastolic,
    required this.heartRate,
    required this.troponin,
    required this.bnp,
    required this.fastingGlucose,
    required this.postMealGlucose,
    required this.ldlCholesterol,
    required this.clinicalNote,
  });
}
