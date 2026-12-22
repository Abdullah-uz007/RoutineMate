import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'bold_ui.dart';

/// Colour-coded category label (Study, Health, Personal).
class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    final style = CategoryStyle.of(category);
    return Tag(text: category, color: style.fill, icon: style.icon);
  }
}
