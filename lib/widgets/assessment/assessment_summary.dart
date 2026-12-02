import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/assessment.dart';
import '../../utils/constants/colors.dart';
import '../app_alert/app_alert_dialog.dart';

class AssessmentSummary extends StatelessWidget {
  const AssessmentSummary({super.key, required this.assessment});

  final Assessment assessment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _Stat(
            label: 'Marked',
            value: assessment.marks.isEmpty
                ? '0'
                : '${assessment.markedCount}/${assessment.marks.length}',
          ),
          _Stat(
            label: 'Average',
            value: formatAssessmentAverage(assessment.average),
          ),
          _Stat(label: 'Highest', value: assessment.highest?.toString() ?? '—'),
          _Stat(label: 'Max', value: '${assessment.maxMarks}'),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.grey,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

String assessmentDateLabel(DateTime date) =>
    DateFormat('d MMM yyyy').format(date);

Future<bool> confirmDeleteAssessment(BuildContext context) async {
  final confirmed = await appAlertDialog(
    context,
    'Marks for this assessment will be removed from this device.',
    title: 'Delete assessment?',
    actionButtonTitle: 'Delete',
    cancelButtonTitle: 'Cancel',
  );
  return confirmed == true;
}
