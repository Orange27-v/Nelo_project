import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/user/user_bloc.dart';
import 'package:nelo/screens/headers/headers.dart';

/// Edit the details a customer chose to give.
///
/// Name, gender, date of birth and a short bio — nothing here is required for
/// the product to work, which is why none of it is demanded at signup. A
/// business buys permission to reach somebody, not a dossier about them.
class EditProfileSheet extends StatefulWidget {
  const EditProfileSheet({super.key});

  static void show(BuildContext context) {
    AppBottomSheet.show(context: context, child: const EditProfileSheet());
  }

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  late final TextEditingController _name;
  late final TextEditingController _bio;

  String? _gender;
  DateTime? _dob;

  @override
  void initState() {
    super.initState();

    final user = context.read<UserBloc>().state.user;

    _name = TextEditingController(text: user?.name ?? '');
    _bio = TextEditingController(text: user?.bio ?? '');
    _gender = user?.gender;
    _dob = user?.dateOfBirth;
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 25),
      firstDate: DateTime(now.year - 100),
      // Eighteen is the floor: this is an account that earns money and
      // accepts terms, and neither is a thing to let a child do.
      lastDate: DateTime(now.year - 18, now.month, now.day),
    );

    if (picked != null && mounted) setState(() => _dob = picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<UserBloc, UserState>(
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
                'Your details',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: _field(theme, 'Full name'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _gender,
                isExpanded: true,
                decoration: _field(theme, 'Gender'),
                items: const [
                  DropdownMenuItem(value: 'female', child: Text('Female')),
                  DropdownMenuItem(value: 'male', child: Text('Male')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                  DropdownMenuItem(
                    value: 'prefer_not_to_say',
                    child: Text('Prefer not to say'),
                  ),
                ],
                onChanged: (value) => setState(() => _gender = value),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDob,
                child: InputDecorator(
                  decoration: _field(theme, 'Date of birth'),
                  child: Text(
                    _dob == null
                        ? 'Not set'
                        : DateFormat('d MMM yyyy').format(_dob!),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: _dob == null
                          ? theme.colorScheme.onSurface.withValues(alpha: 0.4)
                          : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _bio,
                maxLines: 3,
                maxLength: 160,
                decoration: _field(theme, 'About you'),
              ),
              const SizedBox(height: 12),
              CustomButton.primary(
                text: state.isSubmitting ? 'Saving…' : 'Save',
                onPressed: state.isSubmitting || _name.text.trim().isEmpty
                    ? null
                    : () => context.read<UserBloc>().add(
                          UserDetailsSubmitted(
                            name: _name.text.trim(),
                            gender: _gender,
                            dob: _dob,
                            bio: _bio.text.trim(),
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
