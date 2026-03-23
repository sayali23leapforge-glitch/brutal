import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class LandingScreen extends StatelessWidget {
  final VoidCallback onCreateProfile;
  final VoidCallback onLogin;

  const LandingScreen({
    super.key,
    required this.onCreateProfile,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final titleSize = screenWidth >= 390 ? 96.0 : 88.0;

    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          // Base background
          const Positioned.fill(child: ColoredBox(color: AppColors.black)),

          // bg-noise
          Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _NoisePainter())),
          ),

          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF0A0B1A),
                    AppColors.black,
                    Color(0xFF02020E),
                  ],
                  stops: [0, 0.45, 1],
                ),
              ),
            ),
          ),

          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0x00000000),
                    Color(0x33171A3F),
                    Color(0x00000000),
                  ],
                  stops: [0, 0.5, 1],
                ),
              ),
            ),
          ),

          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -1),
                  radius: 1.35,
                  colors: [
                    AppColors.white.withValues(alpha: 0.11),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.08,
                  colors: [
                    AppColors.white.withValues(alpha: 0.03),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Edge vignette
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xAA000000),
                    Colors.transparent,
                    Color(0xAA000000),
                  ],
                  stops: [0, 0.5, 1],
                ),
              ),
            ),
          ),

          // Decorative abstract shapes
          Positioned(
            top: 160,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 560,
                height: 560,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.gray200.withValues(alpha: 0.14),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 198,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 420,
                height: 420,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.gray200.withValues(alpha: 0.09),
                  ),
                ),
              ),
            ),
          ),

          // Content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 56),

                    // Top orb
                    Container(
                      margin: const EdgeInsets.only(bottom: 36),
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(
                          colors: [Color(0xFF121524), Color(0xFF070811)],
                          stops: [0.2, 1],
                        ),
                        border: Border.all(
                          color: AppColors.white.withValues(alpha: 0.03),
                        ),
                        boxShadow: [
                          const BoxShadow(
                            color: Color(0x55212759),
                            blurRadius: 42,
                            spreadRadius: 8,
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.62),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                    ),

                    // App name with text-gradient
                    SizedBox(
                      height: titleSize * 1.26,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Text(
                            'Brutal',
                            style: Theme.of(context).textTheme.displayLarge
                                ?.copyWith(
                                  color: Colors.black.withValues(alpha: 0.92),
                                  fontSize: titleSize,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -1.4,
                                  height: 0.95,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.9,
                                      ),
                                      blurRadius: 24,
                                      offset: const Offset(0, 12),
                                    ),
                                    Shadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.48,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                          ),
                          ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: (bounds) {
                              return const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFFFFFFFF),
                                  Color(0xFFF3F4F8),
                                  Color(0xFFD8D9E2),
                                  Color(0xFFC0C2CD),
                                ],
                                stops: [0.0, 0.28, 0.62, 1.0],
                              ).createShader(bounds);
                            },
                            child: Text(
                              'Brutal',
                              style: Theme.of(context).textTheme.displayLarge
                                  ?.copyWith(
                                    color: AppColors.white,
                                    fontSize: titleSize,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -1.4,
                                    height: 0.95,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Divider glow-line
                    Container(
                      width: 92,
                      height: 1,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            AppColors.white.withValues(alpha: 0.20),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 46),

                    // Tagline
                    Text(
                      'Honest ratings.',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.white.withValues(alpha: 0.95),
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Real exposure.',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.white.withValues(alpha: 0.95),
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 44),

                    // Description
                    Text(
                      'Create your profile.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.gray300.withValues(alpha: 0.86),
                        fontSize: 14,
                        height: 1.15,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Rate others.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.gray300.withValues(alpha: 0.86),
                        fontSize: 14,
                        height: 1.15,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 62),

                    // CTA buttons
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ElevatedButton(
                            onPressed: onCreateProfile,
                            style: ElevatedButton.styleFrom(
                              elevation: 0,
                              shadowColor: Colors.transparent,
                              backgroundColor: AppColors.white,
                              foregroundColor: AppColors.black,
                              minimumSize: const Size.fromHeight(64),
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 32,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text(
                              'Create Profile',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: onLogin,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: const Color(0xFF1A1A22),
                              foregroundColor: AppColors.white,
                              minimumSize: const Size.fromHeight(64),
                              side: BorderSide(
                                color: AppColors.gray200.withValues(
                                  alpha: 0.17,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 32,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text(
                              'Login',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 72),

                    // Bottom subtle line
                    Container(
                      width: 64,
                      height: 1,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            AppColors.white.withValues(alpha: 0.32),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),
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

class _NoisePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.white.withValues(alpha: 0.018);

    // Deterministic tiny speckles to mimic a subtle noise texture.
    for (int i = 0; i < 1100; i++) {
      final dx = ((i * 73) % 997) / 997 * size.width;
      final dy = ((i * 151) % 991) / 991 * size.height;
      canvas.drawRect(Rect.fromLTWH(dx, dy, 1, 1), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
