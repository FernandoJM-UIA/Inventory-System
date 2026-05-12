import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../utils/media_url_resolver.dart';

enum AppImageType {
  asset,
  user,
}

class AppImageWidget extends StatelessWidget {
  final String? imageUrl;
  final AppImageType type;
  final double size;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxFit fit;
  final bool isCircular;

  final bool useIconOnly;

  const AppImageWidget({
    super.key,
    this.imageUrl,
    required this.type,
    this.size = 50,
    this.width,
    this.height,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.isCircular = false,
    this.useIconOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveWidth = width ?? size;
    final effectiveHeight = height ?? size;
    
    // Normalize URL
    final normalizedUrl = imageUrl != null && imageUrl!.startsWith('http') 
        ? MediaUrlResolver.normalize(imageUrl) 
        : imageUrl;
        
    final hasImage = normalizedUrl != null && normalizedUrl.isNotEmpty;

    if (useIconOnly) {
      return _wrapWithShape(_buildIconIndicator(hasImage));
    }

    Widget placeholder = _buildPlaceholder();
    if (!hasImage) {
      return _wrapWithShape(placeholder);
    }

    Widget imageWidget;
    if (normalizedUrl.startsWith('http')) {
      imageWidget = CachedNetworkImage(
        imageUrl: normalizedUrl,
        width: effectiveWidth,
        height: effectiveHeight,
        fit: fit,
        placeholder: (context, url) => Container(
          width: effectiveWidth,
          height: effectiveHeight,
          color: Colors.grey[100],
          child: const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFE53935)),
            ),
          ),
        ),
        errorWidget: (context, url, error) => placeholder,
      );
    } else {
      // Local file
      final file = File(normalizedUrl);
      if (file.existsSync()) {
        imageWidget = Image.file(
          file,
          width: effectiveWidth,
          height: effectiveHeight,
          fit: fit,
          errorBuilder: (context, error, stackTrace) => placeholder,
        );
      } else {
        imageWidget = placeholder;
      }
    }

    return _wrapWithShape(imageWidget);
  }

  Widget _wrapWithShape(Widget child) {
    if (isCircular) {
      return ClipOval(child: child);
    }
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(12),
      child: child,
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: width ?? size,
      height: height ?? size,
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Center(
        child: Icon(
          type == AppImageType.asset ? Icons.inventory_2_outlined : Icons.person_outline,
          color: Colors.grey[300],
          size: size * 0.4,
        ),
      ),
    );
  }

  Widget _buildIconIndicator(bool hasImage) {
    return Container(
      width: width ?? size,
      height: height ?? size,
      decoration: BoxDecoration(
        color: hasImage ? const Color(0xFFFFEBEE) : Colors.grey[100],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            type == AppImageType.asset ? Icons.inventory_2 : Icons.person,
            color: hasImage ? const Color(0xFFE53935) : Colors.grey[400],
            size: size * 0.5,
          ),
          if (hasImage)
            Positioned(
              right: size * 0.15,
              top: size * 0.15,
              child: Container(
                width: size * 0.15,
                height: size * 0.15,
                decoration: const BoxDecoration(
                  color: Color(0xFFE53935),
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
