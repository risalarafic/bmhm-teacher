import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/study_material.dart';
import '../../utils/constants/colors.dart';
import '../app_alert/app_alert_dialog.dart';
import 'study_material_card.dart';

Future<bool> showStudyMaterialDetail(
  BuildContext context,
  StudyMaterial material,
) async {
  final deleted = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    builder: (context) => _StudyMaterialDetailSheet(material: material),
  );
  return deleted == true;
}

class _StudyMaterialDetailSheet extends StatelessWidget {
  const _StudyMaterialDetailSheet({required this.material});

  final StudyMaterial material;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('d MMM yyyy').format(material.date);
    final meta = [
      material.subjectName,
      if (material.classLabel.isNotEmpty) material.classLabel,
      date,
    ].join(' · ');
    final file = material.filePath.isEmpty ? null : File(material.filePath);
    final showImage =
        material.fileType == 'image' && file != null && file.existsSync();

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
                    Row(
                      children: [
                        Icon(
                          studyMaterialIcon(material.fileType),
                          color: studyMaterialColor(material.fileType),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          material.fileTypeLabel,
                          style: TextStyle(
                            color: studyMaterialColor(material.fileType),
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      material.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      meta,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (showImage) ...[
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(
                          File(material.filePath),
                          width: double.infinity,
                          height: 220,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ] else if (material.hasFile) ...[
                      const SizedBox(height: 16),
                      Text(
                        material.fileName.isEmpty
                            ? 'File is no longer on this device.'
                            : material.fileName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textBody,
                        ),
                      ),
                    ],
                    if (material.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        material.description.trim(),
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
                    'Delete material',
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
      'This study material will be removed from this device.',
      title: 'Delete study material?',
      actionButtonTitle: 'Delete',
      cancelButtonTitle: 'Cancel',
    );
    if (confirmed == true && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }
}
