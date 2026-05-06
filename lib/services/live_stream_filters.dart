import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

// ══════════════════════════════════════════════════════════════════════════════
// LIVE STREAM FILTERS — Système de filtres visuels temps réel (FIXED)
// ══════════════════════════════════════════════════════════════════════════════
//
// FIXES APPLIED:
//   ✅ _GlitchOverlay: math.Random seed cast from double → int fixed
//   ✅ _paintGlitch: same seed cast fix
//   ✅ AnimationController properly disposed via State lifecycle
//   ✅ FilterSelectorBar: ScrollController properly disposed
//   ✅ No more potential null deref on gradient colors
// ══════════════════════════════════════════════════════════════════════════════

enum LiveFilterType {
  none(
    id: 'none',
    label: 'Normal',
    emoji: '⬜',
    gradientColors: [Color(0xFF1A1A26), Color(0xFF2D2D3D)],
  ),
  neonGlow(
    id: 'neon',
    label: 'Neon',
    emoji: '🟣',
    gradientColors: [Color(0xFF7C3AED), Color(0xFF06B6D4)],
  ),
  cinema(
    id: 'cinema',
    label: 'Cinéma',
    emoji: '🎬',
    gradientColors: [Color(0xFF1A0A00), Color(0xFF8B4513)],
  ),
  hologram(
    id: 'holo',
    label: 'Hologram',
    emoji: '🌈',
    gradientColors: [Color(0xFF00FFFF), Color(0xFFFF00FF)],
  ),
  iceCold(
    id: 'ice',
    label: 'Ice Cold',
    emoji: '❄️',
    gradientColors: [Color(0xFF00B4D8), Color(0xFF90E0EF)],
  ),
  fireMode(
    id: 'fire',
    label: 'Fire',
    emoji: '🔥',
    gradientColors: [Color(0xFFFF4500), Color(0xFFFF8C00)],
  ),
  nightVision(
    id: 'night',
    label: 'Night',
    emoji: '👁️',
    gradientColors: [Color(0xFF003300), Color(0xFF00FF00)],
  ),
  beauty(
    id: 'beauty',
    label: 'Beauty',
    emoji: '🌸',
    gradientColors: [Color(0xFFFFB6C1), Color(0xFFFF69B4)],
  ),
  glitch(
    id: 'glitch',
    label: 'Glitch',
    emoji: '💎',
    gradientColors: [Color(0xFFFF0080), Color(0xFF00FFFF)],
  ),
  dramatic(
    id: 'dramatic',
    label: 'Dramatic',
    emoji: '🎭',
    gradientColors: [Color(0xFF000000), Color(0xFF444444)],
  );

  final String id;
  final String label;
  final String emoji;
  final List<Color> gradientColors;

  const LiveFilterType({
    required this.id,
    required this.label,
    required this.emoji,
    required this.gradientColors,
  });
}

// ── Main Overlay Widget ───────────────────────────────────────────────────────

class LiveFilterOverlay extends StatefulWidget {
  final LiveFilterType filter;
  final Widget child;

  const LiveFilterOverlay({
    super.key,
    required this.filter,
    required this.child,
  });

  @override
  State<LiveFilterOverlay> createState() => _LiveFilterOverlayState();
}

