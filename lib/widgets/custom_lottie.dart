import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../utils/constants.dart';

/// Mild, purposeful Lottie animation wrapper with resilient fallback icons
/// so missing or malformed asset errors can never crash the UI.
class CustomLottie extends StatelessWidget {
  const CustomLottie({
    super.key,
    required this.assetPath,
    required this.fallbackIcon,
    this.size = 96,
    this.repeat = true,
    this.fallbackColor,
  });

  factory CustomLottie.focusPulse({Key? key, double size = 120}) {
    return CustomLottie(
      key: key,
      assetPath: AppConstants.lottieFocusPulse,
      fallbackIcon: Icons.center_focus_strong_rounded,
      size: size,
      repeat: true,
    );
  }

  factory CustomLottie.emptyState({Key? key, double size = 110}) {
    return CustomLottie(
      key: key,
      assetPath: AppConstants.lottieEmptyState,
      fallbackIcon: Icons.inbox_rounded,
      size: size,
      repeat: true,
    );
  }

  factory CustomLottie.loadingDots({Key? key, double size = 64}) {
    return CustomLottie(
      key: key,
      assetPath: AppConstants.lottieLoadingDots,
      fallbackIcon: Icons.hourglass_top_rounded,
      size: size,
      repeat: true,
    );
  }

  factory CustomLottie.celebrateCheck({Key? key, double size = 110}) {
    return CustomLottie(
      key: key,
      assetPath: AppConstants.lottieCelebrateCheck,
      fallbackIcon: Icons.check_circle_rounded,
      size: size,
      repeat: false,
      fallbackColor: const Color(0xFF10B981),
    );
  }

  final String assetPath;
  final IconData fallbackIcon;
  final double size;
  final bool repeat;
  final Color? fallbackColor;

  @override
  Widget build(BuildContext context) {
    final color = fallbackColor ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: size,
      height: size,
      child: Lottie.asset(
        assetPath,
        repeat: repeat,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Center(
          child: Icon(
            fallbackIcon,
            size: size * 0.6,
            color: color,
          ),
        ),
      ),
    );
  }
}
