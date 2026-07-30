import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/notification_repository.dart';
import 'package:nelo/logic/blocs/notifications/notification_bloc.dart';
import 'package:nelo/models/app_notification.dart';

/// The inbox.
///
/// Reads are optimistic and are deliberately NOT rolled back — the opposite of
/// how the consent switches behave. Getting a read receipt wrong costs a badge
/// that is briefly one out; getting a consent switch wrong tells somebody they
/// withdrew permission when they did not.
void main() {
  late _StubNotifications notifications;

  setUp(() => notifications = _StubNotifications());

  NotificationBloc build() =>
      NotificationBloc(notifications: notifications);

  Future<NotificationState> settled(NotificationBloc bloc) =>
      bloc.stream.firstWhere((state) => !state.isLoading);

  test('counts unread from the inbox it just loaded', () async {
    notifications.inbox_ = [
      _notification('1', read: false),
      _notification('2', read: true),
      _notification('3', read: false),
    ];

    final bloc = build();
    final done = settled(bloc);

    bloc.add(const NotificationsRequested());

    expect((await done).unread, 2);

    await bloc.close();
  });

  test('keeps a badge that could not be refreshed rather than zeroing it',
      () async {
    notifications.unread_ = 4;

    final bloc = build();
    final first = bloc.stream.firstWhere((state) => state.unread == 4);
    bloc.add(const UnreadCountRequested());
    await first;

    notifications.failure = const NetworkException();

    bloc.add(const UnreadCountRequested());
    await Future<void>.delayed(Duration.zero);

    // A badge nobody could refresh is not worth a message, and zeroing it
    // would hide something that is genuinely waiting.
    expect(bloc.state.unread, 4);
    expect(bloc.state.message, isNull);

    await bloc.close();
  });

  test('marking one read moves the row and the badge together', () async {
    notifications.inbox_ = [
      _notification('1', read: false),
      _notification('2', read: false),
    ];

    final bloc = build();
    final loaded = settled(bloc);
    bloc.add(const NotificationsRequested());
    await loaded;

    final read = bloc.stream.firstWhere((state) => state.unread == 1);
    bloc.add(const NotificationRead('1'));

    final state = await read;

    expect(state.notifications.first.isUnread, isFalse);
    expect(notifications.marked, ['1']);

    await bloc.close();
  });

  test('a read that the server refused stays read on screen', () async {
    notifications.inbox_ = [_notification('1', read: false)];

    final bloc = build();
    final loaded = settled(bloc);
    bloc.add(const NotificationsRequested());
    await loaded;

    notifications.failure = const NetworkException();

    bloc.add(const NotificationRead('1'));
    await Future<void>.delayed(Duration.zero);

    // A row that flicks back to unread under somebody's finger is worse than
    // a badge that is briefly one out. The next load corrects it.
    expect(bloc.state.notifications.single.isUnread, isFalse);
    expect(bloc.state.unread, 0);

    await bloc.close();
  });

  test('marking one read twice does not double-count the badge', () async {
    notifications.inbox_ = [
      _notification('1', read: false),
      _notification('2', read: false),
    ];

    final bloc = build();
    final loaded = settled(bloc);
    bloc.add(const NotificationsRequested());
    await loaded;

    bloc.add(const NotificationRead('1'));
    bloc.add(const NotificationRead('1'));
    await Future<void>.delayed(Duration.zero);

    // The second is a no-op because the row is already read — otherwise a
    // double tap would take the badge below what is actually waiting.
    expect(bloc.state.unread, 1);
    expect(notifications.marked, ['1']);

    await bloc.close();
  });

  test('a failed first load shows the error', () async {
    notifications.failure = const NetworkException();

    final bloc = build();
    final done = settled(bloc);

    bloc.add(const NotificationsRequested());

    expect((await done).status, NotificationStatus.failed);

    await bloc.close();
  });

  test('a push arriving refreshes the badge without a full load', () async {
    notifications.unread_ = 7;

    final bloc = build();
    final done = bloc.stream.firstWhere((state) => state.unread == 7);

    bloc.add(const PushReceived());

    await done;

    // The bell is on every header and the inbox is on none of them, so the
    // count has to move without the list being fetched.
    expect(notifications.inboxLoads, 0);

    await bloc.close();
  });
}

AppNotification _notification(String id, {required bool read}) =>
    AppNotification(
      id: id,
      title: 'Reward cleared',
      body: '₦25 is yours',
      route: '/wallet',
      createdAt: DateTime(2026, 7, 30, 9),
      readAt: read ? DateTime(2026, 7, 30, 10) : null,
    );

class _StubNotifications implements NotificationRepository {
  List<AppNotification> inbox_ = const [];
  int unread_ = 0;
  ApiException? failure;

  final List<String> marked = [];
  int inboxLoads = 0;

  @override
  Future<List<AppNotification>> inbox({int page = 1}) async {
    _maybeThrow();

    inboxLoads++;

    return inbox_;
  }

  @override
  Future<int> unreadCount() async {
    _maybeThrow();

    return unread_;
  }

  @override
  Future<void> markRead(String id) async {
    _maybeThrow();

    marked.add(id);
  }

  @override
  Future<void> markAllRead() async => _maybeThrow();

  void _maybeThrow() {
    final error = failure;

    if (error != null) {
      failure = null;
      throw error;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}
