import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

// ── Color palette (no red) ────────────────────────────────────
const _kIndigo = Color(0xFF1A237E);
const _kIndigoDark = Color(0xFF0D1557);
const _kGold = Color(0xFFFBC02D);
const _kTeal = Color(0xFF00897B);
const _kTealLight = Color(0xFF4DB6AC);
const _kGreen = Color(0xFF388E3C);
const _kNavy = Color(0xFF1565C0);

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});
  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  late AnimationController _floatCtrl;
  late AnimationController _rotateCtrl;
  int _currentPage = 0;

  final List<_OnboardPage> _pages = const [
    _OnboardPage(
      title: 'Your Campus\nMarketplace',
      subtitle: 'Buy, sell & discover products from students and verified merchants on your campus.',
      icon: Icons.storefront_rounded,
      color: _kTeal,
      showHeroImage: true,
    ),
    _OnboardPage(
      title: 'Shop with\nConfidence',
      subtitle: 'Browse hundreds of products — from textbooks to electronics — all from trusted campus sellers.',
      icon: Icons.verified_rounded,
      color: _kNavy,
      showHeroImage: false,
    ),
    _OnboardPage(
      title: 'Fast Campus\nDelivery',
      subtitle: 'Order and receive your items without leaving campus. Quick, easy, and convenient.',
      icon: Icons.local_shipping_rounded,
      color: _kGreen,
      showHeroImage: false,
    ),
    _OnboardPage(
      title: 'Join Thousands\nof Students',
      subtitle: 'Over 1,000 students already buying and selling. Be part of the campus community.',
      icon: Icons.people_rounded,
      color: _kIndigo,
      showHeroImage: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _rotateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _floatCtrl.dispose();
    _rotateCtrl.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    } else {
      context.go('/register');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Gradient background
          _AnimatedBackground(page: _currentPage, pages: _pages),

          // Rotating decorative ring
          _RotatingRing(controller: _rotateCtrl),

          // Page content
          PageView.builder(
            controller: _pageController,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (context, i) => _PageContent(
              page: _pages[i],
              floatCtrl: _floatCtrl,
              isActive: _currentPage == i,
            ),
          ),

          // Top bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _LogoPill(),
                  TextButton(
                    onPressed: () => context.go('/login'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
                      ),
                    ),
                    child: Text('Login',
                        style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),

          // Bottom controls
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Dot indicators
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_pages.length, (i) {
                        final active = i == _currentPage;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOut,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: active ? 28 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: active ? _kGold : Colors.white.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 24),

                    // Next / Get Started button
                    _PrimaryButton(
                      label: _currentPage == _pages.length - 1 ? 'Get Started 🎓' : 'Continue',
                      onTap: _nextPage,
                      color: _pages[_currentPage].color,
                    ),
                    const SizedBox(height: 14),

                    // Login shortcut
                    if (_currentPage == _pages.length - 1)
                      GestureDetector(
                        onTap: () => context.go('/login'),
                        child: Text(
                          'Already have an account? Sign in',
                          style: GoogleFonts.inter(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 13,
                            decoration: TextDecoration.underline,
                            decorationColor: Colors.white54,
                          ),
                        ),
                      )
                          .animate()
                          .fadeIn(duration: 400.ms),
                    if (_currentPage < _pages.length - 1)
                      TextButton(
                        onPressed: () => context.go('/register'),
                        child: Text(
                          'Skip',
                          style: GoogleFonts.inter(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 13,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Animated Gradient Background ─────────────────────────────
class _AnimatedBackground extends StatelessWidget {
  final int page;
  final List<_OnboardPage> pages;
  const _AnimatedBackground({required this.page, required this.pages});

  @override
  Widget build(BuildContext context) {
    final color = pages[page].color;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _kIndigoDark,
            _kIndigo,
            color.withValues(alpha: 0.85),
            Color.lerp(color, Colors.black, 0.5)!,
          ],
          stops: const [0.0, 0.3, 0.7, 1.0],
        ),
      ),
    );
  }
}

// ── Rotating decorative ring ──────────────────────────────────
class _RotatingRing extends StatelessWidget {
  final AnimationController controller;
  const _RotatingRing({required this.controller});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) => Stack(children: [
        Positioned(
          top: -size.width * 0.3,
          right: -size.width * 0.3,
          child: Transform.rotate(
            angle: controller.value * 2 * math.pi,
            child: Container(
              width: size.width * 0.8,
              height: size.width * 0.8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _kGold.withValues(alpha: 0.12),
                  width: 2,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -size.width * 0.25,
          left: -size.width * 0.25,
          child: Transform.rotate(
            angle: -controller.value * 2 * math.pi,
            child: Container(
              width: size.width * 0.6,
              height: size.width * 0.6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _kTealLight.withValues(alpha: 0.15),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
        // Sparkle dots
        Positioned(
          top: size.height * 0.15,
          left: size.width * 0.07,
          child: _SparkDot(size: 6, color: _kGold, phase: controller.value),
        ),
        Positioned(
          top: size.height * 0.25,
          right: size.width * 0.1,
          child: _SparkDot(size: 4, color: Colors.white, phase: controller.value + 0.5),
        ),
        Positioned(
          top: size.height * 0.55,
          left: size.width * 0.05,
          child: _SparkDot(size: 5, color: _kTealLight, phase: controller.value + 0.3),
        ),
      ]),
    );
  }
}

class _SparkDot extends StatelessWidget {
  final double size;
  final Color color;
  final double phase;
  const _SparkDot({required this.size, required this.color, required this.phase});

  @override
  Widget build(BuildContext context) {
    final opacity = (math.sin(phase * 2 * math.pi) * 0.4 + 0.6).clamp(0.2, 1.0);
    return Opacity(
      opacity: opacity,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }
}

// ── Page Content ──────────────────────────────────────────────
class _PageContent extends StatelessWidget {
  final _OnboardPage page;
  final AnimationController floatCtrl;
  final bool isActive;
  const _PageContent({
    required this.page,
    required this.floatCtrl,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 80, 28, 160),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero image on first page, icon card on others
            if (page.showHeroImage)
              _HeroImageCard(floatCtrl: floatCtrl)
            else
              _IconCard(icon: page.icon, color: page.color, floatCtrl: floatCtrl),

            const Spacer(),

            // Title
            Text(
              page.title,
              style: GoogleFonts.poppins(
                fontSize: 38,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                height: 1.15,
                letterSpacing: -0.5,
              ),
            )
                .animate(target: isActive ? 1 : 0)
                .fadeIn(duration: 500.ms, delay: 100.ms)
                .slideX(begin: 0.15, curve: Curves.easeOut),

            const SizedBox(height: 16),

            // Subtitle
            Text(
              page.subtitle,
              style: GoogleFonts.inter(
                fontSize: 16,
                color: Colors.white.withValues(alpha: 0.72),
                height: 1.65,
              ),
            )
                .animate(target: isActive ? 1 : 0)
                .fadeIn(duration: 500.ms, delay: 200.ms)
                .slideX(begin: 0.15, curve: Curves.easeOut),

            const SizedBox(height: 28),

            // Stats chips on first page
            if (page.showHeroImage)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: const [
                  _StatChip(label: '500+ Products', icon: Icons.inventory_2_outlined),
                  _StatChip(label: '50+ Merchants', icon: Icons.store_outlined),
                  _StatChip(label: '1K+ Students', icon: Icons.school_outlined),
                ],
              )
                  .animate(target: isActive ? 1 : 0)
                  .fadeIn(duration: 500.ms, delay: 350.ms)
                  .slideY(begin: 0.2),
          ],
        ),
      ),
    );
  }
}

