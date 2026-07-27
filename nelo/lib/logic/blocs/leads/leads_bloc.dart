import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/leads/leads_event.dart';
import 'package:nelo/logic/blocs/leads/leads_state.dart';

class LeadsBloc extends Bloc<LeadsEvent, LeadsState> {
  LeadsBloc() : super(const LeadsState()) {
    on<LoadLeads>(_onLoadLeads);
    on<SyncLead>(_onSyncLead);
    on<DeclineLead>(_onDeclineLead);
    on<FlagLead>(_onFlagLead);
    on<CancelSentLead>(_onCancelSentLead);
  }

  void _onLoadLeads(LoadLeads event, Emitter<LeadsState> emit) {
    emit(state.copyWith(status: LeadsStatus.loading));
    
    final sent = [
      {
        'name': 'Gadget Galaxy',
        'category': 'Electronics',
        'time': 'Sent 2h ago',
        'image': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
        'isVerified': true,
      },
      {
        'name': 'Wellness Pharmacy',
        'category': 'Health',
        'time': 'Sent 1d ago',
        'image': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&auto=format&fit=crop&q=80',
        'isVerified': true,
      },
    ];

    final received = [
      {
        'name': 'Chidi Azuike',
        'category': 'Tech Lead',
        'time': 'Received 15m ago',
        'image': 'https://i.pravatar.cc/150?u=chidi',
        'isVerified': true,
      },
      {
        'name': 'Sarah Alabi',
        'category': 'Retailer',
        'time': 'Received 1h ago',
        'image': 'https://i.pravatar.cc/150?u=sarah',
        'isVerified': false,
      },
    ];

    final synced = [
      {
        'name': 'Jessica Pearson',
        'category': 'Legal Consultant',
        'time': 'Synced 3h ago',
        'image': 'https://i.pravatar.cc/150?u=jessica',
        'isVerified': true,
        'isFlagged': true,
      },
      {
        'name': 'Louis Litt',
        'category': 'Financial Analyst',
        'time': 'Synced 2d ago',
        'image': 'https://i.pravatar.cc/150?u=louis',
        'isVerified': true,
        'isFlagged': false,
      },
    ];

    emit(state.copyWith(
      status: LeadsStatus.loaded,
      sentLeads: sent,
      receivedLeads: received,
      syncedLeads: synced,
    ));
  }

  Future<void> _onSyncLead(SyncLead event, Emitter<LeadsState> emit) async {
    emit(state.copyWith(status: LeadsStatus.syncing));
    await Future.delayed(const Duration(seconds: 1));
    
    final updatedReceived = List<Map<String, dynamic>>.from(state.receivedLeads)
      ..removeWhere((l) => l['name'] == event.lead['name']);
    
    final updatedSynced = List<Map<String, dynamic>>.from(state.syncedLeads)
      ..add({
        ...event.lead,
        'time': 'Synced just now',
      });

    emit(state.copyWith(
      status: LeadsStatus.loaded,
      receivedLeads: updatedReceived,
      syncedLeads: updatedSynced,
      message: '${event.lead['name']} synced successfully',
    ));
  }

  void _onDeclineLead(DeclineLead event, Emitter<LeadsState> emit) {
    final updatedReceived = List<Map<String, dynamic>>.from(state.receivedLeads)
      ..removeWhere((l) => l['name'] == event.lead['name']);

    emit(state.copyWith(
      receivedLeads: updatedReceived,
      message: 'Request declined',
    ));
  }

  Future<void> _onFlagLead(FlagLead event, Emitter<LeadsState> emit) async {
    emit(state.copyWith(status: LeadsStatus.syncing));
    await Future.delayed(const Duration(seconds: 1));
    
    final updatedSynced = state.syncedLeads.map((l) {
      if (l['name'] == event.lead['name']) {
        return {...l, 'isFlagged': true};
      }
      return l;
    }).toList();

    emit(state.copyWith(
      status: LeadsStatus.loaded,
      syncedLeads: updatedSynced,
      message: 'Lead flagged successfully for: ${event.reason}',
    ));
  }

  void _onCancelSentLead(CancelSentLead event, Emitter<LeadsState> emit) {
    final updatedSent = List<Map<String, dynamic>>.from(state.sentLeads)
      ..removeWhere((l) => l['name'] == event.lead['name']);

    emit(state.copyWith(
      sentLeads: updatedSent,
      message: 'Request cancelled',
    ));
  }
}
