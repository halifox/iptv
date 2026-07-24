import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/channels/application/channel_providers.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:iptv/features/player/application/player_session_provider.dart';
import 'package:iptv/features/player/domain/player_settings.dart';
import 'package:iptv/features/player/presentation/player_controls_overlay.dart';
import 'package:iptv/features/player/presentation/video_playback_surface.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class ChannelPlayer extends HookConsumerWidget {
  const ChannelPlayer({required this.channels, super.key});

  final List<IptvChannel> channels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(playbackPreferencesProvider);
    final channelIndex = preferences.channelIndex
        .clamp(0, channels.length - 1)
        .toInt();
    final channel = channels[channelIndex];
    final decodeMode = ref.watch(
      playerSessionProvider.select((value) => value.decodeMode),
    );
    final player = useMemoized(Player.new, [decodeMode]);
    final controller = useMemoized(
      () => VideoController(
        player,
        configuration: VideoControllerConfiguration(
          enableHardwareAcceleration: decodeMode == PlayerDecodeMode.automatic,
          hwdec: decodeMode == PlayerDecodeMode.software ? 'no' : null,
        ),
      ),
      [player],
    );
    final sourceUrl = channel.url;

    Future<void> openCurrentSource({
      required Player activePlayer,
      required String url,
    }) async {
      try {
        await activePlayer.open(Media(url), play: true);
        final volume = ref.read(playerSessionProvider).volume;
        await activePlayer.setVolume(volume);
      } catch (error) {
        debugPrint('ChannelPlayer [${channel.name}] open: $error');
      }
    }

    useEffect(() {
      final notifier = ref.read(playerSessionProvider.notifier);
      var canceled = false;
      unawaited(
        Future<void>(() {
          if (!canceled) {
            notifier.attach(player: player);
          }
        }),
      );
      final subscription = player.stream.error.listen((message) {
        debugPrint('ChannelPlayer media_kit: $message');
      });
      return () {
        canceled = true;
        notifier.detach(player: player);
        unawaited(subscription.cancel());
        unawaited(player.dispose());
      };
    }, [player]);

    useEffect(() {
      unawaited(openCurrentSource(activePlayer: player, url: sourceUrl));
      return null;
    }, [player, sourceUrl]);

    return Stack(
      fit: StackFit.expand,
      children: [
        VideoPlaybackSurface(controller: controller),
        const PlayerControlsOverlay(),
      ],
    );
  }
}
