import 'package:flutter/material.dart';

import '../theme/moka_theme.dart';

class ProductImage extends StatelessWidget {
  final String imagePath;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const ProductImage({
    super.key,
    required this.imagePath,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
  });

  Widget _fallback({bool loading = false}) {
    return SizedBox(
      width: width,
      height: height,
      child: ColoredBox(
        color: MokaColors.pinkSoft,
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: MokaColors.brown,
                  ),
                )
              : const Icon(Icons.coffee, size: 32, color: MokaColors.brownSoft),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget image;
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      image = Image.network(
        imagePath,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _fallback(loading: true);
        },
        errorBuilder: (context, error, stackTrace) => _fallback(),
      );
    } else if (imagePath.startsWith('assets/')) {
      image = Image.asset(
        imagePath,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _fallback(),
      );
    } else {
      image = _fallback();
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: image);
    }
    return image;
  }
}
