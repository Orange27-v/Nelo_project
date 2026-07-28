import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the session token lives.
///
/// The Keychain on iOS, the Keystore-backed EncryptedSharedPreferences on
/// Android. Not `shared_preferences`: this token can move money, and plaintext
/// preferences are readable on a rooted or jailbroken device.
///
/// The active profile is stored beside it because a token is minted for one
/// side of the marketplace — switching profiles issues a new token rather than
/// widening the one in hand — so the app needs to know which dashboard the
/// token it is holding belongs to before it can route anywhere.
class TokenStore {
  TokenStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              iOptions: IOSOptions(
                // Not synced to iCloud, and unreadable until the device has
                // been unlocked once after boot — a background task should not
                // be able to reach a money-moving token on a locked phone.
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
              mOptions: MacOsOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  final FlutterSecureStorage _storage;

  static const _tokenKey = 'nelo.session.token';
  static const _profileKey = 'nelo.session.profile';

  /// Cached after the first read. Secure storage is a platform channel call,
  /// and the token is read on essentially every request.
  String? _cachedToken;
  bool _loaded = false;

  Future<String?> read() async {
    if (_loaded) return _cachedToken;

    _cachedToken = await _storage.read(key: _tokenKey);
    _loaded = true;

    return _cachedToken;
  }

  Future<void> save(String token, {required String profile}) async {
    _cachedToken = token;
    _loaded = true;

    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _profileKey, value: profile);
  }

  Future<String?> profile() => _storage.read(key: _profileKey);

  /// Wipe it. Called on sign-out and on any 401 — a token the server has
  /// rejected is worth nothing and should not survive to be sent again.
  Future<void> clear() async {
    _cachedToken = null;
    _loaded = true;

    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _profileKey);
  }

  /// Whether there is a token to try. Not whether it is still valid — only the
  /// server can say that, and it says it by answering 401.
  Future<bool> hasToken() async => (await read()) != null;
}
