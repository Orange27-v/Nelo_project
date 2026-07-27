class OnboardingContent {
  final String image;
  final String title;
  final String description;

  OnboardingContent({
    required this.image,
    required this.title,
    required this.description,
  });
}

List<OnboardingContent> onboardingContents = [
  OnboardingContent(
    image: 'assets/images/onboarding/onboarding_1.png',
    title: 'Welcome to Nelo',
    description:
        'Discover a smarter way to connect. Nelo lets you earn real money every time you mutually sync contacts with trusted businesses and people you care about.',
  ),
  OnboardingContent(
    image: 'assets/images/onboarding/onboarding_2.png',
    title: 'How It Works',
    description:
        'You earn cash for every mutual sync — when both you and a business save each other’s contacts. Choose who to connect with, and Nelo confirms rewards instantly.',
  ),
  OnboardingContent(
    image: 'assets/images/onboarding/onboarding_3.png',
    title: 'Build Valuable Connections',
    description:
        'Every sync expands your network. Get discovered by verified businesses, stay updated on offers, and grow your influence while earning along the way.',
  ),
  OnboardingContent(
    image: 'assets/images/onboarding/onboarding_4.png',
    title: 'Get Started Today',
    description:
        'Create your profile, explore trusted brands near you, and start earning. Whether you’re a user or a business, Nelo makes every contact count.',
  ),
];
