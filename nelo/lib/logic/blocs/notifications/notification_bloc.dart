import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/notification_repository.dart';
import 'package:nelo/models/app_notification.dart';

sealed class NotificationEvent extends Equatable {
  const NotificationEvent();

  @override
  List<Object?> get props => [];
}

class NotificationsRequested extends NotificationEvent {
  const NotificationsRequested({this.silent = false});

  final bool silent;

  @override
  List<Object?> get props => [silent];
}

/// Just the badge. Cheap enough to run on resume and after anything that
/// might have produced a notification.
class UnreadCountRequested extends NotificationEvent {
  const UnreadCountRequested();
}

class NotificationRead extends NotificationEvent {
  const NotificationRead(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

class AllNotificationsRead extends NotificationEvent {
  const AllNotificationsRead();
}

/// A push arrived while the app was open. The badge moved, so re-read it.
class PushReceived extends NotificationEvent {
  const PushReceived();
}

enum NotificationStatus { initial, loading, ready, failed }

class NotificationState extends Equatable {
  const NotificationState({
    this.status = NotificationStatus.initial,
    this.notifications = const [],
    this.unread = 0,
    this.message,
  });

  final NotificationStatus status;
  final List<AppNotification> notifications;

  /// Kept separate from `notifications.where(isUnread).length`, because the
  /// badge has to be right before the list has ever been loaded — the bell is
  /// on every screen and the inbox is on none of them.
  final int unread;

  final String? message;

  bool get isLoading => status == NotificationStatus.loading;

  bool get hasLoaded => status == NotificationStatus.ready;

  bool get hasUnread => unread > 0;

  NotificationState copyWith({
    NotificationStatus? status,
    List<AppNotification>? notifications,
    int? unread,
    String? message,
  }) =>
      NotificationState(
        status: status ?? this.status,
        notifications: notifications ?? this.notifications,
        unread: unread ?? this.unread,
        message: message,
      );

  @override
  List<Object?> get props => [status, notifications, unread, message];
}

/// The inbox.
///
/// Reads are marked optimistically and not rolled back. That is deliberate and
/// is the opposite of how the consent switches behave: getting a read receipt
/// wrong costs somebody a badge that is briefly off, whereas getting a consent
/// switch wrong tells them they withdrew permission when they did not.
class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  NotificationBloc({required NotificationRepository notifications})
      : _notifications = notifications,
        super(const NotificationState()) {
    on<NotificationsRequested>(_onRequested);
    on<UnreadCountRequested>(_onUnreadCount);
    on<NotificationRead>(_onRead);
    on<AllNotificationsRead>(_onAllRead);
    on<PushReceived>((_, __) => add(const UnreadCountRequested()));
  }

  final NotificationRepository _notifications;

  Future<void> _onRequested(
    NotificationsRequested event,
    Emitter<NotificationState> emit,
  ) async {
    if (!event.silent) {
      emit(state.copyWith(status: NotificationStatus.loading));
    }

    try {
      final inbox = await _notifications.inbox();

      emit(state.copyWith(
        status: NotificationStatus.ready,
        notifications: inbox,
        unread: inbox.where((n) => n.isUnread).length,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: state.hasLoaded
            ? NotificationStatus.ready
            : NotificationStatus.failed,
        message: friendlyError(error),
      ));
    }
  }

  Future<void> _onUnreadCount(
    UnreadCountRequested event,
    Emitter<NotificationState> emit,
  ) async {
    try {
      emit(state.copyWith(unread: await _notifications.unreadCount()));
    } on ApiException {
      // A badge that could not be refreshed is not worth telling anybody
      // about. The last count stays until the next attempt.
    }
  }

  Future<void> _onRead(
    NotificationRead event,
    Emitter<NotificationState> emit,
  ) async {
    final target = state.notifications
        .where((notification) => notification.id == event.id)
        .firstOrNull;

    if (target == null || !target.isUnread) return;

    emit(state.copyWith(
      notifications: [
        for (final notification in state.notifications)
          if (notification.id == event.id) notification.asRead() else notification,
      ],
      unread: state.unread > 0 ? state.unread - 1 : 0,
    ));

    try {
      await _notifications.markRead(event.id);
    } on ApiException {
      // Left as read on screen. The next load corrects it, and a row that
      // flicks back to unread under somebody's finger is worse than a badge
      // that is briefly one out.
    }
  }

  Future<void> _onAllRead(
    AllNotificationsRead event,
    Emitter<NotificationState> emit,
  ) async {
    emit(state.copyWith(
      notifications: state.notifications
          .map((notification) => notification.asRead())
          .toList(growable: false),
      unread: 0,
    ));

    try {
      await _notifications.markAllRead();
    } on ApiException catch (error) {
      emit(state.copyWith(message: friendlyError(error)));
      add(const NotificationsRequested(silent: true));
    }
  }
}
