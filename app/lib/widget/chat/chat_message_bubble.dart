import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/chat/chat_message.dart';

String deliveryLabel(DeliveryState state) => switch (state) {
  DeliveryState.queued => t.chat.queued,
  DeliveryState.sending => t.chat.sending,
  DeliveryState.delivered => t.chat.delivered,
  DeliveryState.unconfirmed => t.chat.unconfirmed,
  DeliveryState.failed => t.chat.failed,
  DeliveryState.rejected => t.chat.rejected,
};

/// Today: 19:42. Other days: 12/1 19:42.
String formatMessageTime(DateTime time, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final clock = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  if (time.year == today.year && time.month == today.month && time.day == today.day) return clock;
  return '${time.month}/${time.day} $clock';
}

class ChatMessageBubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onRetry;
  final Widget? attachment;

  /// Shown beside incoming messages.
  final Widget? avatar;
  const ChatMessageBubble({required this.message, this.onRetry, this.attachment, this.avatar, super.key});
  @override
  Widget build(BuildContext context) {
    final outgoing = message.direction == MessageDirection.outgoing;
    final colors = Theme.of(context).colorScheme;
    final meta = Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant);
    // Wire timestamps are signed i64; DateTime supports a smaller range. Keep
    // even previously saved hostile timestamps readable without altering order.
    final time = message.sentAtMs >= -8640000000000000 && message.sentAtMs <= 8640000000000000
        ? DateTime.fromMillisecondsSinceEpoch(message.sentAtMs).toLocal()
        : null;
    const radius = Radius.circular(18);
    const tail = Radius.circular(6);
    final bubbleColor = attachment != null ? colors.surfaceContainerHigh : (outgoing ? colors.primary : colors.surfaceContainerHighest);
    final textColor = attachment == null && outgoing ? colors.onPrimary : colors.onSurface;
    final bubble = Container(
      constraints: const BoxConstraints(maxWidth: 520),
      padding: attachment != null ? const EdgeInsets.all(4) : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: BorderRadius.only(
          topLeft: radius,
          topRight: radius,
          bottomLeft: outgoing ? radius : tail,
          bottomRight: outgoing ? tail : radius,
        ),
      ),
      child:
          attachment ??
          SelectableText(
            message.text ?? t.chat.transferActive,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: textColor, height: 1.4),
          ),
    );
    final details = Padding(
      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(time == null ? '—' : formatMessageTime(time), style: meta),
          if (outgoing && message.kind == MessageKind.text)
            Tooltip(
              message: message.deliveryState == DeliveryState.delivered ? t.chat.receiptHint : deliveryLabel(message.deliveryState),
              child: Text(
                deliveryLabel(message.deliveryState),
                style: meta?.copyWith(
                  color: {DeliveryState.failed, DeliveryState.rejected, DeliveryState.unconfirmed}.contains(message.deliveryState)
                      ? colors.error
                      : null,
                ),
              ),
            ),
          if (onRetry != null && message.deliveryState == DeliveryState.unconfirmed && message.attemptCount >= 4)
            TextButton(onPressed: onRetry, child: Text(t.chat.retry)),
        ],
      ),
    );
    final column = Column(
      crossAxisAlignment: outgoing ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [bubble, details],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Row(
        mainAxisAlignment: outgoing ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!outgoing && avatar != null) ...[
            Padding(padding: const EdgeInsets.only(bottom: 22), child: avatar!),
            const SizedBox(width: 10),
          ],
          Flexible(child: column),
        ],
      ),
    );
  }
}
