import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/models/onboarding_content.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late PageController _pageController;
  int _pageIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _navigateToAuthScreen() {
    context.read<AppBloc>().add(const OnboardingFinished());
  }

  void _onContinuePressed() {
    if (_pageIndex == onboardingContents.length - 1) {
      _navigateToAuthScreen();
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.ease,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ✅ Background color is applied here, behind all content
      backgroundColor: kWhiteColor,
      body: Column(
        children: [
          _buildPageView(),
          _buildControlRow(),
        ],
      ),
    );
  }

  Widget _buildPageView() {
    return Expanded(
      child: PageView.builder(
        itemCount: onboardingContents.length,
        controller: _pageController,
        onPageChanged: (index) {
          setState(() {
            _pageIndex = index;
          });
        },
        itemBuilder: (context, index) => OnboardingContentWidget(
          content: onboardingContents[index],
          pageIndex: index,
        ),
      ),
    );
  }

  Widget _buildControlRow() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: const BoxDecoration(
          color: kWhiteColor,
        ),
        child: Column(
          children: [
            _buildDotIndicatorRow(),
            const SizedBox(height: 16),
            _buildButtonRow(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDotIndicatorRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        onboardingContents.length,
        (index) => Padding(
          padding: const EdgeInsets.only(right: 4.0),
          child: DotIndicator(isActive: index == _pageIndex),
        ),
      ),
    );
  }

  Widget _buildButtonRow() {
    final isLastPage = _pageIndex == onboardingContents.length - 1;

    return Row(
      children: [
        if (!isLastPage)
          Expanded(
            child: _buildSkipButton(),
          ),
        if (!isLastPage) const SizedBox(width: 16),
        Expanded(
          child: _buildContinueButton(isLastPage),
        ),
      ],
    );
  }

  Widget _buildSkipButton() {
    return CustomButton.faded(
      text: 'Skip',
      onPressed: _navigateToAuthScreen,
    );
  }

  Widget _buildContinueButton(bool isLastPage) {
    return CustomButton.primary(
      text: isLastPage ? 'Let\'s Get Started' : 'Continue',
      onPressed: _onContinuePressed,
    );
  }
}
