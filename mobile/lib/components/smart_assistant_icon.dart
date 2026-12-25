import 'package:flutter/material.dart';

import 'app_icon.dart';

/// Friendly robot artwork shared with the assistant entry points.
class SmartAssistantIcon extends StatelessWidget {
  const SmartAssistantIcon({super.key, this.size = 23, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      AppIcon('assistantChat', size: size, color: color);
}