// ── Hero Image Card ───────────────────────────────────────────
class _HeroImageCard extends StatelessWidget {
  final AnimationController floatCtrl;
  const _HeroImageCard({required this.floatCtrl});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: floatCtrl,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, floatCtrl.value * -14),
        child: child,
      ),
      child: Container(
        height: 230,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: _kTeal.withValues(alpha: 0.4),
              blurRadius: 40,
              spreadRadius: 5,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/campus_hero.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: _kTeal.withValues(alpha: 0.3),
                  child: const Icon(Icons.storefront_rounded,
                      size: 80, color: Colors.white54),
                ),
              ),
              // Subtle overlay for readability
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.25),
                    ],
                  ),
                ),
              ),
              // Badge overlay
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _kGold,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '🎓 Campus Market',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .scale(duration: 700.ms, curve: Curves.easeOutBack, begin: const Offset(0.85, 0.85))
        .fadeIn();
  }
}

// ── Icon Card ─────────────────────────────────────────────────
class _IconCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final AnimationController floatCtrl;
  const _IconCard({required this.icon, required this.color, required this.floatCtrl});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: floatCtrl,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, floatCtrl.value * -12),
        child: child,
      ),
      child: Center(
        child: Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: 0.4),
                color.withValues(alpha: 0.1),
              ],
            ),
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.5), width: 2),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.5),
                blurRadius: 40,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Icon(icon, size: 64, color: Colors.white),
        ),
      ),
    )
        .animate()
        .scale(duration: 700.ms, curve: Curves.easeOutBack, begin: const Offset(0.5, 0.5))
        .fadeIn();
  }
}

// ── Stat Chip ─────────────────────────────────────────────────
class _StatChip extends StatelessWidget {
  final String label;
  final IconData icon;
  const _StatChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: _kGold),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Primary CTA Button ────────────────────────────────────────
class _PrimaryButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final Color color;
  const _PrimaryButton({
    required this.label,
    required this.onTap,
    required this.color,
  });

  @override
  State<_PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<_PrimaryButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressCtrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnim,
      builder: (_, child) => Transform.scale(scale: _scaleAnim.value, child: child),
      child: GestureDetector(
        onTapDown: (_) => _pressCtrl.forward(),
        onTapUp: (_) {
          _pressCtrl.reverse();
          widget.onTap();
        },
        onTapCancel: () => _pressCtrl.reverse(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          width: double.infinity,
          height: 60,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [widget.color, Color.lerp(widget.color, _kGold, 0.3)!],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.55),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: Text(
              widget.label,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Logo Pill ─────────────────────────────────────────────────
class _LogoPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.shopping_bag_rounded, color: _kGold, size: 18),
          const SizedBox(width: 6),
          Text(
            'CampusMarket',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 600.ms)
        .slideX(begin: -0.3, curve: Curves.easeOut);
  }
}

// ── Data model ────────────────────────────────────────────────
class _OnboardPage {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool showHeroImage;
  const _OnboardPage({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.showHeroImage,
  });
}
