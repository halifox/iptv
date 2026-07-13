import 'dart:async';

import 'package:flutter/cupertino.dart';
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
    final playbackError = useState<String?>(null);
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
        if (context.mounted) {
          playbackError.value = message;
        }
      });
      unawaited(
        player.open(Media(sourceUrl), play: true).catchError((Object error) {
          if (context.mounted) {
            playbackError.value = error.toString();
          }
        }),
      );
      return () {
        unawaited(subscription.cancel());
        unawaited(player.dispose());
      };
    }, [player, sourceUrl]);

    void retryPlayback() {
      playbackError.value = null;
      unawaited(
        player.open(Media(sourceUrl), play: true).catchError((Object error) {
          if (context.mounted) {
            playbackError.value = error.toString();
          }
        }),
      );
    }

    void handleKeyEvent({required KeyEvent event}) {
      if (event is! KeyDownEvent) {
        return;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        onPreviousChannel();
      } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        onNextChannel();
      } else if (event.logicalKey == LogicalKeyboardKey.enter ||
          event.logicalKey == LogicalKeyboardKey.select) {
        if (playbackError.value != null) {
          retryPlayback();
        }
      }
    }

    return KeyboardListener(
      focusNode: focusNode,
      autofocus: true,
      onKeyEvent: (event) => handleKeyEvent(event: event),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: playbackError.value == null ? null : retryPlayback,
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
              if (buffering && playbackError.value == null)
                const Center(child: CupertinoActivityIndicator(radius: 16)),
              if (showChannelHint.value && playbackError.value == null)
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
              if (playbackError.value != null)
                Center(
                  child: GlassContainer(
                    useOwnLayer: true,
                    width: 380,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          CupertinoIcons.exclamationmark_triangle_fill,
                          color: CupertinoColors.systemOrange,
                          size: 28,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${channel.name} 播放失败',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          '点击重试，或上下滑动切换频道',
                          style: TextStyle(
                            color: CupertinoColors.systemGrey2,
                            fontSize: 12,
                          ),
                        ),
                      ],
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
