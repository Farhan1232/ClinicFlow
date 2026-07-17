import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';

/// The ClinicFlow logo mark — a rounded gradient tile with a soft inner glow
/// and a medical glyph. Professional, app-store quality look.
class AppLogo extends StatelessWidget {
  final double size;

  /// On dark backgrounds the tile becomes white with a coloured glyph.
  final bool onDark;

  const AppLogo({super.key, this.size = 64, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: onDark ? null : AppColors.brandGradient,
        color: onDark ? Colors.white : null,
        borderRadius: BorderRadius.circular(size * 0.30),
        boxShadow: [
          BoxShadow(
            color: (onDark ? Colors.black : AppColors.primary)
                .withValues(alpha: onDark ? 0.18 : 0.38),
            blurRadius: size * 0.32,
            offset: Offset(0, size * 0.12),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // subtle top highlight for depth
          Positioned(
            top: size * 0.10,
            child: Container(
              width: size * 0.6,
              height: size * 0.28,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: onDark ? 0.0 : 0.18),
                borderRadius: BorderRadius.circular(size),
              ),
            ),
          ),
          Icon(
            AppIcons.logo,
            size: size * 0.46,
            color: onDark ? AppColors.primary : Colors.white,
          ),
        ],
      ),
    );
  }
}

/// Wordmark + tagline lockup.
class BrandWordmark extends StatelessWidget {
  final Color color;
  final Color tagColor;
  final double size;
  final bool showTagline;

  const BrandWordmark({
    super.key,
    this.color = AppColors.textPrimary,
    this.tagColor = AppColors.textSecondary,
    this.size = 26,
    this.showTagline = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'ClinicFlow',
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            color: color,
            letterSpacing: -0.5,
          ),
        ),
        if (showTagline) ...[
          const SizedBox(height: 4),
          Text(
            'Smart Queue. Better Care.',
            style: TextStyle(fontSize: size * 0.5, color: tagColor),
          ),
        ],
      ],
    );
  }
}
