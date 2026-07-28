import 'package:flutter/foundation.dart';
import 'package:nelo/data/api_client.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/token_store.dart';
import 'package:nelo/models/session.dart';

/// Everything about being signed in.
///
/// The one place that writes the token, so there is a single answer to "how
/// did this device end up authenticated" — and a single place that clears it.
class SessionRepository {
  SessionRepository({required ApiClient api, required TokenStore tokens})
      : _api = api,
        _tokens = tokens;

  final ApiClient _api;
  final TokenStore _tokens;

  Session? _cached;

  /// The session in hand, if one has been loaded this launch.
  Session? get current => _cached;

  Future<bool> hasToken() => _tokens.hasToken();

  /// Ask the server who this token belongs to and what is still missing.
  ///
  /// Throws `SessionExpiredException` when the token has been rejected — by
  /// which point the client has already cleared it.
  Future<Session> restore() async {
    final session = Session.fromJson(await _api.get('/session'));

    return _cached = session;
  }

  /// Send a code. `purpose` is `signup` or `login`; the server refuses the
  /// wrong one rather than quietly creating a second account.
  Future<OtpChallenge> requestOtp({
    required String phone,
    required bool isSignup,
  }) async {
    final body = await _api.post('/auth/otp/request', body: {
      'phone': phone,
      'purpose': isSignup ? 'signup' : 'login',
    });

    return OtpChallenge.fromJson(body);
  }

  /// Verify a code and take the session it returns.
  ///
  /// The token is written to secure storage here, before the session is
  /// returned, so no caller can end up with a session it cannot authenticate.
  Future<Session> verifyOtp({
    required String phone,
    required String code,
    SessionProfile profile = SessionProfile.customer,
    String? deviceName,
  }) async {
    final session = Session.fromJson(await _api.post('/auth/otp/verify', body: {
      'phone': phone,
      'code': code,
      'profile': profile.wire,
      if (deviceName != null) 'device_name': deviceName,
    }));

    await _persist(session);

    return _cached = session;
  }

  /// Swap between the customer and business dashboards.
  ///
  /// Mints a new token and revokes the old one — a token that gains reach over
  /// time is one that outlives the reason it was granted.
  Future<Session> switchProfile() async {
    final session =
        Session.fromJson(await _api.post('/auth/switch-profile'));

    await _persist(session);

    return _cached = session;
  }

  /// Attach a merchant profile to the signed-in account.
  ///
  /// Called with a CUSTOMER token — a business token cannot exist until the
  /// profile does — and returns a business one.
  Future<Session> createBusinessProfile(Map<String, Object?> profile) async {
    final session = Session.fromJson(
      await _api.post('/business-profile', body: profile),
    );

    await _persist(session);

    return _cached = session;
  }

  /// Sign out of this device only.
  ///
  /// Always succeeds locally. Signing out is an instruction, not a request:
  /// a device somebody has asked to sign out of must not stay signed in
  /// because the network happened to be down, and rethrowing here would leave
  /// the router sitting on a dashboard with no token behind it.
  ///
  /// The trade-off is deliberate. If the revoke call never lands, the token
  /// stays valid server-side until it expires — but it is gone from this
  /// device, and `auth/devices` can revoke it from another. Leaving somebody
  /// signed in on a phone they are handing over is the worse failure.
  ///
  /// Returns whether the server was actually told.
  Future<bool> signOut() async {
    var revoked = false;

    try {
      await _api.post('/auth/logout');
      revoked = true;
    } on ApiException catch (e) {
      debugPrint('Sign-out could not reach the server: ${e.code}');
    } finally {
      _cached = null;
      await _tokens.clear();
    }

    return revoked;
  }

  /// Drop the local session without telling the server — used when the server
  /// has already rejected the token.
  Future<void> forget() async {
    _cached = null;
    await _tokens.clear();
  }

  /// Keeps the in-memory copy in step after a funnel step writes.
  void remember(Session session) => _cached = session;

  Future<void> _persist(Session session) async {
    final token = session.token;

    if (token == null) return;

    await _tokens.save(token, profile: session.profile.wire);
  }
}

/// What the server says after sending a code.
///
/// [sentTo] is masked by the server ("+234 80•• ••• 4567") — enough for
/// someone to recognise their own number, not enough for a shoulder-surfer.
class OtpChallenge {
  const OtpChallenge({
    required this.sentTo,
    required this.expiresAt,
    required this.resendIn,
  });

  final String sentTo;
  final DateTime expiresAt;

  /// How long before another code may be requested. Drives a visible
  /// countdown rather than a disabled button with no explanation.
  final Duration resendIn;

  factory OtpChallenge.fromJson(Map<String, dynamic> json) => OtpChallenge(
        sentTo: json['sent_to'] as String? ?? '',
        expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? '') ??
            DateTime.now().add(const Duration(minutes: 10)),
        resendIn: Duration(seconds: json['resend_in'] as int? ?? 60),
      );
}
