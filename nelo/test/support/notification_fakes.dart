import 'package:nelo/data/repositories/notification_repository.dart';
import 'package:nelo/models/app_notification.dart';

/// A quiet inbox.
///
/// Needed by any widget test that renders a header, because the notification
/// bell now reads its unread dot from the real bloc rather than defaulting to
/// on. Defaults to nothing waiting, which is what most tests want.
class FakeNotifications implements NotificationRepository {
  FakeNotifications({this.unread = 0, this.notifications = const []});

  int unread;
  List<AppNotification> notifications;

  final List<String> marked = [];
  int inboxLoads = 0;

  @override
  Future<int> unreadCount() async => unread;

  @override
  Future<List<AppNotification>> inbox({int page = 1}) async {
    inboxLoads++;

    return notifications;
  }

  @override
  Future<void> markRead(String id) async => marked.add(id);

  @override
  Future<void> markAllRead() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}
