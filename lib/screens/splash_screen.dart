import 'dart:async';
import 'dart:math' as math;

import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/karobar_theme.dart';

/// Animated Lottie-powered splash screen using the Premium Dark (Violet & Gold) theme.
class KarobaarSplashScreen extends StatefulWidget {
  const KarobaarSplashScreen({
    super.key,
    required this.nextScreen,
    this.splashDuration = const Duration(milliseconds: 3200),
  });

  /// Destination screen displayed after the splash animation completes.
  final Widget nextScreen;

  /// Total duration before navigating to [nextScreen].
  final Duration splashDuration;

  @override
  State<KarobaarSplashScreen> createState() => _KarobaarSplashScreenState();
}

class _KarobaarSplashScreenState extends State<KarobaarSplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _ambientController;

  late final Animation<double> _patternFade;
  late final Animation<double> _emblemScale;
  late final Animation<double> _haloFade;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _dividerExpand;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _footerFade;

  Timer? _navigationTimer;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();

    _patternFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );

    _emblemScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.05, 0.55, curve: Curves.easeOutBack),
      ),
    );

    _haloFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.15, 0.60, curve: Curves.easeOut),
    );

    _titleFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.35, 0.70, curve: Curves.easeOut),
    );

    _titleSlide =
        Tween<Offset>(begin: const Offset(0, 0.30), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _introController,
            curve: const Interval(0.35, 0.72, curve: Curves.easeOutCubic),
          ),
        );

    _dividerExpand = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.50, 0.78, curve: Curves.easeOutCubic),
    );

    _taglineFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.60, 0.88, curve: Curves.easeOut),
    );

    _taglineSlide =
        Tween<Offset>(begin: const Offset(0, 0.26), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _introController,
            curve: const Interval(0.60, 0.90, curve: Curves.easeOutCubic),
          ),
        );

    _footerFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.74, 1.0, curve: Curves.easeOut),
    );

    _introController.forward();
    _navigationTimer = Timer(widget.splashDuration, _navigateToNext);
  }

  void _navigateToNext() {
    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 550),
        pageBuilder: (context, animation, secondaryAnimation) =>
            widget.nextScreen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final fade = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          final scale = Tween<double>(begin: 0.97, end: 1.0).animate(fade);
          return FadeTransition(
            opacity: fade,
            child: ScaleTransition(scale: scale, child: child),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _introController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KarobarColors.bgCanvas,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.14),
            radius: 1.15,
            colors: [
              KarobarColors.accentPrimary.withValues(alpha: 0.22),
              KarobarColors.bgSurface,
              KarobarColors.bgCanvas,
            ],
            stops: const [0.0, 0.48, 1.0],
          ),
        ),
        child: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _introController,
                    _ambientController,
                  ]),
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _GeometricBackdropPainter(
                        fade: _patternFade.value,
                        rotation: _ambientController.value * 2 * math.pi,
                      ),
                    );
                  },
                ),
              ),

              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildLottieEmblem(),
                      const SizedBox(height: 22),
                      _buildBrandTitle(),
                      const SizedBox(height: 14),
                      _buildOrnamentalDivider(),
                      const SizedBox(height: 14),
                      _buildTagline(),
                    ],
                  ),
                ),
              ),

              Positioned(
                left: 0,
                right: 0,
                bottom: 32,
                child: AnimatedBuilder(
                  animation: _footerFade,
                  builder: (context, _) {
                    final alpha = _footerFade.value;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Welcome',
                          style: TextStyle(
                            color: KarobarColors.accentSecondaryLight.withValues(
                              alpha: alpha,
                            ),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.8,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _AnimatedGoldDots(
                          controller: _ambientController,
                          opacity: alpha,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLottieEmblem() {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _introController,
        builder: (context, child) {
          final haloAlpha = (_haloFade.value * 0.34).clamp(0.0, 1.0);
          return Transform.scale(
            scale: _emblemScale.value,
            child: SizedBox(
              width: 196,
              height: 196,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 184,
                    height: 184,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          KarobarColors.accentPrimary.withValues(
                            alpha: haloAlpha,
                          ),
                          KarobarColors.accentSecondary.withValues(
                            alpha: haloAlpha * 0.35,
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0.25, 0.65, 1.0],
                      ),
                    ),
                  ),
                  child!,
                ],
              ),
            ),
          );
        },
        child: SizedBox(
          width: 196,
          height: 196,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Lottie.asset(
                'assets/animations/karobaar_splash.json',
                width: 196,
                height: 196,
                fit: BoxFit.contain,
                repeat: true,
                frameRate: FrameRate.max,
              ),
              Container(
                width: 108,
                height: 108,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: KarobarColors.accentSecondaryLight.withValues(
                      alpha: 0.75,
                    ),
                    width: 2,
                  ),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/karobar_logo.jpg',
                    width: 108,
                    height: 108,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrandTitle() {
    return AnimatedBuilder(
      animation: _introController,
      builder: (context, _) {
        final alpha = _titleFade.value;
        return SlideTransition(
          position: _titleSlide,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'KAROBAAR',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: KarobarColors.textPrimary.withValues(alpha: alpha),
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4.5,
                  height: 1.2,
                  shadows: [
                    Shadow(
                      color: KarobarColors.accentPrimary.withValues(
                        alpha: 0.55 * alpha,
                      ),
                      blurRadius: 24,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Text(
                  'کاروبار',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: KarobarColors.accentSecondaryLight.withValues(
                      alpha: alpha * 0.9,
                    ),
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOrnamentalDivider() {
    return AnimatedBuilder(
      animation: _dividerExpand,
      builder: (context, _) {
        final progress = _dividerExpand.value;
        return SizedBox(
          width: 190 * progress,
          height: 12,
          child: CustomPaint(
            painter: _OrnamentalDividerPainter(opacity: progress),
          ),
        );
      },
    );
  }

  Widget _buildTagline() {
    return AnimatedBuilder(
      animation: _introController,
      builder: (context, _) {
        return SlideTransition(
          position: _taglineSlide,
          child: Text(
            'Your Digital Business Companion',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: KarobarColors.textSecondary.withValues(
                alpha: _taglineFade.value,
              ),
              fontSize: 16,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
              height: 1.4,
            ),
          ),
        );
      },
    );
  }
}

class _AnimatedGoldDots extends StatelessWidget {
  const _AnimatedGoldDots({required this.controller, required this.opacity});

  final AnimationController controller;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final phase = (controller.value * 8 - index * 0.25) % 1.0;
            final wave = 0.45 + 0.55 * math.sin(phase * math.pi).clamp(0.0, 1.0);
            final dotColor = Color.lerp(
              KarobarColors.accentPrimary,
              KarobarColors.accentSecondaryLight,
              wave,
            )!;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 7 * (0.85 + 0.25 * wave),
              height: 7 * (0.85 + 0.25 * wave),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor.withValues(alpha: opacity),
              ),
            );
          }),
        );
      },
    );
  }
}

