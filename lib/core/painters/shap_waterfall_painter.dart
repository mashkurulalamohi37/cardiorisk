import 'package:flutter/material.dart';
import '../design_system/app_colors.dart';
import '../design_system/app_typography.dart';
import '../design_system/app_spacing.dart';

class ShapFeatureImpact {
  final String featureName;
  final String featureValue;
  final double shapValue; // Positive increases risk, negative decreases risk
  final String clinicalRationale;

  const ShapFeatureImpact({
    required this.featureName,
    required this.featureValue,
    required this.shapValue,
    required this.clinicalRationale,
  });
}

class ShapWaterfallWidget extends StatelessWidget {
  final List<ShapFeatureImpact> features;
  final double baseRisk; // e.g. 0.18 (18%)
  final double finalRisk; // e.g. 0.85 (85%)

  const ShapWaterfallWidget({
    super.key,
    required this.features,
    required this.baseRisk,
    required this.finalRisk,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("SHAP Feature Attribution (Local Patient XAI)", style: AppTypography.heading3),
                const SizedBox(height: 2),
                Text(
                  "Explains individual risk push factors vs. population baseline (18.0%)",
                  style: AppTypography.bodySm,
                ),
              ],
            ),
            Row(
              children: [
                _buildLegend("Increases Risk (+)", AppColors.severityCritical),
                const SizedBox(width: 12),
                _buildLegend("Protective / Decreases (-)", AppColors.severityStable),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: features.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final f = features[index];
            final isRiskIncrease = f.shapValue >= 0;
            final impactColor = isRiskIncrease ? AppColors.severityCritical : AppColors.severityStable;
            final barWidthPercent = (f.shapValue.abs() / 0.30).clamp(0.05, 1.0);

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.bgSurfaceSecondary.withOpacity(0.5),
                borderRadius: AppSpacing.roundedSm,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 120,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          f.featureName,
                          style: AppTypography.bodyMd.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          f.featureValue,
                          style: AppTypography.bodySm.copyWith(
                            fontFamily: 'monospace',
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: isRiskIncrease
                                  ? const SizedBox.shrink()
                                  : Align(
                                      alignment: Alignment.centerRight,
                                      child: Container(
                                        height: 8,
                                        width: 180 * barWidthPercent,
                                        decoration: BoxDecoration(
                                          color: impactColor,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                      ),
                                    ),
                            ),
                            Container(
                              width: 1.5,
                              height: 16,
                              color: AppColors.borderStrong,
                            ),
                            Expanded(
                              flex: 5,
                              child: isRiskIncrease
                                  ? Align(
                                      alignment: Alignment.centerLeft,
                                      child: Container(
                                        height: 8,
                                        width: 180 * barWidthPercent,
                                        decoration: BoxDecoration(
                                          color: impactColor,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          f.clinicalRationale,
                          style: AppTypography.bodySm.copyWith(fontSize: 10, color: AppColors.textTertiary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 55,
                    child: Text(
                      "${isRiskIncrease ? '+' : ''}${(f.shapValue * 100).toStringAsFixed(1)}%",
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: impactColor,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildLegend(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 5),
        Text(label, style: AppTypography.bodySm.copyWith(fontSize: 11)),
      ],
    );
  }
}
