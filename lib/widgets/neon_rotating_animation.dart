import 'package:flutter/material.dart';

class NeonRotatingAnimation extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final Color neonColor;
  final double glowIntensity;
  final bool isRotating;
  
  const NeonRotatingAnimation({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 2000),
    this.neonColor = const Color(0xFFbc13fe),
    this.glowIntensity = 0.6,
    this.isRotating = true,
  });

  @override
  State<NeonRotatingAnimation> createState() => _NeonRotatingAnimationState();
}

class _NeonRotatingAnimationState extends State<NeonRotatingAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _rotationAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );

    if (widget.isRotating) {
      _controller.repeat();
    }

    _rotationAnimation = Tween<double>(
      begin: 0,
      end: 2 * 3.14159, // Full rotation in radians
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.linear,
    ));

    _glowAnimation = Tween<double>(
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
      animation: _controller,
      builder: (context, child) {
        return Transform.rotate(
          angle: _rotationAnimation.value,
          child: Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: widget.neonColor.withAlpha((255 * 0.3 * _glowAnimation.value).round()),
                  blurRadius: 20 * _glowAnimation.value,
                  spreadRadius: 2 * _glowAnimation.value,
                ),
                BoxShadow(
                  color: widget.neonColor.withAlpha((255 * 0.2 * _glowAnimation.value).round()),
                  blurRadius: 40 * _glowAnimation.value,
                  spreadRadius: 4 * _glowAnimation.value,
                ),
              ],
            ),
            child: widget.child,
          ),
        );
      },
      child: widget.child,
    );
  }
}