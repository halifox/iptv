import 'package:flutter/cupertino.dart';
import 'package:iptv/features/player/presentation/player_video_settings.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit_video/media_kit_video.dart';

class VideoPlaybackSurface extends StatelessWidget {
  const VideoPlaybackSurface({
    required this.controller,
    required this.fit,
    required this.buffering,
    required this.colorSettings,
    super.key,
  });

  final VideoController controller;
  final BoxFit fit;
  final bool buffering;
  final VideoColorSettings colorSettings;

  @override
  Widget build(BuildContext context) {
    final video = Video(
      controller: controller,
      controls: NoVideoControls,
      fit: fit,
      fill: CupertinoColors.black,
      pauseUponEnteringBackgroundMode: true,
      resumeUponEnteringForegroundMode: true,
    );
    return ColoredBox(
      color: CupertinoColors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (colorSettings.isDefault)
            video
          else
            ColorFiltered(
              colorFilter: ColorFilter.matrix(colorSettings.matrix),
              child: video,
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
