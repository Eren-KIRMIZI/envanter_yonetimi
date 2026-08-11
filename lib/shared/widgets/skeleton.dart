import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Yüklenen içerik için pulsing iskelet (skeleton) bloğu.
/// Renk, tema yüzey varyantıdır; animasyon tek controller ile hafiftir.
class SkeletonPulse extends StatefulWidget {
  final Widget child;

  const SkeletonPulse({super.key, required this.child});

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_controller),
      child: widget.child,
    );
  }
}

/// İskelet bloğu: soluk yüzey renginde köşeleri yuvarlatılmış kutu.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = AppTheme.radiusLg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Tek satır iskelet: yuvarlak avatar + iki metin çizgisi (kart/liste için).
class SkeletonListTile extends StatelessWidget {
  final bool showTrailing;

  const SkeletonListTile({super.key, this.showTrailing = true});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.base),
      child: Row(
        children: [
          const SkeletonBox(width: 36, height: 36, radius: AppTheme.radiusFull),
          const SizedBox(width: AppTheme.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonBox(height: 12, width: double.infinity),
                const SizedBox(height: 6),
                const SkeletonBox(height: 10, width: 140, radius: AppTheme.radiusLg),
              ],
            ),
          ),
          if (showTrailing) ...[
            const SizedBox(width: AppTheme.sm),
            const SkeletonBox(width: 56, height: 24, radius: AppTheme.radiusLg),
          ],
        ],
      ),
    );
  }
}
