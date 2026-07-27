import 'package:nelo/screens/headers/headers.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPrimaryColor, // Uses the primary color from theme.dart
      body: SafeArea(
        child: Center(
          child: Column(
            children: [
              const Spacer(flex: 3), // Flexible space at the top

              // Logo SVG
              SvgPicture.asset(
                'assets/images/app_logo.svg',
                width: 120,
                height: 120,
                colorFilter:
                    const ColorFilter.mode(Colors.white, BlendMode.srcIn),
              ),
              const SizedBox(height: 10),
              // App Name Text
              const Text(
                'Nelo',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 48,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),

              const Spacer(flex: 4), // Push the loading spinner towards the bottom

              // Lottie animation at the bottom
              Padding(
                padding: const EdgeInsets.only(bottom: 40.0),
                child: Lottie.asset(
                  'assets/animations/loading_animation.json',
                  width: 300,
                  height: 150,
                  repeat: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
