import 'package:localsend_app/provider/chat/chat_notification_service.dart';
import 'package:test/test.dart';

void main() {
  test('notification preview is one line and cut at a character boundary', () {
    expect(notificationPreview('第一行\n第二行\t  结束'), '第一行 第二行 结束');
    expect(notificationPreview('${'👋' * 10}abc', maxLength: 5), '👋👋👋👋…');
    expect(notificationPreview('short', maxLength: 5), 'short');
  });
}
