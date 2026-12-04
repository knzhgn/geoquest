import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Переключатель оптимизации изображений (неделя 10).
///
/// Включён по умолчанию. В Настройках → Диагностика его можно выключить,
/// чтобы снять в DevTools профиль «до» и «после» в одной и той же сборке.
abstract final class ImagePerformance {
  static final optimized = ValueNotifier<bool>(true);

  /// flagcdn отдаёт флаги нескольких ширин: w20, w40, w80, w160, w320…
  static const _flagCdnWidths = [40, 80, 160, 320, 640];

  /// Подбирает картинку нужной ширины вместо всегда-320px.
  /// Флаг 52 px на экране с плотностью 3 → нужна ширина 160, а не 320:
  /// в 4 раза меньше пикселей для декодирования и хранения в памяти.
  static String flagUrlFor(String url, int physicalWidth) {
    final match = RegExp(r'/w(\d+)/').firstMatch(url);
    if (match == null || !url.contains('flagcdn.com')) return url;
    final width = _flagCdnWidths.firstWhere(
      (w) => w >= physicalWidth,
      orElse: () => _flagCdnWidths.last,
    );
    return url.replaceRange(match.start, match.end, '/w$width/');
  }
}

/// Флаг страны с кэшированием и заглушкой.
///
/// На мобильных — CachedNetworkImage (картинка сохраняется на диск
/// и показывается без интернета). В браузере — обычный тег <img>,
/// чтобы не зависеть от CORS-заголовков сервера картинок.
///
/// Оптимизация (неделя 10): картинка запрашивается и декодируется
/// в размере, в котором она реально видна на экране (`memCacheWidth`),
/// а не в полном — меньше трафика, памяти и работы растеризатора.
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

  /// В widget-тестах сети и плагина кэша нет — показываем только заглушку.
  @visibleForTesting
  static bool placeholderOnly = false;

  @override
  Widget build(BuildContext context) {
    final h = height ?? width * 2 / 3;
    final scheme = Theme.of(context).colorScheme;
    final optimized = ImagePerformance.optimized.value;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final physicalWidth = width.isFinite ? (width * dpr).round() : 0;
    final src = optimized ? ImagePerformance.flagUrlFor(url, physicalWidth) : url;

    final placeholder = Container(
      width: width,
      height: h,
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(Icons.flag_outlined, size: h * 0.5, color: scheme.outline),
    );

    final Widget image = placeholderOnly
        ? placeholder
        : kIsWeb
        ? Image.network(
            src,
            width: width,
            height: h,
            fit: fit,
            semanticLabel: semanticLabel,
            webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
            errorBuilder: (_, _, _) => placeholder,
          )
        : CachedNetworkImage(
            imageUrl: src,
            width: width,
            height: h,
            fit: fit,
            // Декодируем ровно под размер на экране.
            memCacheWidth: optimized && physicalWidth > 0 ? physicalWidth : null,
            fadeInDuration: optimized ? const Duration(milliseconds: 150) : const Duration(milliseconds: 500),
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
