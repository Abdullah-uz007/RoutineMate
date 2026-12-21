import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    final colors = {
      'Study': (AppTheme.primarySoft, AppTheme.primaryDark),
      'Health': (const Color(0xFFF0FDFA), AppTheme.accent),
      'Personal': (const Color(0xFFFFFBEB), AppTheme.warning),
    };
    final pair =
        colors[category] ?? (const Color(0xFFEFF6FF), AppTheme.primaryDark);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: pair.$1,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        category,
        style: TextStyle(
          color: pair.$2,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
