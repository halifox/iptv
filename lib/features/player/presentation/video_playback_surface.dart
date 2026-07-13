import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit_video/media_kit_video.dart';

class VideoPlaybackSurface extends StatelessWidget {
  const VideoPlaybackSurface({
    required this.controller,
    required this.fit,
    required this.buffering,
    super.key,
  });

  final VideoController controller;
  final BoxFit fit;
  final bool buffering;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: CupertinoColors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Video(
            controller: controller,
            controls: NoVideoControls,
            fit: fit,
            fill: CupertinoColors.black,
            pauseUponEnteringBackgroundMode: true,
            resumeUponEnteringForegroundMode: true,
          ),
          if (buffering)
            const Center(
              child: GlassProgressIndicator.circular(
                useOwnLayer: true,
                size: 32,
                strokeWidth: 3,
              ),
            ),
        ],
      ),
    );
  }
}
