import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../common/generated/assets.dart';
import '../../../common/widget/common_image.dart';

/// 进入页：一堆自旋转美元 GIF
class DollarLoadingCrowd extends StatelessWidget {
  const DollarLoadingCrowd({super.key});

  @override
  Widget build(BuildContext context) {
    const sizes = <double>[40, 52, 64, 46, 72, 44, 58, 50, 66];
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 300,
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (var i = 0; i < sizes.length; i++)
                  Transform.translate(
                    offset: Offset(
                      math.cos(i * 0.95) * (54 + i * 7),
                      math.sin(i * 1.15) * (40 + i * 5),
                    ),
                    child: CommonImage(
                      Assets.images.dollarNewRotate,
                      width: sizes[i],
                      height: sizes[i],
                      animated: true,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '正在结算今日战绩…',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}

class _SprayParticle {
  _SprayParticle({
    required this.seed,
    required this.delay,
    required this.duration,
    required this.size,
    required this.xSpread,
    required this.spin,
    required this.arc,
  });

  final double seed;
  final double delay;
  final double duration;
  final double size;
  final double xSpread;
  final double spin;
  final double arc;
}

/// 持续喷射金币（dollar_static），直到组件 dispose
class DollarSprayOverlay extends StatefulWidget {
  const DollarSprayOverlay({
    super.key,
    this.particleCount = 42,
  });

  final int particleCount;

  @override
  State<DollarSprayOverlay> createState() => _DollarSprayOverlayState();
}

class _DollarSprayOverlayState extends State<DollarSprayOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_SprayParticle> _particles;
  final _rng = math.Random(7);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
    _particles = List.generate(widget.particleCount, (_) {
      return _SprayParticle(
        seed: _rng.nextDouble(),
        delay: _rng.nextDouble(),
        duration: 0.5 + _rng.nextDouble() * 0.5,
        size: 20 + _rng.nextDouble() * 28,
        xSpread: (_rng.nextDouble() - 0.5) * 2.2,
        spin: (_rng.nextDouble() - 0.5) * 8,
        arc: 0.15 + _rng.nextDouble() * 0.35,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final h = constraints.maxHeight;
              // 从顶部偏中位置「喷」出来
              final ox = w * 0.5;
              final oy = h * 0.12;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final p in _particles)
                    _buildParticle(p, ox, oy, w, h, _controller.value),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildParticle(
    _SprayParticle p,
    double ox,
    double oy,
    double w,
    double h,
    double t,
  ) {
    var local = (t + p.delay) % 1.0;
    if (local < 0) local += 1.0;
    // 在周期内按 duration 播完一趟，其余时间隐身，制造连续喷射感
    final progress = (local / p.duration);
    if (progress < 0 || progress > 1) {
      return const SizedBox.shrink();
    }

    final ease = Curves.easeOutCubic.transform(progress);
    // 轻微抛物线：先偏上再落下
    final lift = math.sin(progress * math.pi) * h * p.arc;
    final x = ox + p.xSpread * w * 0.48 * ease;
    final y = oy - lift + (h * 0.78) * (ease * ease);
    final opacity = ((1 - progress) * (0.65 + 0.35 * p.seed)).clamp(0.0, 1.0);
    final scale = 0.55 + 0.7 * (1 - progress * 0.85);
    final angle = p.spin * progress * math.pi;

    return Positioned(
      left: x - p.size / 2,
      top: y - p.size / 2,
      child: Opacity(
        opacity: opacity,
        child: Transform.rotate(
          angle: angle,
          child: Transform.scale(
            scale: scale,
            child: CommonImage(
              Assets.images.dollarStatic,
              width: p.size,
              height: p.size,
            ),
          ),
        ),
      ),
    );
  }
}
