import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class ChannelPlayer extends HookWidget {
  const ChannelPlayer({
    required this.channel,
    super.key,
  });

  final IptvChannel channel;

  @override
  Widget build(BuildContext context) {
    final player = useMemoized(Player.new);
    final controller = useMemoized(() => VideoController(player), [player]);
    final showChannelHint = useState(true);
    final bufferingSnapshot = useStream(
      player.stream.buffering,
      initialData: player.state.buffering,
    );
    final buffering = bufferingSnapshot.data ?? false;
    final sourceUrl = channel.url;

    useEffect(() {
      final timer = Timer(const Duration(seconds: 2), () {
        if (context.mounted) {
          showChannelHint.value = false;
        }
      });
      return timer.cancel;
    }, const []);

    useEffect(() {
      final subscription = player.stream.error.listen((message) {
        debugPrint('ChannelPlayer [${channel.name}] media_kit: $message');
      });
      unawaited(
        player.open(Media(sourceUrl), play: true).catchError((Object error) {
          debugPrint('ChannelPlayer [${channel.name}] open: $error');
        }),
      );
      return () {
        unawaited(subscription.cancel());
        unawaited(player.dispose());
      };
    }, [player, sourceUrl]);

    return ColoredBox(
      color: CupertinoColors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Video(
            controller: controller,
            controls: NoVideoControls,
            fit: BoxFit.contain,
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
          if (showChannelHint.value)
            Positioned(
              left: 24,
              top: 24,
              child: GlassContainer(
                useOwnLayer: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Text(
                  channel.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
