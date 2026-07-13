import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class ChannelPlayer extends HookWidget {
  const ChannelPlayer({
    required this.channel,
    required this.source,
    required this.sidebarVisible,
    required this.isFavorite,
    required this.onSidebarToggle,
    required this.onFavoritePressed,
    required this.onSourceSelected,
    super.key,
  });

  final IptvChannel channel;
  final IptvSource source;
  final bool sidebarVisible;
  final bool isFavorite;
  final VoidCallback onSidebarToggle;
  final VoidCallback onFavoritePressed;
  final ValueChanged<IptvSource> onSourceSelected;

  @override
  Widget build(BuildContext context) {
    final player = useMemoized(Player.new);
    final controller = useMemoized(() => VideoController(player), [player]);
    final playbackError = useState<String?>(null);
    final playingSnapshot = useStream(
      player.stream.playing,
      initialData: player.state.playing,
    );
    final bufferingSnapshot = useStream(
      player.stream.buffering,
      initialData: player.state.buffering,
    );
    final playing = playingSnapshot.data ?? false;
    final buffering = bufferingSnapshot.data ?? false;

    useEffect(() {
      return () {
        unawaited(player.dispose());
      };
    }, [player]);

    useEffect(() {
      final subscription = player.stream.error.listen((message) {
        if (context.mounted) {
          playbackError.value = message;
        }
      });
      return () {
        unawaited(subscription.cancel());
      };
    }, [player]);

    useEffect(() {
      unawaited(
        player.open(Media(source.url), play: true).catchError((Object error) {
          if (context.mounted) {
            playbackError.value = error.toString();
          }
        }),
      );
      return null;
    }, [player, source.url]);

    void retryPlayback() {
      playbackError.value = null;
      unawaited(
        player.open(Media(source.url), play: true).catchError((Object error) {
          if (context.mounted) {
            playbackError.value = error.toString();
          }
        }),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: DecoratedBox(
        decoration: const BoxDecoration(color: CupertinoColors.black),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Video(
              controller: controller,
              controls: NoVideoControls,
              fit: BoxFit.contain,
              fill: CupertinoColors.black,
            ),
            Positioned(
              left: 14,
              right: 14,
              top: 14,
              child: Row(
                children: [
                  GlassButton(
                    width: 46,
                    height: 46,
                    useOwnLayer: true,
                    label: sidebarVisible ? '隐藏频道列表' : '显示频道列表',
                    icon: Icon(
                      sidebarVisible
                          ? CupertinoIcons.sidebar_left
                          : CupertinoIcons.sidebar_right,
                    ),
                    onTap: onSidebarToggle,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: GlassContainer(
                        useOwnLayer: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                channel.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Text(
                              source.label,
                              style: const TextStyle(
                                color: CupertinoColors.systemGrey2,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GlassButton(
                    width: 46,
                    height: 46,
                    useOwnLayer: true,
                    label: isFavorite ? '取消收藏' : '收藏频道',
                    icon: Icon(
                      isFavorite ? CupertinoIcons.star_fill : CupertinoIcons.star,
                      color: isFavorite
                          ? CupertinoColors.systemYellow
                          : CupertinoColors.white,
                    ),
                    onTap: onFavoritePressed,
                  ),
                ],
              ),
            ),
            if (buffering && playbackError.value == null)
              const Center(child: CupertinoActivityIndicator(radius: 16)),
            if (playbackError.value != null)
              Center(
                child: GlassContainer(
                  useOwnLayer: true,
                  width: 380,
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.exclamationmark_triangle_fill,
                        color: CupertinoColors.systemOrange,
                        size: 30,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        '当前线路无法播放',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        playbackError.value!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: CupertinoColors.systemGrey2,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 14),
                      GlassButton.custom(
                        useOwnLayer: true,
                        width: 110,
                        height: 42,
                        label: '重试播放',
                        onTap: retryPlayback,
                        child: const Text('重试'),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final selectorWidth = (constraints.maxWidth - 80)
                      .clamp(120.0, 420.0)
                      .toDouble();
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      GlassButton(
                        width: 52,
                        height: 52,
                        useOwnLayer: true,
                        label: playing ? '暂停' : '播放',
                        icon: Icon(
                          playing
                              ? CupertinoIcons.pause_fill
                              : CupertinoIcons.play_fill,
                        ),
                        onTap: () => unawaited(player.playOrPause()),
                      ),
                      const Spacer(),
                      if (channel.sources.length > 1)
                        GlassContainer(
                          useOwnLayer: true,
                          width: selectorWidth,
                          height: 50,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: channel.sources.length,
                            itemBuilder: (context, index) {
                              final item = channel.sources[index];
                              return Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: SourceButton(
                                  source: item,
                                  selected: item.url == source.url,
                                  onTap: () => onSourceSelected(item),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SourceButton extends StatelessWidget {
  const SourceButton({
    required this.source,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final IptvSource source;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      minimumSize: Size.zero,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      borderRadius: BorderRadius.circular(16),
      color: selected
          ? CupertinoTheme.of(context).primaryColor
          : const Color(0x0010141C),
      onPressed: onTap,
      child: Text(
        source.label,
        style: TextStyle(
          color: selected ? CupertinoColors.black : CupertinoColors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
