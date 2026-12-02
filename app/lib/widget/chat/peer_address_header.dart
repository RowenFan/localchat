import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/chat/chat_peer.dart';

String formatChatAddress(String? host, int? port) {
  if (host == null || host.isEmpty) return t.chat.unknownAddress;
  final formatted = host.contains(':') && !host.startsWith('[') ? '[$host]' : host;
  return port == null ? formatted : '$formatted:$port';
}

class PeerAddressHeader extends StatelessWidget {
  final ChatPeer peer;
  final bool online;
  const PeerAddressHeader({required this.peer, this.online = false, super.key});
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final secondary = text.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          peer.alias,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(shape: BoxShape.circle, color: online ? const Color(0xFF5CC97B) : colors.outline),
            ),
            const SizedBox(width: 6),
            Text(online ? t.chat.online : t.chat.offline, style: secondary),
            const SizedBox(width: 8),
            Flexible(
              child: SelectableText('${formatChatAddress(peer.host, peer.port)} · ${peer.platform ?? '—'}', style: secondary, maxLines: 1),
            ),
          ],
        ),
      ],
    );
  }
}
