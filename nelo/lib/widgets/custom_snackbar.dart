import 'package:nelo/screens/headers/headers.dart';

class CustomSnackBar {
  static void show(
    BuildContext context, {
    required String message,
    ContentType contentType =
        ContentType.success, // Changed from isError to contentType
    Duration duration = const Duration(seconds: 3),
    // SnackBarAction? action, // Removed as it's not directly compatible with AwesomeSnackbarContent
  }) {
    String title = 'Info';
    switch (contentType) {
      case ContentType.failure:
        title = 'Oh Snap!';
        break;
      case ContentType.success:
        title = 'Success!';
        break;
      case ContentType.warning:
        title = 'Warning!';
        break;
      case ContentType.help:
        title = 'Hey there!';
        break;
    }

    final snackBar = SnackBar(
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      content: AwesomeSnackbarContent(
        title: title,
        message: message,
        contentType: contentType,
      ),
      duration: duration,
      // shape: RoundedRectangleBorder( // Removed, AwesomeSnackbarContent handles its own shape
      //   borderRadius: BorderRadius.circular(8),
      // ),
      // margin: const EdgeInsets.all(16), // Removed, AwesomeSnackbarContent handles its own margin/padding
      // action: action, // Removed
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snackBar);
  }
}
