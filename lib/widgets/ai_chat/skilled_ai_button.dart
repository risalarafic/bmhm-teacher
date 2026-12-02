import 'package:flutter/material.dart';

import '../../utils/constants/colors.dart';

class SkilledAiButton extends StatelessWidget {
  const SkilledAiButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const radius = 20.0;
    return Semantics(
      button: true,
      label: 'Skilled AI',
      child: Material(
        color: AppColors.white,
        elevation: 8,
        shadowColor: const Color(0x664B3FE0),
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 68,
            height: 68,
            child: Transform.scale(
              scale: 1.15,
              child: Image.asset(
                'assets/images/skilled_ai.jpg',
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
