import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Флаг страны с кэшированием и заглушкой.
///
/// На мобильных — CachedNetworkImage (картинка сохраняется на диск
/// и показывается без интернета). В браузере — обычный тег <img>,
/// чтобы не зависеть от CORS-заголовков сервера картинок.
class FlagImage extends StatelessWidget {
  const FlagImage({
    super.key,
    required this.url,
    this.width = 48,
    this.height,
    this.borderRadius = 6,
    this.fit = BoxFit.cover,
    this.semanticLabel,
  });

  final String url;
  final double width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final h = height ?? width * 2 / 3;
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: width,
      height: h,
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(Icons.flag_outlined, size: h * 0.5, color: scheme.outline),
    );

    final Widget image = kIsWeb
        ? Image.network(
            url,
            width: width,
            height: h,
            fit: fit,
            semanticLabel: semanticLabel,
            webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
            errorBuilder: (_, _, _) => placeholder,
          )
        : CachedNetworkImage(
            imageUrl: url,
            width: width,
            height: h,
            fit: fit,
            placeholder: (_, _) => placeholder,
            errorWidget: (_, _, _) => placeholder,
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: scheme.outlineVariant, width: 0.5),
        ),
        child: image,
      ),
    );
  }
}
