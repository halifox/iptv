import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class ChannelPlayer extends HookWidget {
  const ChannelPlayer({
    required this.channel,
    required this.onNextChannel,
    required this.onPreviousChannel,
    super.key,
  });

  final IptvChannel channel;
  final VoidCallback onNextChannel;
  final VoidCallback onPreviousChannel;

  @override
  Widget build(BuildContext context) {
    final player = useMemoized(Player.new);
    final controller = useMemoized(() => VideoController(player), [player]);
    final focusNode = useFocusNode();
    final showChannelHint = useState(true);
    final bufferingSnapshot = useStream(
      player.stream.buffering,
      initialData: player.state.buffering,
    );
    final buffering = bufferingSnapshot.data ?? false;
    final sourceUrl = channel.url;

    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((duration) {
        if (context.mounted) {
          focusNode.requestFocus();
        }
      });
      final timer = Timer(const Duration(seconds: 2), () {
        if (context.mounted) {
          showChannelHint.value = false;
        }
      });
      return timer.cancel;
    }, [focusNode]);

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

    void handleKeyEvent({required KeyEvent event}) {
      if (event is! KeyDownEvent) {
        return;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        onPreviousChannel();
      } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        onNextChannel();
      }
    }

    return KeyboardListener(
      focusNode: focusNode,
      autofocus: true,
      onKeyEvent: (event) => handleKeyEvent(event: event),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity < -180) {
            onNextChannel();
          } else if (velocity > 180) {
            onPreviousChannel();
          }
        },
        child: ColoredBox(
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
        ),
      ),
    );
  }
}
