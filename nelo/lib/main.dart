import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:nelo/app.dart';
import 'package:nelo/firebase_options.dart';

/// Handles a push that arrives while the app is terminated or backgrounded.
///
/// Runs in its own isolate, so it can touch nothing from the app. It exists
/// only because Firebase requires a registered handler for background messages
/// to be delivered at all — the OS draws the notification itself, and the same
/// content is already waiting in the inbox.
@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Push is optional. A missing or misconfigured Firebase project must not
  // stop the app starting — the inbox works without it, and on iOS there is
  // no APNs key on the project yet, which is an ordinary state rather than a
  // failure.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);
  } on Exception catch (error) {
    debugPrint('Firebase unavailable, continuing without push: $error');
  }

  runApp(const NeloApp());
}
