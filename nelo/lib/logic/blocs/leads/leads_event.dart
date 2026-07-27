import 'package:equatable/equatable.dart';

abstract class LeadsEvent extends Equatable {
  const LeadsEvent();

  @override
  List<Object?> get props => [];
}

class LoadLeads extends LeadsEvent {}

class SyncLead extends LeadsEvent {
  final Map<String, dynamic> lead;
  const SyncLead(this.lead);

  @override
  List<Object?> get props => [lead];
}

class DeclineLead extends LeadsEvent {
  final Map<String, dynamic> lead;
  const DeclineLead(this.lead);

  @override
  List<Object?> get props => [lead];
}

class FlagLead extends LeadsEvent {
  final Map<String, dynamic> lead;
  final String reason;
  const FlagLead(this.lead, this.reason);

  @override
  List<Object?> get props => [lead, reason];
}

class CancelSentLead extends LeadsEvent {
  final Map<String, dynamic> lead;
  const CancelSentLead(this.lead);

  @override
  List<Object?> get props => [lead];
}
