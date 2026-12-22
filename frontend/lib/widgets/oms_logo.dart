import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';

/// Branded OMS emblem with blue gradient badge and optional wordmark.
class OmsLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool lightText;

  const OmsLogo({
    super.key,
    this.size = 48,
    this.showText = true,
    this.lightText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(size * 0.28),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryBlue.withValues(alpha: 0.28),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            Icons.apartment_rounded,
            color: AppColors.white,
            size: size * 0.56,
          ),
        ),
        if (showText) ...[
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'OMS',
                style: TextStyle(
                  fontSize: size * 0.44,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: lightText ? AppColors.white : AppColors.darkBlue,
                ),
              ),
              Text(
                'Office Management',
                style: TextStyle(
                  fontSize: size * 0.23,
                  fontWeight: FontWeight.w500,
                  color: lightText
                      ? AppColors.white.withValues(alpha: 0.8)
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
