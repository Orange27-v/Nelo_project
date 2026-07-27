import 'package:equatable/equatable.dart';
import 'package:nelo/models/insights.dart';

abstract class BusinessEvent extends Equatable {
  const BusinessEvent();

  @override
  List<Object?> get props => [];
}

class LoadBusinessProfile extends BusinessEvent {}

class UpdateBusinessCategory extends BusinessEvent {
  final String category;
  const UpdateBusinessCategory(this.category);

  @override
  List<Object?> get props => [category];
}

/// Load the insights figures for the current period.
class LoadBusinessInsights extends BusinessEvent {
  const LoadBusinessInsights();
}

/// Change the reporting window; the figures reload for it.
class InsightsPeriodChanged extends BusinessEvent {
  final InsightsPeriod period;
  const InsightsPeriodChanged(this.period);

  @override
  List<Object?> get props => [period];
}
