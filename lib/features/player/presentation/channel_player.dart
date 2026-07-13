import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:iptv/features/player/presentation/player_controls_overlay.dart';
import 'package:iptv/features/player/presentation/player_video_settings.dart';
import 'package:iptv/features/player/presentation/video_playback_surface.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class ChannelPlayer extends HookWidget {
  const ChannelPlayer({
    required this.channel,
    required this.channels,
    required this.channelIndex,
    required this.onPreviousChannel,
    required this.onNextChannel,
    required this.onChannelSelected,
    super.key,
  });

  final IptvChannel channel;
  final List<IptvChannel> channels;
  final int channelIndex;
  final VoidCallback onPreviousChannel;
  final VoidCallback onNextChannel;
  final ValueChanged<int> onChannelSelected;

  @override
  Widget build(BuildContext context) {
    final videoFit = useState(BoxFit.contain);
    final decodeMode = useState(PlayerDecodeMode.automatic);
    final colorSettings = useState(const VideoColorSettings());
    final preferredVolume = useRef(100.0);
    final player = useMemoized(Player.new, [decodeMode.value]);
    final controller = useMemoized(
      () => VideoController(
        player,
        configuration: VideoControllerConfiguration(
          enableHardwareAcceleration:
              decodeMode.value == PlayerDecodeMode.automatic,
          hwdec: decodeMode.value == PlayerDecodeMode.software ? 'no' : null,
        ),
      ),
      [player],
    );
    final playingSnapshot = useStream(
      player.stream.playing,
      initialData: player.state.playing,
    );
    final volumeSnapshot = useStream(
      player.stream.volume,
      initialData: player.state.volume,
    );
    final bufferingSnapshot = useStream(
      player.stream.buffering,
      initialData: player.state.buffering,
    );
    final tracksSnapshot = useStream(
      player.stream.tracks,
      initialData: player.state.tracks,
    );
    final trackSnapshot = useStream(
      player.stream.track,
      initialData: player.state.track,
    );
    final playing = playingSnapshot.data ?? false;
    final volume = volumeSnapshot.data ?? 100;
    final buffering = bufferingSnapshot.data ?? false;
    final tracks = tracksSnapshot.data ?? const Tracks();
    final track = trackSnapshot.data ?? const Track();
    final sourceUrl = channel.url;

    Future<void> openCurrentSource({
      required Player activePlayer,
      required String url,
    }) async {
      try {
        await activePlayer.open(Media(url), play: true);
        await activePlayer.setVolume(preferredVolume.value);
      } catch (error) {
        debugPrint('ChannelPlayer [${channel.name}] open: $error');
      }
    }

    useEffect(() {
      final subscription = player.stream.error.listen((message) {
        debugPrint('ChannelPlayer media_kit: $message');
      });
      return () {
        unawaited(subscription.cancel());
        unawaited(player.dispose());
      };
    }, [player]);

    useEffect(() {
      unawaited(
        openCurrentSource(activePlayer: player, url: sourceUrl),
      );
      return null;
    }, [player, sourceUrl]);

    return Stack(
      fit: StackFit.expand,
      children: [
        VideoPlaybackSurface(
          controller: controller,
          fit: videoFit.value,
          buffering: buffering,
          colorSettings: colorSettings.value,
        ),
        PlayerControlsOverlay(
          channel: channel,
          channels: channels,
          channelIndex: channelIndex,
          playing: playing,
          volume: volume,
          videoFit: videoFit.value,
          decodeMode: decodeMode.value,
          decodeModeSupported: !kIsWeb,
          colorSettings: colorSettings.value,
          tracks: tracks,
          track: track,
          onPreviousChannel: onPreviousChannel,
          onNextChannel: onNextChannel,
          onChannelSelected: onChannelSelected,
          onTogglePlayback: () => unawaited(player.playOrPause()),
          onVolumeChanged: (value) {
            preferredVolume.value = value;
            unawaited(player.setVolume(value));
          },
          onVideoFitChanged: (value) => videoFit.value = value,
          onDecodeModeChanged: (value) => decodeMode.value = value,
          onColorSettingsChanged: (value) => colorSettings.value = value,
          onVideoTrackChanged: (value) =>
              unawaited(player.setVideoTrack(value)),
          onAudioTrackChanged: (value) =>
              unawaited(player.setAudioTrack(value)),
          onExit: () => unawaited(SystemNavigator.pop()),
        ),
      ],
    );
  }
}
