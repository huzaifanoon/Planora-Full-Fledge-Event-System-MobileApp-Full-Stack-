import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/app_colors.dart';
import '../../config/app_routes.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/teal_button.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _pageIndex = 0;

  static const List<_OnboardingPage> _pages = [
    _OnboardingPage(
      icon: Icons.explore_rounded,
      title: 'Discover Events Near You',
      subtitle: 'Find weddings, concerts, and corporate events in your city',
    ),
    _OnboardingPage(
      icon: Icons.handshake_rounded,
      title: 'Connect with Top Vendors',
      subtitle: 'Hire the best caterers, decorators, photographers and more',
    ),
    _OnboardingPage(
      icon: Icons.memory_rounded,
      title: 'AI-Powered Planning',
      subtitle:
          'Get smart recommendations from EventGPT, your personal event assistant',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('onboarding_complete', true);
    AppRoutes.isOnboardingComplete = true;
    if (!mounted) return;
    context.go('/login');
  }

  void _nextPage() {
    if (_pageIndex == _pages.length - 1) {
      _completeOnboarding();
      return;
    }

    _controller.nextPage(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _pageIndex == _pages.length - 1;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.backgroundDark, AppColors.backgroundCard],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _completeOnboarding,
                    child: const Text('Skip'),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _pages.length,
                    onPageChanged: (index) {
                      setState(() => _pageIndex = index);
                    },
                    itemBuilder: (context, index) {
                      final page = _pages[index];
                      return Center(
                        child:
                            GlassCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 34,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 112,
                                        height: 112,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.primaryTeal
                                              .withValues(alpha: 0.16),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.primaryTealLight
                                                  .withValues(alpha: 0.34),
                                              blurRadius: 34,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          page.icon,
                                          color: AppColors.primaryTealLight,
                                          size: 54,
                                        ),
                                      ),
                                      const SizedBox(height: 32),
                                      Text(
                                        page.title,
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w900,
                                            ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        page.subtitle,
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(
                                              color: AppColors.textSecondary,
                                              height: 1.45,
                                            ),
                                      ),
                                    ],
                                  ),
                                )
                                .animate(key: ValueKey(index))
                                .fadeIn(duration: 420.ms)
                                .slideY(begin: 0.08),
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_pages.length, (index) {
                    final isActive = index == _pageIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: isActive ? 28 : 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.primaryTealLight
                            : AppColors.glassWhite,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 24),
                TealButton(
                  text: isLastPage ? 'Get Started' : 'Next',
                  onPressed: _nextPage,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage {
  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;
}
