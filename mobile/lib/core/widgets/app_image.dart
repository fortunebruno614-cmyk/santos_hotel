import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/app_providers.dart';
import '../config/content.dart';

class AppImage extends ConsumerWidget {
  const AppImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 0,
    this.alignment = Alignment.center,
  });

  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  final Alignment alignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = ref.watch(baseUrlProvider);
    final normalised = base.endsWith('/')
        ? base.substring(0, base.length - 1)
        : base;
    final url = path.startsWith('http') ? path : '$normalised$path';
    final image = path.isEmpty
        ? Image.asset(
            AppContent.assetRoomImage,
            width: width,
            height: height,
            fit: fit,
            alignment: alignment,
          )
        : CachedNetworkImage(
            imageUrl: url,
            width: width,
            height: height,
            fit: fit,
            alignment: alignment,
            fadeInDuration: const Duration(milliseconds: 260),
            placeholder: (context, _) => Container(
              width: width,
              height: height,
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            errorWidget: (context, _, _) => Image.asset(
              AppContent.assetRoomImage,
              width: width,
              height: height,
              fit: fit,
              alignment: alignment,
            ),
          );

    if (radius <= 0) return image;
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: image);
  }
}
