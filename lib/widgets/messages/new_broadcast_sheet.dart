import 'package:flutter/material.dart';

import '../../utils/constants/colors.dart';

class BroadcastItem {
  const BroadcastItem({
    required this.title,
    required this.details,
    required this.audience,
    required this.dateLabel,
  });

  final String title;
  final String details;
  final String audience;
  final String dateLabel;
}

Future<BroadcastItem?> showNewBroadcastSheet(BuildContext context) {
  return showModalBottomSheet<BroadcastItem>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    builder: (context) => const _NewBroadcastSheet(),
  );
}

class _NewBroadcastSheet extends StatefulWidget {
  const _NewBroadcastSheet();

  @override
  State<_NewBroadcastSheet> createState() => _NewBroadcastSheetState();
}

class _NewBroadcastSheetState extends State<_NewBroadcastSheet> {
  static const _audiences = [
    'All classes',
    'G-IX - A',
    'G-IX - B',
    'G-VII - C',
    'G-VIII - A',
    'G-VIII - B',
    'G-X - C',
    'G-X - D',
  ];

  final _title = TextEditingController();
  final _details = TextEditingController();
  String _audience = 'All classes';

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  void _send() {
    if (_title.text.trim().isEmpty) return;
    Navigator.pop(
      context,
      BroadcastItem(
        title: _title.text.trim(),
        details: _details.text.trim(),
        audience: _audience,
        dateLabel: 'Today',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'New Broadcast',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _title,
                          decoration: _decoration('Title'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _details,
                          maxLines: 4,
                          decoration: _decoration('Message'),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Audience',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _audiences.map((option) {
                            final selected = option == _audience;
                            return InkWell(
                              onTap: () => setState(() => _audience = option),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.yellowSoft
                                      : AppColors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                ),
                                child: Text(
                                  option,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.textDark,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _send,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Send Broadcast',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400),
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.primary, width: 1.4),
      ),
    );
  }
}
