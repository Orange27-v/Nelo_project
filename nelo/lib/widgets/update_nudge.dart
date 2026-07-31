import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app_update/app_update_bloc.dart';
import 'package:nelo/screens/headers/headers.dart';

/// The optional-update card, wired to the bloc.
///
/// Both dashboards show the same thing — it is one binary, so a merchant and a
/// customer on the same phone are equally out of date — and both need it to
/// disappear entirely when there is nothing to say, taking its own spacing
/// with it.
class UpdateNudge extends StatelessWidget {
  const UpdateNudge({super.key, this.padding = const EdgeInsets.only(bottom: 10)});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final showsNudge =
        context.select<AppUpdateBloc, bool>((bloc) => bloc.state.showsNudge);

    if (!showsNudge) return const SizedBox.shrink();

    return Padding(
      padding: padding,
      child: UpdateAvailableCard(
        update: context.read<AppUpdateBloc>().state.update,
        onDismiss: () =>
            context.read<AppUpdateBloc>().add(const UpdateNudgeDismissed()),
      ),
    );
  }
}
