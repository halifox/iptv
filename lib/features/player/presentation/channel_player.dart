import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:iptv/features/player/presentation/player_controls_overlay.dart';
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
    final player = useMemoized(Player.new);
    final controller = useMemoized(() => VideoController(player), [player]);
    final videoFit = useState(BoxFit.contain);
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
    final playing = playingSnapshot.data ?? false;
    final volume = volumeSnapshot.data ?? 100;
    final buffering = bufferingSnapshot.data ?? false;
    final sourceUrl = channel.url;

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
        player.open(Media(sourceUrl), play: true).catchError((Object error) {
          debugPrint('ChannelPlayer [${channel.name}] open: $error');
        }),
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
        ),
        PlayerControlsOverlay(
          channel: channel,
          channels: channels,
          channelIndex: channelIndex,
          playing: playing,
          volume: volume,
          videoFit: videoFit.value,
          onPreviousChannel: onPreviousChannel,
          onNextChannel: onNextChannel,
          onChannelSelected: onChannelSelected,
          onTogglePlayback: () => unawaited(player.playOrPause()),
          onVolumeChanged: (value) => unawaited(player.setVolume(value)),
          onVideoFitChanged: (value) => videoFit.value = value,
          onExit: () => unawaited(SystemNavigator.pop()),
        ),
      ],
    );
  }
}
