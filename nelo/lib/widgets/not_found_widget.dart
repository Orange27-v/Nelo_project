import 'package:nelo/screens/headers/headers.dart';

/// An empty list, drawn as an empty list.
///
/// Every place this appears — no syncs yet, no notifications yet, no search
/// results — is an ordinary early state rather than a wrong turn, so it shows
/// the empty-crate illustration and not the 404 one.
class NotFoundWidget extends StatelessWidget {
  final String title;
  final String message;

  const NotFoundWidget({
    super.key,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            'assets/images/auth/emptystate.svg',
            width: 150,
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
