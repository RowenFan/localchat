import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:localsend_app/config/app_identity.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/home_page.dart';
import 'package:localsend_app/pages/home_page_controller.dart';
import 'package:localsend_app/provider/chat/chat_provider.dart';
import 'package:localsend_app/provider/chat/chat_repository_provider.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/util/native/tray_helper.dart';
import 'package:logging/logging.dart';
import 'package:refena_flutter/refena_flutter.dart';

final _logger = Logger('ChatNotification');

final chatNotificationProvider = Provider((ref) => ChatNotificationService(ref));

/// The text shown in a notification: one line, at most [maxLength] characters.
String notificationPreview(String text, {int maxLength = 160}) {
  final line = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  final runes = line.runes.toList();
  if (runes.length <= maxLength) return line;
  return '${String.fromCharCodes(runes.take(maxLength - 1))}…';
}

/// Shows a system notification for a new message while the user is not looking
/// at LocalChat (window unfocused, minimized or hidden to the tray).
///
/// Desktop only: on phones LocalChat only receives while it is open.
class ChatNotificationService {
  final Ref ref;
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<bool>? _ready;
  bool _askedPermission = false;

  ChatNotificationService(this.ref);

  static bool get supported => checkPlatform([TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux]);

  Future<bool> _init() => _ready ??= () async {
    try {
      final settings = InitializationSettings(
        macOS: const DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        linux: LinuxInitializationSettings(defaultActionName: t.chat.openChat),
        windows: const WindowsInitializationSettings(
          appName: AppIdentity.displayName,
          appUserModelId: AppIdentity.windowsMsixIdentity,
          guid: '6b0f5c4e-2d7a-4b5e-9f3c-8a1d2e4f6c70',
        ),
      );
      return await _plugin.initialize(
            settings: settings,
            onDidReceiveNotificationResponse: (response) => unawaited(_open(response.payload)),
          ) ??
          false;
    } catch (e) {
      _logger.warning('Notifications are unavailable: $e');
      return false;
    }
  }();

  /// A text from [peerFingerprint] was stored. Notifies unless the user is
  /// currently using the app.
  Future<void> newText(String peerFingerprint, String text) async {
    if (!supported || WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) return;
    if (!await _init()) return;
    if (!_askedPermission) {
      _askedPermission = true;
      await _plugin.resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, sound: true);
    }
    final repository = ref.read(chatRepositoryProvider);
    final peer = await repository.getPeer(peerFingerprint);
    final conversation = await repository.ensureConversation(peerFingerprint);
    await _plugin.show(
      // One notification per conversation: a newer message replaces the older one.
      id: conversation.id.hashCode & 0x7fffffff,
      title: peer?.alias ?? AppIdentity.displayName,
      body: notificationPreview(text),
      notificationDetails: const NotificationDetails(
        macOS: DarwinNotificationDetails(presentSound: true),
        linux: LinuxNotificationDetails(category: LinuxNotificationCategory.imReceived),
      ),
      payload: conversation.id,
    );
  }

  Future<void> _open(String? conversationId) async {
    await showFromTray();
    ref.redux(homePageControllerProvider).dispatch(ChangeTabAction(HomeTab.chat));
    if (conversationId != null) ref.read(chatViewProvider).select(conversationId);
  }
}
