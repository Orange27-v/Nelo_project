import 'package:equatable/equatable.dart';
import 'package:nelo/models/insights.dart';

sealed class BusinessEvent extends Equatable {
  const BusinessEvent();

  @override
  List<Object?> get props => [];
}

/// Load the merchant profile and the insights for the current window.
class BusinessProfileRequested extends BusinessEvent {
  const BusinessProfileRequested({this.silent = false});

  final bool silent;

  @override
  List<Object?> get props => [silent];
}

class InsightsPeriodChanged extends BusinessEvent {
  const InsightsPeriodChanged(this.period);

  final InsightsPeriod period;

  @override
  List<Object?> get props => [period];
}

/// Edit the merchant's own details.
///
/// There is deliberately no verification field. Verification raises visibility
/// in Discover, so the server only accepts it from an administrator — a client
/// that could set it would be able to buy prominence by asking for it.
class BusinessProfileSubmitted extends BusinessEvent {
  const BusinessProfileSubmitted({
    this.name,
    this.category,
    this.tagline,
    this.description,
    this.email,
    this.phone,
    this.address,
    this.state,
    this.lga,
    this.workingHours,
  });

  final String? name;
  final String? category;
  final String? tagline;
  final String? description;
  final String? email;
  final String? phone;
  final String? address;
  final String? state;
  final String? lga;
  final Map<String, String>? workingHours;

  @override
  List<Object?> get props =>
      [name, category, tagline, description, email, phone, address, state, lga];
}

/// Replace the categories this business wants to reach.
///
/// A replacement, not an addition: narrowing the audience has to actually
/// narrow it, or a merchant can never stop reaching a category they regret.
class BusinessAudienceSubmitted extends BusinessEvent {
  const BusinessAudienceSubmitted(this.slugs);

  final List<String> slugs;

  @override
  List<Object?> get props => [slugs];
}

class BusinessMessageCleared extends BusinessEvent {
  const BusinessMessageCleared();
}
