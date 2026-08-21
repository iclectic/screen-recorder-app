import 'package:flutter/material.dart';

/// A small branded logo mark for Nutrivoya. A simple monogram in a rounded
/// container — intentionally original, not copied from any other product.
class NutrivoyaLogo extends StatelessWidget {
  const NutrivoyaLogo({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child: Text(
        'N',
        style: TextStyle(
          color: scheme.onPrimary,
          fontSize: size * 0.5,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}

/// A full Nutrivoya wordmark with logo.
class NutrivoyaWordmark extends StatelessWidget {
  const NutrivoyaWordmark({super.key, this.logoSize = 40, this.fontSize = 22});

  final double logoSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        NutrivoyaLogo(size: logoSize),
        const SizedBox(width: 12),
        Text(
          'Nutrivoya',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }
}
