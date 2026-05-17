import 'package:flutter/material.dart';

class CountryFlag extends StatelessWidget {
  const CountryFlag({
    super.key,
    required this.flagUrl,
    this.width = 42,
    this.height = 28,
    this.borderRadius = 4,
    this.fallbackIconSize = 18,
  });

  final String flagUrl;
  final double width;
  final double height;
  final double borderRadius;
  final double fallbackIconSize;

  @override
  Widget build(BuildContext context) {
    if (flagUrl.isEmpty) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFE7EAE8),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: Icon(Icons.flag_outlined, size: fallbackIconSize),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.network(
        flagUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: width,
          height: height,
          color: const Color(0xFFE7EAE8),
          child: Icon(Icons.flag_outlined, size: fallbackIconSize),
        ),
      ),
    );
  }
}
