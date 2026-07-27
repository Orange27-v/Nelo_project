import 'package:equatable/equatable.dart';

enum LeadsStatus { initial, loading, loaded, syncing, error }

class LeadsState extends Equatable {
  final LeadsStatus status;
  final List<Map<String, dynamic>> sentLeads;
  final List<Map<String, dynamic>> receivedLeads;
  final List<Map<String, dynamic>> syncedLeads;
  final String? message;

  const LeadsState({
    this.status = LeadsStatus.initial,
    this.sentLeads = const [],
    this.receivedLeads = const [],
    this.syncedLeads = const [],
    this.message,
  });

  @override
  List<Object?> get props => [status, sentLeads, receivedLeads, syncedLeads, message];

  LeadsState copyWith({
    LeadsStatus? status,
    List<Map<String, dynamic>>? sentLeads,
    List<Map<String, dynamic>>? receivedLeads,
    List<Map<String, dynamic>>? syncedLeads,
    String? message,
  }) {
    return LeadsState(
      status: status ?? this.status,
      sentLeads: sentLeads ?? this.sentLeads,
      receivedLeads: receivedLeads ?? this.receivedLeads,
      syncedLeads: syncedLeads ?? this.syncedLeads,
      message: message ?? this.message,
    );
  }
}
