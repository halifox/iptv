import 'package:flutter/cupertino.dart';

class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF111A2C), Color(0xFF070A10), Color(0xFF151021)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            left: -140,
            top: -180,
            child: AmbientOrb(color: Color(0x3350C8FF), size: 440),
          ),
          Positioned(
            right: -120,
            bottom: -220,
            child: AmbientOrb(color: Color(0x337C5CFC), size: 520),
          ),
        ],
      ),
    );
  }
}

class AmbientOrb extends StatelessWidget {
  const AmbientOrb({required this.color, required this.size, super.key});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}
