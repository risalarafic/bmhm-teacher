import 'package:flutter/material.dart';

import '../../models/skilled_ai.dart';
import '../../utils/constants/colors.dart';

class AiActivityChoice {
  const AiActivityChoice({
    required this.activity,
    required this.detail,
    required this.icon,
  });

  final SkilledAiActivity activity;
  final String detail;
  final IconData icon;
}

const skilledAiActivityChoices = [
  AiActivityChoice(
    activity: SkilledAiActivity.lessonPlan,
    detail: 'A full lesson for this class',
    icon: Icons.edit_calendar_outlined,
  ),
  AiActivityChoice(
    activity: SkilledAiActivity.worksheet,
    detail: 'Practice for students',
    icon: Icons.assignment_outlined,
  ),
  AiActivityChoice(
    activity: SkilledAiActivity.quiz,
    detail: 'A short understanding check',
    icon: Icons.fact_check_outlined,
  ),
  AiActivityChoice(
    activity: SkilledAiActivity.chat,
    detail: 'Ask a teaching question',
    icon: Icons.forum_outlined,
  ),
];

class AiActivityTile extends StatelessWidget {
  const AiActivityTile({
    super.key,
    required this.choice,
    required this.selected,
    required this.onTap,
  });

  final AiActivityChoice choice;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.yellowSoft : AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(choice.icon, color: AppColors.primary, size: 26),
              const SizedBox(height: 10),
              Text(
                choice.activity.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                choice.detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 12,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
