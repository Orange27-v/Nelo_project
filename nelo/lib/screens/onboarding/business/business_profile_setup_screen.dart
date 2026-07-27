import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_state.dart';
import 'package:nelo/screens/auth/shared/funnel_scaffold.dart';
import 'package:nelo/screens/headers/headers.dart';

/// BUSINESS step 3 — the organisation.
///
/// Comes straight after OTP, before location, because everything downstream
/// (trading area, target audience, pricing) is a property of the business.
/// The customer funnel has no equivalent to this screen.
class BusinessProfileSetupScreen extends StatefulWidget {
  const BusinessProfileSetupScreen({super.key});

  @override
  State<BusinessProfileSetupScreen> createState() =>
      _BusinessProfileSetupScreenState();
}

class _BusinessProfileSetupScreenState
    extends State<BusinessProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _description = TextEditingController();
  String? _category;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_category == null) {
      CustomSnackBar.show(
        context,
        message: 'Pick the category your business trades in.',
        contentType: ContentType.warning,
      );
      return;
    }

    context.read<BusinessAuthBloc>().add(BusinessProfileSubmitted(
          businessName: _name.text.trim(),
          businessEmail: _email.text.trim(),
          category: _category!,
          description: _description.text.trim(),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return FunnelScaffold(
      step: 3,
      totalSteps: BusinessAuthState.totalRegistrationSteps,
      onBack: () =>
          context.read<BusinessAuthBloc>().add(const BusinessOtpDismissed()),
      footer: CustomButton(
        text: 'Continue',
        color: kBusinessAccent,
        textColor: kWhiteColor,
        onPressed: _submit,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text(
              'About your business',
              style:
                  textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'This is what customers see on your business card before they '
              'decide to sync.',
              style: textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 28),
            CustomTextField(
              controller: _name,
              labelText: 'Business Name',
              hintText: 'e.g. Emeka Fashions',
              prefixIcon: Icons.storefront_outlined,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Please enter your business name'
                  : null,
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: _email,
              labelText: 'Business Email',
              hintText: 'hello@yourbusiness.com',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a business email';
                }
                if (!value.contains('@') || !value.contains('.')) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            Text('Category', style: textTheme.bodyLarge),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              hint: const Text('What do you sell?'),
              decoration: InputDecoration(
                filled: true,
                fillColor: theme.colorScheme.surface,
                prefixIcon:
                    const Icon(Icons.category_outlined, color: kBusinessAccent),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                  borderSide:
                      BorderSide(color: theme.colorScheme.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                  borderSide:
                      BorderSide(color: theme.colorScheme.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                  borderSide:
                      const BorderSide(color: kBusinessAccent, width: 2),
                ),
              ),
              items: interests
                  .map((i) => DropdownMenuItem(
                        value: i.name,
                        child: Text(i.name, overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _category = value),
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: _description,
              labelText: 'Short description',
              hintText: 'One line customers will see',
              maxLines: 3,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
