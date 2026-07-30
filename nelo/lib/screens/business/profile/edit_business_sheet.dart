import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/screens/headers/headers.dart';

/// Edit the merchant's own details.
///
/// There is deliberately no verification control. Verification raises a
/// business's visibility in Discover, so the server only accepts it from an
/// administrator — a field here would be a merchant buying prominence by
/// asking for it, and the API would drop it silently anyway.
///
/// The category is not editable here either: it is what customers matched on
/// when they chose their interests, so changing it silently moves who this
/// business can reach. That belongs on the audience screen, where the
/// consequence is stated.
class EditBusinessSheet extends StatefulWidget {
  const EditBusinessSheet({super.key});

  static void show(BuildContext context) {
    AppBottomSheet.show(context: context, child: const EditBusinessSheet());
  }

  @override
  State<EditBusinessSheet> createState() => _EditBusinessSheetState();
}

class _EditBusinessSheetState extends State<EditBusinessSheet> {
  late final TextEditingController _name;
  late final TextEditingController _tagline;
  late final TextEditingController _address;

  @override
  void initState() {
    super.initState();

    final business = context.read<BusinessBloc>().state.business;

    _name = TextEditingController(text: business?.name ?? '');
    _tagline = TextEditingController(text: business?.tagline ?? '');
    _address = TextEditingController();
  }

  @override
  void dispose() {
    _name.dispose();
    _tagline.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<BusinessBloc, BusinessState>(
      listenWhen: (previous, current) =>
          previous.isSubmitting && !current.isSubmitting,
      listener: (context, state) {
        if (state.message == null) Navigator.of(context).pop();
      },
      builder: (context, state) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Business details',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: _field(theme, 'Business name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _tagline,
                maxLines: 2,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: _field(theme, 'What you do'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _address,
                textCapitalization: TextCapitalization.words,
                decoration: _field(theme, 'Address (optional)'),
              ),
              const SizedBox(height: 16),
              Text(
                'Your category and who you reach are set on the audience '
                'screen, because changing them changes which customers can '
                'find you.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
              const SizedBox(height: 20),
              CustomButton.primary(
                text: state.isSubmitting ? 'Saving…' : 'Save',
                onPressed: state.isSubmitting || _name.text.trim().isEmpty
                    ? null
                    : () => context.read<BusinessBloc>().add(
                          BusinessProfileSubmitted(
                            name: _name.text.trim(),
                            tagline: _tagline.text.trim(),
                            address: _address.text.trim(),
                          ),
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _field(ThemeData theme, String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: theme.colorScheme.surface,
        counterText: '',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(kDefaultBorderRadius),
        ),
      );
}
