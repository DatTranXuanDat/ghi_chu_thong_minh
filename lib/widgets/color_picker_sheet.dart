// lib/widgets/color_picker_sheet.dart

import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

class ColorPickerSheet extends StatelessWidget {
  final int currentColor;
  final ValueChanged<int> onColorSelected;

  const ColorPickerSheet({
    super.key,
    required this.currentColor,
    required this.onColorSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required int currentColor,
    required ValueChanged<int> onColorSelected,
  }) {
    return showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => ColorPickerSheet(
        currentColor: currentColor,
        onColorSelected: onColorSelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 8, bottom: 16),
            child: Text('Màu nền',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: AppTheme.noteColors.map((color) {
              final isSelected = color == currentColor;
              return GestureDetector(
                onTap: () {
                  onColorSelected(color);
                  Navigator.pop(context);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Color(color),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF202124)
                          : const Color(0xFFDADCE0),
                      width: isSelected ? 3 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 4)
                    ],
                  ),
                  child: isSelected
                      ? const Icon(Icons.check,
                          size: 18, color: Color(0xFF202124))
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}