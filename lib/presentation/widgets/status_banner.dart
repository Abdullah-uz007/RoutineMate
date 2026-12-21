import 'package:flutter/material.dart';

class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.message, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final background = isError ? Colors.red.shade50 : Colors.teal.shade50;
    final border = isError ? Colors.red.shade200 : Colors.teal.shade200;
    final foreground = isError ? Colors.red.shade800 : Colors.teal.shade900;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        message,
        style: TextStyle(color: foreground, fontWeight: FontWeight.w500),
      ),
    );
  }
}