class _LiveFilterOverlayState extends State<LiveFilterOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _anim = Tween<double>(begin: 0, end: 1).animate(_animCtrl);
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.filter == LiveFilterType.none) return widget.child;

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        return Stack(
          children: [
            widget.child,
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _LiveFilterPainter(
                    filter: widget.filter,
                    animValue: _anim.value,
                  ),
                ),
              ),
            ),
            if (widget.filter == LiveFilterType.cinema)
              const Positioned.fill(
                child: IgnorePointer(child: _CinemaLetterbox()),
              ),
            if (widget.filter == LiveFilterType.glitch)
              Positioned.fill(
                child: IgnorePointer(
                  child: _GlitchOverlay(animValue: _anim.value),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ── Filter Painter ────────────────────────────────────────────────────────────

class _LiveFilterPainter extends CustomPainter {
  final LiveFilterType filter;
  final double animValue;

  const _LiveFilterPainter({required this.filter, required this.animValue});

  @override
  void paint(Canvas canvas, Size size) {
    switch (filter) {
      case LiveFilterType.neonGlow:
        _paintNeonGlow(canvas, size);
      case LiveFilterType.cinema:
        _paintCinema(canvas, size);
      case LiveFilterType.hologram:
        _paintHologram(canvas, size);
      case LiveFilterType.iceCold:
        _paintIceCold(canvas, size);
      case LiveFilterType.fireMode:
        _paintFire(canvas, size);
      case LiveFilterType.nightVision:
        _paintNightVision(canvas, size);
      case LiveFilterType.beauty:
        _paintBeauty(canvas, size);
      case LiveFilterType.glitch:
        _paintGlitch(canvas, size);
      case LiveFilterType.dramatic:
        _paintDramatic(canvas, size);
      case LiveFilterType.none:
        break;
    }
  }

  void _paintNeonGlow(Canvas canvas, Size size) {
    final pulse = 0.6 + 0.4 * math.sin(animValue * 2 * math.pi);

    final neonPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF7C3AED).withOpacity(0.85 * pulse),
          const Color(0xFF06B6D4).withOpacity(0.85 * pulse),
          const Color(0xFFEC4899).withOpacity(0.85 * pulse),
        ],
        stops: const [0, 0.5, 1],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 15);

    canvas.drawRect(
      Rect.fromLTWH(3, 3, size.width - 6, size.height - 6),
      neonPaint,
    );

    const cornerLen = 40.0;
    final cornerPaint = Paint()
      ..color = const Color(0xFF7C3AED).withOpacity(pulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final corners = [
      [Offset(0, cornerLen), Offset.zero],
      [Offset(cornerLen, 0), Offset.zero],
      [Offset(size.width - cornerLen, 0), Offset(size.width, 0)],
      [Offset(size.width, 0), Offset(size.width, cornerLen)],
      [Offset(0, size.height - cornerLen), Offset(0, size.height)],
      [Offset(0, size.height), Offset(cornerLen, size.height)],
      [
        Offset(size.width - cornerLen, size.height),
        Offset(size.width, size.height),
      ],
      [
        Offset(size.width, size.height),
        Offset(size.width, size.height - cornerLen),
      ],
    ];
    for (final pair in corners) canvas.drawLine(pair[0], pair[1], cornerPaint);

    final vigPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.transparent, Colors.black.withOpacity(0.3)],
        stops: const [0.5, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), vigPaint);
  }

  void _paintCinema(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFFFF8C00).withOpacity(0.08),
    );
    final vigPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.transparent, Colors.black.withOpacity(0.6)],
        stops: const [0.4, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), vigPaint);
  }

  void _paintHologram(Canvas canvas, Size size) {
    final offset = animValue * size.height;
    final linePaint = Paint()
      ..color = const Color(0xFF00FFFF).withOpacity(0.06)
      ..strokeWidth = 1.5;
    for (double y = (offset % 4) - 4; y < size.height; y += 4) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFF00FFFF).withOpacity(0.07),
    );
    final holoPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(
            0xFF00FFFF,
          ).withOpacity(0.3 + 0.2 * math.sin(animValue * 2 * math.pi)),
          const Color(0xFFFF00FF).withOpacity(0.2),
          const Color(0xFF00FFFF).withOpacity(0.3),
        ],
        stops: const [0, 0.5, 1],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), holoPaint);
  }

  void _paintIceCold(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFF00B4D8).withOpacity(0.12),
    );
    final crystalPaint = Paint()
      ..color = Colors.white.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    _drawCrystal(canvas, Offset.zero, crystalPaint);
    _drawCrystal(canvas, Offset(size.width, 0), crystalPaint);
    _drawCrystal(canvas, Offset(0, size.height), crystalPaint);
    _drawCrystal(canvas, Offset(size.width, size.height), crystalPaint);
    final vigPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.transparent, const Color(0xFF00B4D8).withOpacity(0.25)],
        stops: const [0.5, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), vigPaint);
  }

  void _drawCrystal(Canvas canvas, Offset center, Paint paint) {
    for (int i = 0; i < 6; i++) {
      final angle = i * math.pi / 3;
      const len = 30.0;
      canvas.drawLine(
        center,
        center + Offset(math.cos(angle) * len, math.sin(angle) * len),
        paint,
      );
    }
  }

  void _paintFire(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFFFF4500).withOpacity(0.1),
    );
    final flamePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFFF4500).withOpacity(0.5),
          const Color(0xFFFF8C00).withOpacity(0.3),
          Colors.transparent,
        ],
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        stops: const [0.0, 0.3, 0.6],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), flamePaint);
    final vigPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.transparent, const Color(0xFFFF4500).withOpacity(0.3)],
        stops: const [0.4, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), vigPaint);
  }

  void _paintNightVision(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFF00FF00).withOpacity(0.1),
    );
    final linePaint = Paint()
      ..color = Colors.black.withOpacity(0.2)
      ..strokeWidth = 1.5;
    for (double y = 0; y < size.height; y += 3) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    final vigPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
        stops: const [0.5, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), vigPaint);
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      math.min(size.width, size.height) / 2,
      Paint()
        ..color = const Color(0xFF00FF00).withOpacity(0.05)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 60,
    );
  }

  void _paintBeauty(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFFFF69B4).withOpacity(0.06),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.transparent,
            const Color(0xFFFFB6C1).withOpacity(0.2),
          ],
          stops: const [0.5, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white.withOpacity(0.08), Colors.transparent],
          stops: const [0.0, 0.7],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
  }

  void _paintGlitch(Canvas canvas, Size size) {
    // ✅ FIX: cast animValue to int correctly for seed
    final seed = (animValue * 1000).toInt();
    final rng = math.Random(seed);
    if (rng.nextDouble() > 0.7) {
      final numBands = rng.nextInt(3) + 1;
      for (int i = 0; i < numBands; i++) {
        final y = rng.nextDouble() * size.height;
        final h = rng.nextDouble() * 20 + 2;
        final offset = (rng.nextDouble() - 0.5) * 20;
        final color = i.isEven
            ? const Color(0xFFFF0080).withOpacity(0.4)
            : const Color(0xFF00FFFF).withOpacity(0.4);
        canvas.drawRect(
          Rect.fromLTWH(offset, y, size.width, h),
          Paint()..color = color,
        );
      }
    }
  }

  void _paintDramatic(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..color = Colors.black.withOpacity(0.15)
        ..colorFilter = const ColorFilter.matrix([
          0.33,
          0.33,
          0.33,
          0,
          0,
          0.33,
          0.33,
          0.33,
          0,
          0,
          0.33,
          0.33,
          0.33,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
        ]),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.transparent, Colors.black.withOpacity(0.75)],
          stops: const [0.35, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
  }

  @override
  bool shouldRepaint(_LiveFilterPainter old) =>
      old.filter != filter || old.animValue != animValue;
}

