import 'package:flutter/material.dart';

class NeonPulseAnimation extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final Color neonColor;
  final double glowIntensity;
  
  const NeonPulseAnimation({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1500),
    this.neonColor = const Color(0xFF00f3ff),
    this.glowIntensity = 0.6,
  });

  @override
  State<NeonPulseAnimation> createState() => _NeonPulseAnimationState();
}

class _NeonPulseAnimationState extends State<NeonPulseAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    )..repeat(reverse: true); // Repeat with reverse for pulsing effect

    _animation = Tween<double>(
      begin: 1.0,
      end: 1.0 + widget.glowIntensity,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutSine,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: widget.neonColor.withAlpha((255 * 0.3 * _animation.value).round()),
                blurRadius: 20 * _animation.value,
                spreadRadius: 2 * _animation.value,
              ),
              BoxShadow(
                color: widget.neonColor.withAlpha((255 * 0.2 * _animation.value).round()),
                blurRadius: 40 * _animation.value,
                spreadRadius: 4 * _animation.value,
              ),
            ],
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}