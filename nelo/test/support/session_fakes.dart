import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/models/session.dart';

/// A signed-in session for widget tests.
///
/// The dashboard headers read the name and the verification mark straight off
/// the session now, so any test that pumps one needs an AppBloc that is
/// actually signed in — not merely present.
class FakeSessions implements SessionRepository {
  FakeSessions(this._current);

  Session? _current;

  @override
  Session? get current => _current;

  @override
  void remember(Session session) => _current = session;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

const customerSession = Session(
  user: SessionUser(id: 1, phone: '+2348031234567', name: 'Ada Nwosu'),
  profile: SessionProfile.customer,
  nextStep: OnboardingStep.done,
  token: 'issued-token',
);

const businessSession = Session(
  user: SessionUser(id: 1, phone: '+2348031234567', name: 'Emeka'),
  profile: SessionProfile.business,
  nextStep: OnboardingStep.done,
  business: SessionBusiness(
    id: 1,
    name: 'Emeka Fashions',
    category: 'Fashion & Apparel',
    state: 'Lagos',
    lga: 'Ikeja',
  ),
  token: 'issued-token',
);

/// An AppBloc already carrying [session].
AppBloc signedInApp(Session session) =>
    AppBloc(sessions: FakeSessions(session))..add(SessionRefreshed(session));