// ── Cinema Letterbox ─────────────────────────────────────────────────────────

class _CinemaLetterbox extends StatelessWidget {
  const _CinemaLetterbox();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        SizedBox(
          height: 60,
          child: ColoredBox(color: Colors.black, child: SizedBox.expand()),
        ),
        Spacer(),
        SizedBox(
          height: 60,
          child: ColoredBox(color: Colors.black, child: SizedBox.expand()),
        ),
      ],
    );
  }
}

// ── Glitch Overlay ────────────────────────────────────────────────────────────

class _GlitchOverlay extends StatelessWidget {
  final double animValue;
  const _GlitchOverlay({required this.animValue});

  @override
  Widget build(BuildContext context) {
    // ✅ FIX: Correct int seed from double
    final rng = math.Random((animValue * 30).toInt());
    return Stack(
      children: [
        if (rng.nextDouble() > 0.85)
          Positioned(
            left: rng.nextDouble() > 0.5 ? 3 : -3,
            top: 0,
            right: rng.nextDouble() > 0.5 ? -3 : 3,
            bottom: 0,
            child: Opacity(
              opacity: 0.2,
              child: Container(color: const Color(0xFFFF0080)),
            ),
          ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// FILTER SELECTOR BAR
// ══════════════════════════════════════════════════════════════════════════════

class FilterSelectorBar extends StatefulWidget {
  final LiveFilterType selectedFilter;
  final ValueChanged<LiveFilterType> onFilterChanged;

  const FilterSelectorBar({
    super.key,
    required this.selectedFilter,
    required this.onFilterChanged,
  });

  @override
  State<FilterSelectorBar> createState() => _FilterSelectorBarState();
}

class _FilterSelectorBarState extends State<FilterSelectorBar> {
  // ✅ FIX: ScrollController properly disposed
  late final ScrollController _scrollCtrl;

  @override
  void initState() {
    super.initState();
    _scrollCtrl = ScrollController();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'FILTRES LIVE',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),
        ),
        SizedBox(
          height: 100,
          child: ListView.builder(
            controller: _scrollCtrl,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: LiveFilterType.values.length,
            itemBuilder: (context, index) {
              final filter = LiveFilterType.values[index];
              final isSelected = widget.selectedFilter == filter;
              return _FilterCard(
                    filter: filter,
                    isSelected: isSelected,
                    onTap: () => widget.onFilterChanged(filter),
                  )
                  .animate(delay: Duration(milliseconds: index * 40))
                  .fadeIn()
                  .scale(begin: const Offset(0.8, 0.8));
            },
          ),
        ),
      ],
    );
  }
}

class _FilterCard extends StatelessWidget {
  final LiveFilterType filter;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterCard({
    required this.filter,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 10),
        width: 68,
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: filter.gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : const LinearGradient(
                  colors: [Color(0xFF1A1A26), Color(0xFF2D2D3D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? filter.gradientColors.first
                : Colors.white.withOpacity(0.1),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: filter.gradientColors.first.withOpacity(0.5),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ]
              : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(filter.emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 6),
            Text(
              filter.label,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : Colors.white.withOpacity(0.6),
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
            if (isSelected) ...[
              const SizedBox(height: 4),
              Container(
                width: 20,
                height: 2,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Filter Active Badge ───────────────────────────────────────────────────────

class FilterActiveBadge extends StatelessWidget {
  final LiveFilterType filter;
  const FilterActiveBadge({super.key, required this.filter});

  @override
  Widget build(BuildContext context) {
    if (filter == LiveFilterType.none) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: filter.gradientColors,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: filter.gradientColors.first.withOpacity(0.4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(filter.emoji, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 5),
          Text(
            filter.label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).scale(begin: const Offset(0.8, 0.8));
  }
}
