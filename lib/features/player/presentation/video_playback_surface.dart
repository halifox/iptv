import 'package:flutter/cupertino.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/player/application/player_session_provider.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit_video/media_kit_video.dart';

class VideoPlaybackSurface extends ConsumerWidget {
  const VideoPlaybackSurface({
    required this.controller,
    super.key,
  });

  final VideoController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final videoState = ref.watch(
      playerSessionProvider.select(
        (value) => (
          fit: value.videoFit,
          buffering: value.buffering,
          colorSettings: value.colorSettings,
        ),
      ),
    );
    final colorSettings = videoState.colorSettings;
    final video = Video(
      controller: controller,
      controls: NoVideoControls,
      fit: videoState.fit,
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
          if (videoState.buffering)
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
