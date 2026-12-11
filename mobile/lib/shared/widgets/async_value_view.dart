import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// The Nimiteim waveform. Five bars, mint on any background.
class NimiteimLogo extends StatelessWidget {
  const NimiteimLogo({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _WaveformPainter(NimiteimTheme.mark),
    );
  }
}

/// Wordmark from the brand lockup: waveform, lowercase name, mint dot.
class NimiteimWordmark extends StatelessWidget {
  const NimiteimWordmark({
    super.key,
    this.logoSize = 40,
    this.fontSize = 22,
    this.showTagline = false,
  });

  final double logoSize;
  final double fontSize;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: fontSize * 0.8,
        vertical: fontSize * 0.7,
      ),
      decoration: BoxDecoration(
        color: NimiteimTheme.plate,
        borderRadius: BorderRadius.circular(fontSize),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              NimiteimLogo(size: logoSize * 0.72),
              SizedBox(width: fontSize * 0.4),
              Text(
                'nimiteim',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  height: 1,
                ),
              ),
              SizedBox(width: fontSize * 0.28),
              Container(
                width: fontSize * 0.28,
                height: fontSize * 0.28,
                decoration: const BoxDecoration(
                  color: NimiteimTheme.mark,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          if (showTagline) ...[
            SizedBox(height: fontSize * 0.45),
            Text(
              NimiteimTheme.tagline,
              style: TextStyle(
                color: const Color(0xFF9AA3AD),
                fontSize: fontSize * 0.42,
                height: 1.2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  const _WaveformPainter(this.color);

  final Color color;

  /// Relative bar heights, centered, matching the brand mark.
  static const _heights = [0.42, 0.92, 0.58, 1.0, 0.36];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const count = 5;
    final gap = size.width * 0.1;
    final barWidth = (size.width - gap * (count - 1)) / count;
    final radius = Radius.circular(barWidth / 2);
    for (var i = 0; i < count; i++) {
      final height = size.height * _heights[i];
      final top = (size.height - height) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(i * (barWidth + gap), top, barWidth, height),
          radius,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) =>
      oldDelegate.color != color;
}
