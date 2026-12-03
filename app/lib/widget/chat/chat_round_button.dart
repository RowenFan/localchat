import 'package:flutter/material.dart';

/// A small circular icon button on a quiet filled background, used in chat headers.
class ChatRoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  const ChatRoundButton({required this.icon, required this.tooltip, required this.onPressed, super.key});
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    iconSize: 18,
    style: IconButton.styleFrom(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      fixedSize: const Size(34, 34),
      minimumSize: const Size(34, 34),
      padding: EdgeInsets.zero,
    ),
    icon: Icon(icon),
  );
}
