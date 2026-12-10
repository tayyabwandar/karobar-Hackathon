import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Animated Urdu splash screen for the Karobaar (کاروبار) application.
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
  late final Animation<double> _ringDraw;
  late final Animation<double> _emblemScale;
  late final Animation<double> _emblemFill;
  late final Animation<double> _shimmerProgress;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _dividerExpand;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _footerFade;

  Timer? _navigationTimer;
  bool _hasNavigated = false;

  static const _deepEmerald = Color(0xFF041E17);
  static const _emeraldMid = Color(0xFF0A3D2E);
  static const _emeraldBright = Color(0xFF105944);
  static const _goldLight = Color(0xFFF6DF96);
  static const _goldPrimary = Color(0xFFD4AF37);
  static const _goldDeep = Color(0xFF9F791C);
  static const _ivory = Color(0xFFFAF6EE);
  static const _mintIvory = Color(0xFFCDE5DC);

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();

    _patternFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );

    _ringDraw = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.05, 0.50, curve: Curves.easeInOutCubic),
    );

    _emblemScale = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.18, 0.58, curve: Curves.easeOutBack),
      ),
    );

    _emblemFill = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.28, 0.62, curve: Curves.easeOut),
    );

    _shimmerProgress = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.52, 0.90, curve: Curves.easeInOut),
    );

    _titleFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.42, 0.72, curve: Curves.easeOut),
    );

    _titleSlide =
        Tween<Offset>(begin: const Offset(0, 0.32), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _introController,
            curve: const Interval(0.42, 0.75, curve: Curves.easeOutCubic),
          ),
        );

    _dividerExpand = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.55, 0.80, curve: Curves.easeOutCubic),
    );

    _taglineFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.64, 0.88, curve: Curves.easeOut),
    );

    _taglineSlide =
        Tween<Offset>(begin: const Offset(0, 0.28), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _introController,
            curve: const Interval(0.64, 0.90, curve: Curves.easeOutCubic),
          ),
        );

    _footerFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.76, 1.0, curve: Curves.easeOut),
    );

    _introController.forward();
    _navigationTimer = Timer(widget.splashDuration, _navigateToNext);
  }

  void _navigateToNext() {
    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (context, animation, secondaryAnimation) =>
            widget.nextScreen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final fade = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          final scale = Tween<double>(begin: 0.96, end: 1.0).animate(fade);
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _deepEmerald,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.12),
              radius: 1.15,
              colors: [_emeraldBright, _emeraldMid, _deepEmerald],
              stops: [0.0, 0.52, 1.0],
            ),
          ),
          child: SafeArea(
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Subtle rotating geometric lattice & floating gold motes
                AnimatedBuilder(
                  animation: Listenable.merge([
                    _introController,
                    _ambientController,
                  ]),
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _GeometricBackdropPainter(
                        fade: _patternFade.value,
                        rotation: _ambientController.value * 2 * math.pi,
                        goldColor: _goldPrimary,
                      ),
                    );
                  },
                ),

                // Main centered brand composition
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildAnimatedEmblem(),
                        const SizedBox(height: 28),
                        _buildUrduBrandTitle(),
                        const SizedBox(height: 14),
                        _buildOrnamentalDivider(),
                        const SizedBox(height: 14),
                        _buildUrduTagline(),
                      ],
                    ),
                  ),
                ),

                // Bottom Urdu welcome & animated loading dots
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
                            'خوش آمدید',
                            style: TextStyle(
                              color: _goldLight.withValues(alpha: alpha),
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.4,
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
      ),
    );
  }

  Widget _buildAnimatedEmblem() {
    return AnimatedBuilder(
      animation: Listenable.merge([_introController, _ambientController]),
      builder: (context, _) {
        final pulse =
            1.0 + math.sin(_ambientController.value * 2 * math.pi * 2) * 0.015;
        final haloAlpha = (_emblemFill.value * 0.28).clamp(0.0, 1.0);

        return Transform.scale(
          scale: _emblemScale.value * pulse,
          child: SizedBox(
            width: 152,
            height: 152,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Soft golden radial halo behind the emblem (Impeller-safe)
                Container(
                  width: 152,
                  height: 152,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _goldPrimary.withValues(alpha: haloAlpha),
                        _goldPrimary.withValues(alpha: haloAlpha * 0.35),
                        _goldPrimary.withValues(alpha: 0.0),
                      ],
                      stops: const [0.3, 0.65, 1.0],
                    ),
                  ),
                ),

                // Custom-painted emblem with progressive path draw + shimmer
                CustomPaint(
                  size: const Size(152, 152),
                  painter: _KarobarEmblemPainter(
                    ringProgress: _ringDraw.value,
                    innerProgress: _emblemFill.value,
                    shimmerProgress: _shimmerProgress.value,
                    goldLight: _goldLight,
                    goldPrimary: _goldPrimary,
                    goldDeep: _goldDeep,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildUrduBrandTitle() {
    return AnimatedBuilder(
      animation: _introController,
      builder: (context, _) {
        final alpha = _titleFade.value;
        return SlideTransition(
          position: _titleSlide,
          child: Text(
            'کاروبار',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _ivory.withValues(alpha: alpha),
              fontSize: 54,
              fontWeight: FontWeight.w800,
              height: 1.25,
              shadows: [
                Shadow(
                  color: _goldPrimary.withValues(alpha: 0.45 * alpha),
                  blurRadius: 24,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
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
            painter: _OrnamentalDividerPainter(
              opacity: progress,
              goldLight: _goldLight,
              goldPrimary: _goldPrimary,
            ),
          ),
        );
      },
    );
  }

  Widget _buildUrduTagline() {
    return AnimatedBuilder(
      animation: _introController,
      builder: (context, _) {
        return SlideTransition(
          position: _taglineSlide,
          child: Text(
            'آپ کے کاروبار کا ڈیجیٹل ساتھی',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _mintIvory.withValues(alpha: _taglineFade.value),
              fontSize: 18,
              fontWeight: FontWeight.w500,
              height: 1.5,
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
              const Color(0xFF9F791C),
              const Color(0xFFF6DF96),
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
  _GeometricBackdropPainter({
    required this.fade,
    required this.rotation,
    required this.goldColor,
  });

  final double fade;
  final double rotation;
  final Color goldColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (fade <= 0) return;

    final center = Offset(size.width / 2, size.height * 0.44);
    final baseRadius = math.min(size.width, size.height) * 0.42;

    final linePaint = Paint()
      ..color = goldColor.withValues(alpha: 0.08 * fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    // Outer subtle octagonal Rub-el-Hizb inspired star
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation * 0.35);
    _drawRotatedSquare(canvas, baseRadius * 0.92, 0, linePaint);
    _drawRotatedSquare(canvas, baseRadius * 0.92, math.pi / 4, linePaint);
    canvas.restore();

    // Inner counter-rotating star ring
    final innerPaint = Paint()
      ..color = goldColor.withValues(alpha: 0.06 * fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-rotation * 0.5);
    _drawRotatedSquare(canvas, baseRadius * 1.24, 0, innerPaint);
    _drawRotatedSquare(canvas, baseRadius * 1.24, math.pi / 4, innerPaint);
    canvas.drawCircle(Offset.zero, baseRadius * 1.08, innerPaint);
    canvas.restore();

    // Subtle floating golden motes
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
      motePaint.color = goldColor.withValues(alpha: 0.22 * fade * twinkle);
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
    return oldDelegate.fade != fade ||
        oldDelegate.rotation != rotation ||
        oldDelegate.goldColor != goldColor;
  }
}

class _KarobarEmblemPainter extends CustomPainter {
  _KarobarEmblemPainter({
    required this.ringProgress,
    required this.innerProgress,
    required this.shimmerProgress,
    required this.goldLight,
    required this.goldPrimary,
    required this.goldDeep,
  });

  final double ringProgress;
  final double innerProgress;
  final double shimmerProgress;
  final Color goldLight;
  final Color goldPrimary;
  final Color goldDeep;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width * 0.44;

    final metallicShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [goldLight, goldPrimary, goldDeep],
    ).createShader(Rect.fromCircle(center: center, radius: outerRadius));

    // 1. Progressive outer seal ring
    if (ringProgress > 0) {
      final outerRingPaint = Paint()
        ..shader = metallicShader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;

      final ringPath = Path()
        ..addOval(Rect.fromCircle(center: center, radius: outerRadius));
      _drawPartialPath(canvas, ringPath, ringProgress, outerRingPaint);

      // Subtle inner dashed-feel ring
      final innerRingPaint = Paint()
        ..color = goldLight.withValues(alpha: 0.45 * ringProgress)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;

      final innerRingPath = Path()
        ..addOval(Rect.fromCircle(center: center, radius: outerRadius * 0.86));
      _drawPartialPath(canvas, innerRingPath, ringProgress, innerRingPaint);
    }

    // 2. Inner commerce arch & rising growth bars (symbolizing Karobaar)
    if (innerProgress > 0) {
      final fillAlpha = innerProgress.clamp(0.0, 1.0);

      // Soft dark-emerald medallion backdrop inside the ring
      final medallionPaint = Paint()
        ..color = const Color(0xFF06291F).withValues(alpha: 0.85 * fillAlpha)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, outerRadius * 0.82, medallionPaint);

      // Traditional Mughal-inspired pointed arch framing the growth motif
      final archPath = Path();
      final archW = outerRadius * 0.92;
      final archH = outerRadius * 0.96;
      final bottomY = center.dy + archH * 0.46;
      final topY = center.dy - archH * 0.50;

      archPath.moveTo(center.dx - archW * 0.44, bottomY);
      archPath.lineTo(center.dx - archW * 0.44, center.dy - archH * 0.04);
      archPath.quadraticBezierTo(
        center.dx - archW * 0.42,
        center.dy - archH * 0.34,
        center.dx,
        topY,
      );
      archPath.quadraticBezierTo(
        center.dx + archW * 0.42,
        center.dy - archH * 0.34,
        center.dx + archW * 0.44,
        center.dy - archH * 0.04,
      );
      archPath.lineTo(center.dx + archW * 0.44, bottomY);
      archPath.close();

      final archStrokePaint = Paint()
        ..shader = metallicShader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round;

      _drawPartialPath(canvas, archPath, fillAlpha, archStrokePaint);

      // Three rising ledger / growth bars inside the arch
      final barPaint = Paint()
        ..shader = metallicShader
        ..style = PaintingStyle.fill;

      final barWidth = outerRadius * 0.13;
      final barSpacing = outerRadius * 0.21;
      final baseY = bottomY - outerRadius * 0.12;
      final maxHeights = [
        outerRadius * 0.26,
        outerRadius * 0.42,
        outerRadius * 0.60,
      ];

      for (int i = 0; i < 3; i++) {
        final barDelay = i * 0.15;
        final barGrowth = ((fillAlpha - barDelay) / (1.0 - barDelay))
            .clamp(0.0, 1.0);
        final height = maxHeights[i] * barGrowth;
        if (height <= 0) continue;

        final x = center.dx + (i - 1) * barSpacing;
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTRB(
            x - barWidth / 2,
            baseY - height,
            x + barWidth / 2,
            baseY,
          ),
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        );
        canvas.drawRRect(rect, barPaint);
      }

      // Small golden star/diamond above the arch peak
      final starProgress = ((fillAlpha - 0.35) / 0.65).clamp(0.0, 1.0);
      if (starProgress > 0) {
        final starCenter = Offset(center.dx, topY - outerRadius * 0.14);
        final r = outerRadius * 0.08 * starProgress;
        final starPath = Path()
          ..moveTo(starCenter.dx, starCenter.dy - r)
          ..lineTo(starCenter.dx + r * 0.75, starCenter.dy)
          ..lineTo(starCenter.dx, starCenter.dy + r)
          ..lineTo(starCenter.dx - r * 0.75, starCenter.dy)
          ..close();
        canvas.drawPath(
          starPath,
          Paint()..color = goldLight.withValues(alpha: starProgress),
        );
      }

      // Diagonal golden shimmer sweep clipped inside the medallion
      if (shimmerProgress > 0.01 && shimmerProgress < 0.99) {
        final sweepOffset = (shimmerProgress * 2.4 - 1.2) * outerRadius;
        canvas.save();
        canvas.clipPath(
          Path()..addOval(Rect.fromCircle(center: center, radius: outerRadius)),
        );
        final shimmerRect = Rect.fromCircle(
          center: center,
          radius: outerRadius,
        );
        final shimmerPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.transparent,
              goldLight.withValues(alpha: 0.28),
              Colors.white.withValues(alpha: 0.35),
              goldLight.withValues(alpha: 0.28),
              Colors.transparent,
            ],
            stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
          ).createShader(shimmerRect.shift(Offset(sweepOffset, sweepOffset * 0.4)));
        canvas.drawCircle(center, outerRadius, shimmerPaint);
        canvas.restore();
      }
    }
  }

  void _drawPartialPath(
    Canvas canvas,
    Path path,
    double progress,
    Paint paint,
  ) {
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped >= 1.0) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final metric in path.computeMetrics()) {
      final extract = metric.extractPath(0, metric.length * clamped);
      canvas.drawPath(extract, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _KarobarEmblemPainter oldDelegate) {
    return oldDelegate.ringProgress != ringProgress ||
        oldDelegate.innerProgress != innerProgress ||
        oldDelegate.shimmerProgress != shimmerProgress;
  }
}

class _OrnamentalDividerPainter extends CustomPainter {
  _OrnamentalDividerPainter({
    required this.opacity,
    required this.goldLight,
    required this.goldPrimary,
  });

  final double opacity;
  final Color goldLight;
  final Color goldPrimary;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || opacity <= 0) return;
    final midY = size.height / 2;
    final midX = size.width / 2;

    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          goldPrimary.withValues(alpha: 0.0),
          goldLight.withValues(alpha: opacity),
          goldPrimary.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size)
      ..strokeWidth = 1.4;

    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), linePaint);

    // Center diamond accent
    const r = 4.2;
    final diamond = Path()
      ..moveTo(midX, midY - r)
      ..lineTo(midX + r, midY)
      ..lineTo(midX, midY + r)
      ..lineTo(midX - r, midY)
      ..close();
    canvas.drawPath(
      diamond,
      Paint()..color = goldLight.withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(covariant _OrnamentalDividerPainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}
