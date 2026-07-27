import 'package:nelo/screens/headers/headers.dart';
import 'package:confetti/confetti.dart';

class ConfettiAnimation extends StatefulWidget {
  final Widget child;
  const ConfettiAnimation({super.key, required this.child});

  @override
  State<ConfettiAnimation> createState() => _ConfettiAnimationState();
}

class _ConfettiAnimationState extends State<ConfettiAnimation> {
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController =
        ConfettiController(duration: const Duration(seconds: 1));
    _confettiController.play();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            shouldLoop: false,
            colors: const [
              Colors.green,
              Colors.blue,
              Colors.pink,
              Colors.orange,
              Colors.purple
            ],
            particleDrag: 0.05,
            emissionFrequency: 0.02,
            numberOfParticles: 20,
            gravity: 0.1,
          ),
        ),
      ],
    );
  }
}
