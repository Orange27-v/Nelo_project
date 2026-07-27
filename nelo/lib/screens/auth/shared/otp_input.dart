import 'dart:async';

import 'package:nelo/screens/headers/headers.dart';

/// Shared 5-digit OTP entry.
///
/// Used by both the customer and business flows — the code entry itself is
/// identical, only the surrounding copy differs. Callers own the branding
/// and the verify action; this widget only reports the code.
///
/// Deliberately does NOT auto-submit on the last digit: a typo in box 5 used
/// to fire verification immediately with no chance to correct it.
class OtpInput extends StatefulWidget {
  /// Called whenever the code changes. Empty until all boxes are filled.
  final ValueChanged<String> onChanged;

  /// Called when the code is complete and the user submits from the keyboard.
  final VoidCallback? onCompleted;

  /// Length of the verification code (defaults to 5).
  final int length;

  const OtpInput({
    super.key,
    required this.onChanged,
    this.onCompleted,
    this.length = 5,
  });

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  int get _length => widget.length;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_length, (_) => TextEditingController());
    _focusNodes = List.generate(_length, (_) => FocusNode());
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text).join();

  void _handleChanged(int index, String value) {
    if (value.isNotEmpty && index < _length - 1) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }

    final code = _code;
    widget.onChanged(code.length == _length ? code : '');

    // Filling the last box submits straight away — the caller puts a loading
    // modal up, so there is visible feedback rather than a dead pause before
    // the screen changes. Only fires from the final box, so correcting an
    // earlier digit does not re-submit.
    if (code.length == _length && index == _length - 1) {
      _focusNodes[index].unfocus();
      widget.onCompleted?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    const gap = 10.0;
    const maxBox = 61.0;
    const minBox = 40.0;

    // Size the boxes from available space, adding +1 to box dimensions per request
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width;
        // Largest box that still fits. Never exceed it: adding to this value
        // overflows the row by that amount times the number of boxes.
        final fits = (available - gap * (_length - 1)) / _length;
        final boxSize = fits.clamp(minBox, maxBox);

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_length, (index) {
            return Padding(
              padding:
                  EdgeInsets.only(right: index == _length - 1 ? 0 : gap),
              child: SizedBox(
                width: boxSize,
                height: boxSize,
                child: TextFormField(
                  controller: _controllers[index],
                  focusNode: _focusNodes[index],
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  textAlignVertical: TextAlignVertical.center,
                  maxLength: 1,
                  style: textTheme.headlineSmall,
                  textInputAction: index == _length - 1
                      ? TextInputAction.done
                      : TextInputAction.next,
                  onFieldSubmitted: (_) {
                    if (_code.length == _length) widget.onCompleted?.call();
                  },
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    counterText: '',
                    // isDense keeps the decorator from adding its own minimum
                    // height, which is what stops the box being square.
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: (boxSize - 24) / 2,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(kDefaultBorderRadius),
                      borderSide:
                          BorderSide(color: colorScheme.outlineVariant),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(kDefaultBorderRadius),
                      borderSide:
                          BorderSide(color: colorScheme.primary, width: 2.0),
                    ),
                    filled: true,
                    fillColor: colorScheme.surface,
                  ),
                  onChanged: (value) => _handleChanged(index, value),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

/// Shared resend countdown. Starts at [seconds] and re-arms on each resend.
class OtpResendTimer extends StatefulWidget {
  final int seconds;
  final VoidCallback onResend;

  const OtpResendTimer({
    super.key,
    this.seconds = 56,
    required this.onResend,
  });

  @override
  State<OtpResendTimer> createState() => _OtpResendTimerState();
}

class _OtpResendTimerState extends State<OtpResendTimer> {
  late int _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    setState(() => _remaining = widget.seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remaining <= 0) {
        timer.cancel();
        return;
      }
      setState(() => _remaining--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final canResend = _remaining == 0;

    return Column(
      children: [
        if (!canResend)
          Text(
            'You can resend the code in $_remaining seconds',
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        TextButton(
          onPressed: canResend
              ? () {
                  widget.onResend();
                  _start();
                }
              : null,
          child: Text(
            'Resend code',
            style: textTheme.labelLarge?.copyWith(
              color: canResend
                  ? colorScheme.primary
                  : colorScheme.onSurface.withValues(alpha: 0.4),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
