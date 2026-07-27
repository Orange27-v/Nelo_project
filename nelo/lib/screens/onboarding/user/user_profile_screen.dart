import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_state.dart';
import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/screens/headers/headers.dart';

/// CUSTOMER step 5 — personal details.
///
/// This is the person a business sees on a customer card. The business
/// equivalent collects an organisation instead, in
/// onboarding/business/business_profile_setup_screen.dart.
class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _dob = TextEditingController();
  final _bio = TextEditingController();
  String? _gender;

  static const _genders = ['Male', 'Female', 'Other'];

  @override
  void dispose() {
    _fullName.dispose();
    _dob.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 20),
      firstDate: DateTime(now.year - 100),
      lastDate: DateTime(now.year - 13),
    );
    if (picked == null) return;
    _dob.text = DateFormat('dd/MM/yyyy').format(picked);
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<UserAuthBloc>().add(UserProfileSubmitted(
          fullName: _fullName.text.trim(),
          gender: _gender ?? '',
          dob: _dob.text.trim(),
          bio: _bio.text.trim(),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return FunnelScaffold(
      step: 6,
      totalSteps: UserAuthState.totalSignupSteps,
      onBack: () => context.read<UserAuthBloc>().add(const UserStepBack()),
      footer: CustomButton.primary(text: 'Continue', onPressed: _submit),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text(
              'Tell us about you',
              style:
                  textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Businesses see your name and city when you sync — nothing else '
              'until you approve.',
              style: textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 28),
            CustomTextField(
              controller: _fullName,
              labelText: 'Full Name',
              hintText: 'Enter your full name',
              prefixIcon: Icons.person_outline,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Please enter your name'
                  : null,
            ),
            const SizedBox(height: 20),
            Text('Gender', style: textTheme.bodyLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _genders.map((g) {
                final selected = _gender == g;
                return ChoiceChip(
                  label: Text(g),
                  selected: selected,
                  onSelected: (_) => setState(() => _gender = g),
                  selectedColor: kPrimaryColor.withValues(alpha: 0.15),
                  labelStyle: TextStyle(
                    color: selected ? kPrimaryColor : theme.colorScheme.onSurface,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: _dob,
              labelText: 'Date of Birth',
              hintText: 'DD/MM/YYYY',
              prefixIcon: Icons.calendar_today_outlined,
              readOnly: true,
              onTap: _pickDob,
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: _bio,
              labelText: 'Short bio (optional)',
              hintText: 'A line about you',
              maxLines: 3,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
