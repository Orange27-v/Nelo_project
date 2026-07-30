import 'package:equatable/equatable.dart';

/// One row in the inbox.
///
/// The inbox is the product and push is a courtesy: everything the server
/// sends lands here whether or not the person allowed notifications, so
/// nothing important is ever only a push somebody missed.
class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.route,
    this.payload = const {},
    this.readAt,
  });

  final String id;
  final String title;
  final String body;

  /// Where tapping it goes. Null only for a notification with genuinely
  /// nowhere to send somebody, which the server tries hard not to produce.
  final String? route;

  final Map<String, dynamic> payload;

  final DateTime createdAt;
  final DateTime? readAt;

  bool get isUnread => readAt == null;

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'].toString(),
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        route: json['route'] as String?,
        payload: (json['payload'] as Map?)?.cast<String, dynamic>() ?? const {},
        createdAt: DateTime.parse(json['created_at'].toString()),
        readAt: json['read_at'] == null
            ? null
            : DateTime.tryParse(json['read_at'].toString()),
      );

  AppNotification asRead() => AppNotification(
        id: id,
        title: title,
        body: body,
        route: route,
        payload: payload,
        createdAt: createdAt,
        readAt: readAt ?? DateTime.now(),
      );

  @override
  List<Object?> get props => [id, readAt];
}
