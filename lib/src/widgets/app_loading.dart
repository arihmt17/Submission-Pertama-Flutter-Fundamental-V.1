import 'package:flutter/material.dart';

/// A small centered loading indicator used across the app.
/// Keeps a consistent size and color based on theme.
class AppLoading extends StatelessWidget {
  final double size;

  const AppLoading({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SizedBox(
        height: size,
        width: size,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
        ),
      ),
    );
  }
}
