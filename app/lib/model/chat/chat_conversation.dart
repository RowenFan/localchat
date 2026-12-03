import 'package:localsend_app/model/chat/chat_message.dart';

class ChatConversation {
  final String id;
  final String peerFingerprint;
  final int lastActivity;
  final int unreadCount;

  /// The newest message, for the conversation list preview. Null when the
  /// conversation has no messages yet.
  final String? lastText;
  final MessageKind? lastKind;
  final MessageDirection? lastDirection;
  const ChatConversation({
    required this.id,
    required this.peerFingerprint,
    required this.lastActivity,
    required this.unreadCount,
    this.lastText,
    this.lastKind,
    this.lastDirection,
  });
}
