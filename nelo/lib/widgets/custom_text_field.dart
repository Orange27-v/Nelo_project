import 'package:nelo/screens/headers/headers.dart';
import 'package:intl_phone_field/intl_phone_field.dart';

class CustomTextField extends StatelessWidget {
  const CustomTextField({
    super.key,
    this.controller,
    this.labelText,
    this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.maxLines = 1,
    this.borderColor,
    this.borderWidth = 1.0,
    this.isPhone = false,
    this.validator,
  });

  const CustomTextField.search({
    super.key,
    this.controller,
    this.hintText = 'Search...',
    this.prefixIcon = Icons.search,
    this.onChanged,
  })  : labelText = null,
        suffixIcon = null,
        obscureText = false,
        keyboardType = TextInputType.text,
        readOnly = false,
        onTap = null,
        maxLines = 1,
        borderColor = null,
        borderWidth = 1.0,
        isPhone = false,
        validator = null;

  const CustomTextField.phone({
    super.key,
    this.controller,
    this.labelText = 'Phone Number',
    this.hintText = 'Enter phone number',
    this.prefixIcon = Icons.phone_outlined,
    this.onChanged,
  })  : suffixIcon = null,
        obscureText = false,
        keyboardType = TextInputType.phone,
        readOnly = false,
        onTap = null,
        maxLines = 1,
        borderColor = null,
        borderWidth = 1.0,
        isPhone = true,
        validator = null;

  final TextEditingController? controller;
  final String? labelText;
  final String? hintText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final int? maxLines;
  final Color? borderColor;
  final double borderWidth;
  final bool isPhone;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (labelText != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: Text(
              labelText!,
              style: textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
          ),
        isPhone
            ? IntlPhoneField(
                controller: controller,
                initialCountryCode: 'NG',
                onChanged: (phone) {
                  if (onChanged != null) {
                    onChanged!(phone.completeNumber);
                  }
                },
                validator: validator != null
                    ? (phone) => validator!(phone?.completeNumber)
                    : null,
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
                  filled: true,
                  fillColor: colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                    borderSide: BorderSide(
                      color: borderColor ?? colorScheme.outlineVariant,
                      width: borderWidth,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                    borderSide: BorderSide(
                      color: borderColor ?? colorScheme.outlineVariant,
                      width: borderWidth,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                    borderSide: BorderSide(
                      color: borderColor ?? colorScheme.primary,
                      width: borderWidth,
                    ),
                  ),
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                ),
              )
            : TextFormField(
                controller: controller,
                obscureText: obscureText,
                keyboardType: keyboardType,
                readOnly: readOnly,
                onTap: onTap,
                onChanged: onChanged,
                maxLines: maxLines,
                validator: validator,
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
                  prefixIcon: prefixIcon != null
                      ? Icon(
                          prefixIcon,
                          color: colorScheme.onSurface.withValues(alpha: 0.4),
                        )
                      : null,
                  suffixIcon: suffixIcon,
                  filled: true,
                  fillColor: colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                    borderSide: BorderSide(
                      color: borderColor ?? colorScheme.outlineVariant,
                      width: borderWidth,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                    borderSide: BorderSide(
                      color: borderColor ?? colorScheme.outlineVariant,
                      width: borderWidth,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                    borderSide: BorderSide(
                      color: borderColor ?? colorScheme.primary,
                      width: borderWidth,
                    ),
                  ),
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                ),
              ),
      ],
    );
  }
}

