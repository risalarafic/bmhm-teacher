import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/study_material.dart';
import '../../utils/constants/colors.dart';

class StudyMaterialCard extends StatelessWidget {
  const StudyMaterialCard({
    super.key,
    required this.material,
    required this.onTap,
  });

  final StudyMaterial material;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = studyMaterialColor(material.fileType);
    final date = DateFormat('d MMM yyyy').format(material.date);
    final meta = [
      material.subjectName,
      if (material.classLabel.isNotEmpty) material.classLabel,
    ].join(' · ');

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
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    studyMaterialIcon(material.fileType),
                    color: color,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        material.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.grey,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        '$date  ·  ${material.fileTypeLabel}',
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

Color studyMaterialColor(String type) {
  switch (type) {
    case 'pdf':
      return const Color(0xFFE53935);
    case 'image':
    case 'doc':
      return AppColors.blue;
    case 'ppt':
      return const Color(0xFFE65100);
    case 'excel':
      return const Color(0xFF2E7D32);
    case 'video':
      return const Color(0xFF6A1B9A);
    default:
      return AppColors.primary;
  }
}

IconData studyMaterialIcon(String type) {
  switch (type) {
    case 'pdf':
      return Icons.picture_as_pdf_rounded;
    case 'image':
      return Icons.image_rounded;
    case 'doc':
      return Icons.description_rounded;
    case 'ppt':
      return Icons.slideshow_rounded;
    case 'excel':
      return Icons.table_chart_rounded;
    case 'video':
      return Icons.play_circle_rounded;
    case 'note':
      return Icons.sticky_note_2_outlined;
    default:
      return Icons.insert_drive_file_rounded;
  }
}
