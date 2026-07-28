import 'package:nelo/config/constants.dart';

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

/// The four slides shown before the customer/business split.
///
/// This copy runs *before* role selection, so it has to hold for whoever is
/// reading it — a merchant sees these screens too, and the merchant pays.
///
/// It also has to state the reward mechanic exactly as `relationship_rules.md`
/// defines it. The earlier version promised money "every time you sync" and
/// rewards confirmed "instantly", which the app contradicts on the first sync:
/// a confirmed sync credits nothing (R1), a reward is earned once per business
/// (R5), and the clearance window is a condition the connection has to
/// survive, not a delay before payment (R2).
List<OnboardingContent> onboardingContents = [
  OnboardingContent(
    image: 'assets/images/onboarding/onboarding_1.png',
    title: 'Welcome to Nelo',
    description:
        'Businesses want to reach people who actually want to hear from them. '
        'On Nelo you decide who that is — and you are rewarded for the '
        'connections you keep.',
  ),
  OnboardingContent(
    image: 'assets/images/onboarding/onboarding_2.png',
    title: 'How it works',
    description:
        'Choose a business and save each other\'s contact. ₦25 is set aside '
        'for you, and becomes yours after $kEarningsClearanceDays days if you '
        'keep the connection. Unsync before then and it goes back.',
  ),
  OnboardingContent(
    image: 'assets/images/onboarding/onboarding_3.png',
    title: 'You stay in control',
    description:
        'Only businesses in the categories you choose can ask to sync with '
        'you. Every request is yours to approve or ignore, and you can change '
        'your categories any time.',
  ),
  OnboardingContent(
    image: 'assets/images/onboarding/onboarding_4.png',
    title: 'Get started',
    description:
        'Customers earn by connecting with businesses they choose. Businesses '
        'pay only when a customer saves them back. Pick your side and set up '
        'your profile.',
  ),
];
