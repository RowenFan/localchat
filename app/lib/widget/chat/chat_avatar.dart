import 'package:flutter/material.dart';

/// A round avatar showing the first character of the peer's name. The colour
/// is derived from the certificate fingerprint, so one device keeps its colour
/// even when its name changes.
class ChatAvatar extends StatelessWidget {
  final String name;
  final String fingerprint;
  final double size;
  final bool ownDevice;
  const ChatAvatar({required this.name, required this.fingerprint, this.size = 40, this.ownDevice = false, super.key});

  static const _palette = [
    Color(0xFFF2A65A),
    Color(0xFFF4C95D),
    Color(0xFF8BD17C),
    Color(0xFF6CC4C9),
    Color(0xFF7FA7F5),
    Color(0xFFB48CF2),
    Color(0xFFF28CB1),
    Color(0xFFF08A7E),
  ];

  static Color colorFor(String fingerprint) {
    var hash = 0;
    for (final unit in fingerprint.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return _palette[hash % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '?' : String.fromCharCodes(trimmed.runes.take(1)).toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colorFor(fingerprint), shape: BoxShape.circle),
      child: ownDevice
          ? Icon(Icons.laptop_mac, size: size * 0.5, color: const Color(0xFF2A2730))
          : Text(
              initial,
              style: TextStyle(fontSize: size * 0.42, fontWeight: FontWeight.w600, color: const Color(0xFF2A2730), height: 1),
            ),
    );
  }
}
