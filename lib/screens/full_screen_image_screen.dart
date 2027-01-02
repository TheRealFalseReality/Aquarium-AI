import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../utils/storage_image_utils.dart';
import '../widgets/adaptive_navigation_shell.dart';

class FullScreenImageScreen extends StatefulWidget {
  final String imageUrl;

  /// Optional hero tag — pass the same tag on the source image widget to get
  /// a smooth shared-element transition.
  final Object? heroTag;

  const FullScreenImageScreen({
    super.key,
    required this.imageUrl,
    this.heroTag,
  });

  @override
  State<FullScreenImageScreen> createState() => _FullScreenImageScreenState();
}

class _FullScreenImageScreenState extends State<FullScreenImageScreen> {
  late final Future<String> _resolvedUrl;

  @override
  void initState() {
    super.initState();
    _resolvedUrl = resolveResizedStorageUrl(widget.imageUrl);
    // Immersive mode is only meaningful on Android/iOS.
    if (!kIsWeb) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
    }
  }

  @override
  void dispose() {
    if (!kIsWeb) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget image = FutureBuilder<String>(
      future: _resolvedUrl,
      builder: (_, snap) {
        if (!snap.hasData) {
          // Show a placeholder while the URL is being resolved.
          return const Center(child: CircularProgressIndicator());
        }
        return InteractiveViewer(
          minScale: 0.5,
          maxScale: 5,
          child: CachedNetworkImage(
            imageUrl: snap.data!,
            fit: BoxFit.contain,
            placeholder: (_, _) =>
                const Center(child: CircularProgressIndicator()),
            errorWidget: (_, _, _) => const Center(
              child: Icon(Icons.broken_image, color: Colors.white54, size: 64),
            ),
          ),
        );
      },
    );

    if (widget.heroTag != null) {
      image = Hero(tag: widget.heroTag!, child: image);
    }

    return Scaffold(
      bottomNavigationBar: navigationClearanceBar(context),
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Center(child: image),
      ),
    );
  }
}
