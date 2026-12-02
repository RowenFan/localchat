import 'dart:async';

import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/chat/chat_conversation.dart';
import 'package:localsend_app/model/chat/chat_invitation.dart';
import 'package:localsend_app/model/chat/chat_message.dart';
import 'package:localsend_app/model/chat/chat_peer.dart';
import 'package:localsend_app/pages/chat/chat_page.dart';
import 'package:localsend_app/pages/home_page.dart';
import 'package:localsend_app/pages/home_page_controller.dart';
import 'package:localsend_app/provider/chat/chat_provider.dart';
import 'package:localsend_app/widget/chat/chat_avatar.dart';
import 'package:localsend_app/widget/chat/chat_round_button.dart';
import 'package:localsend_app/widget/chat/peer_address_header.dart';
import 'package:refena_flutter/refena_flutter.dart';

class ChatTab extends StatefulWidget {
  final Widget Function(String id, bool embedded, bool active) pageBuilder;
  const ChatTab({this.pageBuilder = _chatPage, super.key});
  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> {
  bool _ownOnly = false;
  int _handledSelection = -1;
  MaterialPageRoute<void>? _route;
  Future<void> _open(BuildContext context, ChatViewService service, bool wide) async {
    final id = service.selectedId;
    if (id == null || wide || _route != null) return;
    final route = MaterialPageRoute<void>(
      settings: RouteSettings(name: '/chat/$id'),
      builder: (routeContext) {
        // The homepage is offstage while this route is visible, so its LayoutBuilder
        // does not run on resize. Observe the visible route's window width instead.
        final width = MediaQuery.sizeOf(routeContext).width;
        if (width - HomePage.navigationWidth(width) >= 700) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _route?.isCurrent == true) Navigator.of(routeContext).pop();
          });
        }
        return widget.pageBuilder(id, false, true);
      },
    );
    setState(() => _route = route);
    await Navigator.of(context).push(route);
    await route.completed;
    if (mounted) setState(() => _route = null);
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read(chatViewProvider);
    final active = context.watch(homePageControllerProvider).currentTab == HomeTab.chat;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 700;
          if (active && service.selectedId != null && _handledSelection != service.selectionRevision) {
            _handledSelection = service.selectionRevision;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) unawaited(_open(context, service, wide));
            });
          }
          if (wide && _route?.isCurrent == true) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _route?.isCurrent == true) Navigator.of(context).pop();
            });
          }
          final conversations = service.conversations.where((c) => !_ownOnly || (service.peers[c.peerFingerprint]?.isOwnDevice ?? false)).toList();
          final colors = Theme.of(context).colorScheme;
          final list = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 14, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(t.chat.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                    ChatRoundButton(
                      tooltip: t.chat.newChat,
                      icon: Icons.add,
                      onPressed: () => context.redux(homePageControllerProvider).dispatch(OpenNearbyTransferAction(NearbySection.devices)),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _FilterPill(label: t.chat.allDevices, selected: !_ownOnly, onTap: () => setState(() => _ownOnly = false)),
                    _FilterPill(label: t.chat.ownDevice, selected: _ownOnly, onTap: () => setState(() => _ownOnly = true)),
                  ],
                ),
              ),
              if (service.failed) TextButton(onPressed: service.refresh, child: Text(t.chat.loadFailed)),
              Expanded(
                child: service.loading
                    ? const Center(child: CircularProgressIndicator())
                    : conversations.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            t.chat.empty,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: colors.onSurfaceVariant),
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                        itemCount: conversations.length,
                        itemBuilder: (context, index) {
                          final conversation = conversations[index];
                          final peer = service.peers[conversation.peerFingerprint];
                          if (peer == null) return const SizedBox.shrink();
                          final pending = service.requests.any(
                            (i) =>
                                i.peerFingerprint == peer.fingerprint &&
                                i.direction == MessageDirection.incoming &&
                                i.status == InvitationStatus.pending,
                          );
                          return ConversationRow(
                            peer: peer,
                            conversation: conversation,
                            pendingRequest: pending,
                            selected: wide && service.selectedId == conversation.id,
                            onTap: () => service.select(conversation.id),
                          );
                        },
                      ),
              ),
            ],
          );
          return ChatSplitLayout(
            wide: wide,
            list: list,
            detail: service.selectedId != null && _route == null
                ? KeyedSubtree(key: ValueKey(service.selectedId), child: widget.pageBuilder(service.selectedId!, true, active))
                : Center(child: Text(t.chat.choose)),
          );
        },
      ),
    );
  }
}

Widget _chatPage(String id, bool embedded, bool active) => ChatPage(conversationId: id, embedded: embedded, active: active);

class ChatSplitLayout extends StatelessWidget {
  final bool wide;
  final Widget list, detail;
  const ChatSplitLayout({required this.wide, required this.list, required this.detail, super.key});
  @override
  Widget build(BuildContext context) => wide
      ? Row(
          children: [
            SizedBox(
              width: 300,
              child: ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerLow, child: list),
            ),
            Expanded(
              child: ColoredBox(color: Theme.of(context).colorScheme.surface, child: detail),
            ),
          ],
        )
      : ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerLow, child: list);
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterPill({required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: selected ? colors.secondaryContainer : Colors.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: selected ? colors.onSurface : colors.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

/// One conversation in the list: avatar, name, newest message and time.
class ConversationRow extends StatelessWidget {
  final ChatPeer peer;
  final ChatConversation conversation;
  final bool pendingRequest, selected;
  final VoidCallback onTap;
  const ConversationRow({
    required this.peer,
    required this.conversation,
    required this.pendingRequest,
    required this.selected,
    required this.onTap,
    super.key,
  });

  String get _preview {
    if (pendingRequest) return t.chat.requestIncoming;
    return switch (conversation.lastKind) {
      MessageKind.text => (conversation.lastText ?? '').replaceAll(RegExp(r'\s+'), ' ').trim(),
      MessageKind.attachment => t.chat.transferActive,
      null => formatChatAddress(peer.host, peer.port),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final unread = conversation.unreadCount;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: selected ? colors.surfaceContainerHigh : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              children: [
                ChatAvatar(name: peer.alias, fingerprint: peer.fingerprint, ownDevice: peer.isOwnDevice),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        peer.alias,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: pendingRequest ? colors.primary : colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatListTime(conversation.lastActivity), style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant)),
                    const SizedBox(height: 4),
                    if (unread > 0)
                      Badge(label: Text('$unread'), backgroundColor: colors.primary, textColor: colors.onPrimary)
                    else if (pendingRequest)
                      Icon(Icons.mail_outline, size: 16, color: colors.primary)
                    else
                      const SizedBox(height: 16),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Today: 14:05. Earlier: 12/2. Nothing for a conversation without activity.
String formatListTime(int epochMs, {DateTime? now}) {
  if (epochMs <= 0 || epochMs > 8640000000000000) return '';
  final time = DateTime.fromMillisecondsSinceEpoch(epochMs).toLocal();
  final today = now ?? DateTime.now();
  if (time.year == today.year && time.month == today.month && time.day == today.day) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
  return '${time.month}/${time.day}';
}
