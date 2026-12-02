import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/lesson_plan.dart';
import '../../utils/constants/colors.dart';
import '../app_alert/app_alert_dialog.dart';

Future<bool> showLessonPlanDetail(BuildContext context, LessonPlan plan) async {
  final deleted = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    builder: (context) => _LessonPlanDetailSheet(plan: plan),
  );
  return deleted == true;
}

class _LessonPlanDetailSheet extends StatelessWidget {
  const _LessonPlanDetailSheet({required this.plan});

  final LessonPlan plan;

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('EEEE, d MMM yyyy').format(plan.date);
    final page = plan.page.trim();
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      plan.topic,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      [
                        plan.subjectName,
                        if (plan.classLabel.isNotEmpty) plan.classLabel,
                      ].join(' · '),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      page.isEmpty ? dateLabel : '$dateLabel  ·  Page $page',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.grey,
                      ),
                    ),
                    if (plan.objectives.trim().isNotEmpty) ...[
                      const SizedBox(height: 18),
                      const _SectionLabel('Objectives'),
                      const SizedBox(height: 6),
                      Text(
                        plan.objectives.trim(),
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: AppColors.textBody,
                        ),
                      ),
                    ],
                    if (plan.activities.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const _SectionLabel('Class activities'),
                      const SizedBox(height: 6),
                      Text(
                        plan.activities.trim(),
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: AppColors.textBody,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmDelete(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.red,
                    side: const BorderSide(color: AppColors.red),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text(
                    'Delete lesson plan',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await appAlertDialog(
      context,
      'This lesson plan will be removed from this device.',
      title: 'Delete lesson plan?',
      actionButtonTitle: 'Delete',
      cancelButtonTitle: 'Cancel',
    );
    if (confirmed == true && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: TextStyle(
        color: AppColors.primary,
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
      ),
    );
  }
}
