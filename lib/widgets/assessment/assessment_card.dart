import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/assessment.dart';
import '../../utils/constants/colors.dart';

class AssessmentCard extends StatelessWidget {
  const AssessmentCard({
    super.key,
    required this.assessment,
    required this.onTap,
  });

  final Assessment assessment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = assessmentTypeColor(assessment.type);
    final date = DateFormat('d MMM yyyy').format(assessment.date);
    final marked = assessment.marks.isEmpty
        ? 'No students yet'
        : '${assessment.markedCount}/${assessment.marks.length} marked';
    final average = formatAssessmentAverage(assessment.average);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    assessmentTypeIcon(assessment.type),
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        assessment.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          assessment.type,
                          if (assessment.subjectName.isNotEmpty)
                            assessment.subjectName,
                          if (assessment.classLabel.isNotEmpty)
                            assessment.classLabel,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.grey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$date  ·  $marked  ·  Avg $average/${assessment.maxMarks}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.grey,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Color assessmentTypeColor(String type) {
  switch (type) {
    case AssessmentTypes.quiz:
      return AppColors.blue;
    case AssessmentTypes.project:
      return const Color(0xFF7E57C2);
    case AssessmentTypes.oral:
      return const Color(0xFFD97706);
    case AssessmentTypes.assignment:
      return AppColors.primaryDark;
    default:
      return AppColors.primary;
  }
}

IconData assessmentTypeIcon(String type) {
  switch (type) {
    case AssessmentTypes.quiz:
      return Icons.quiz_outlined;
    case AssessmentTypes.project:
      return Icons.science_outlined;
    case AssessmentTypes.oral:
      return Icons.record_voice_over_outlined;
    case AssessmentTypes.assignment:
      return Icons.assignment_outlined;
    default:
      return Icons.fact_check_outlined;
  }
}