class _GeometricBackdropPainter extends CustomPainter {
  _GeometricBackdropPainter({required this.fade, required this.rotation});

  final double fade;
  final double rotation;

  @override
  void paint(Canvas canvas, Size size) {
    if (fade <= 0) return;

    final center = Offset(size.width / 2, size.height * 0.44);
    final baseRadius = math.min(size.width, size.height) * 0.42;

    final linePaint = Paint()
      ..color = KarobarColors.accentPrimary.withValues(alpha: 0.14 * fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation * 0.35);
    _drawRotatedSquare(canvas, baseRadius * 0.92, 0, linePaint);
    _drawRotatedSquare(canvas, baseRadius * 0.92, math.pi / 4, linePaint);
    canvas.restore();

    final innerPaint = Paint()
      ..color = KarobarColors.accentSecondary.withValues(alpha: 0.09 * fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-rotation * 0.5);
    _drawRotatedSquare(canvas, baseRadius * 1.24, 0, innerPaint);
    _drawRotatedSquare(canvas, baseRadius * 1.24, math.pi / 4, innerPaint);
    canvas.drawCircle(Offset.zero, baseRadius * 1.08, innerPaint);
    canvas.restore();

    final motePaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 12; i++) {
      final angle = (i / 12) * 2 * math.pi + rotation * 0.25;
      final radiusFactor = 0.65 + (i % 3) * 0.24;
      final pos =
          center +
          Offset(
            math.cos(angle) * baseRadius * radiusFactor,
            math.sin(angle) * baseRadius * radiusFactor,
          );
      final twinkle = 0.25 + 0.5 * (0.5 + 0.5 * math.sin(rotation * 3 + i));
      motePaint.color =
          (i.isEven
                  ? KarobarColors.accentSecondaryLight
                  : KarobarColors.accentPrimaryHover)
              .withValues(alpha: 0.26 * fade * twinkle);
      canvas.drawCircle(pos, 1.5 + (i % 2), motePaint);
    }
  }

  void _drawRotatedSquare(
    Canvas canvas,
    double halfDiagonal,
    double angle,
    Paint paint,
  ) {
    canvas.save();
    canvas.rotate(angle);
    final side = halfDiagonal * math.sqrt2;
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: side, height: side),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GeometricBackdropPainter oldDelegate) {
    return oldDelegate.fade != fade || oldDelegate.rotation != rotation;
  }
}

class _OrnamentalDividerPainter extends CustomPainter {
  _OrnamentalDividerPainter({required this.opacity});

  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || opacity <= 0) return;
    final midY = size.height / 2;
    final midX = size.width / 2;

    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          KarobarColors.accentPrimary.withValues(alpha: 0.0),
          KarobarColors.accentSecondaryLight.withValues(alpha: opacity),
          KarobarColors.accentPrimary.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size)
      ..strokeWidth = 1.5;

    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), linePaint);

    const r = 4.2;
    final diamond = Path()
      ..moveTo(midX, midY - r)
      ..lineTo(midX + r, midY)
      ..lineTo(midX, midY + r)
      ..lineTo(midX - r, midY)
      ..close();
    canvas.drawPath(
      diamond,
      Paint()
        ..color = KarobarColors.accentSecondaryLight.withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(covariant _OrnamentalDividerPainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}
