import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

enum PlayerControlPanel { channels, settings }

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
    final showChannelHint = useState(true);
    final controlsVisible = useState(false);
    final activePanel = useState<PlayerControlPanel?>(null);
    final videoFit = useState(BoxFit.contain);
    final controlsTimer = useRef<Timer?>(null);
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

    void hideControls() {
      controlsTimer.value?.cancel();
      activePanel.value = null;
      controlsVisible.value = false;
    }

    void showControls({bool keepVisible = false}) {
      controlsTimer.value?.cancel();
      showChannelHint.value = false;
      controlsVisible.value = true;
      if (!keepVisible) {
        controlsTimer.value = Timer(const Duration(seconds: 6), () {
          if (context.mounted) {
            hideControls();
          }
        });
      }
    }

    void showPanel({required PlayerControlPanel panel}) {
      showControls(keepVisible: true);
      activePanel.value = activePanel.value == panel ? null : panel;
      if (activePanel.value == null) {
        showControls();
      }
    }

    useEffect(() {
      final timer = Timer(const Duration(seconds: 2), () {
        if (context.mounted) {
          showChannelHint.value = false;
        }
      });
      return timer.cancel;
    }, const []);

    useEffect(() {
      return () {
        controlsTimer.value?.cancel();
      };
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
            fit: videoFit.value,
            fill: CupertinoColors.black,
            pauseUponEnteringBackgroundMode: true,
            resumeUponEnteringForegroundMode: true,
          ),
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: controlsVisible.value ? hideControls : showControls,
            ),
          ),
          if (buffering)
            const Center(
              child: GlassProgressIndicator.circular(
                useOwnLayer: true,
                size: 32,
                strokeWidth: 3,
              ),
            ),
          if (showChannelHint.value && !controlsVisible.value)
            Positioned(
              left: 24,
              top: 24,
              child: ChannelIdentity(
                channel: channel,
                channelIndex: channelIndex,
              ),
            ),
          if (controlsVisible.value) ...[
            Positioned(
              left: 24,
              right: 24,
              top: 24,
              child: Row(
                children: [
                  ChannelIdentity(
                    channel: channel,
                    channelIndex: channelIndex,
                  ),
                  const Spacer(),
                  GlassButton.custom(
                    useOwnLayer: true,
                    width: 88,
                    height: 44,
                    onTap: () => unawaited(SystemNavigator.pop()),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(CupertinoIcons.xmark, size: 17),
                        SizedBox(width: 6),
                        Text('退出'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 24,
              child: GlassContainer(
                useOwnLayer: true,
                height: 76,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    GlassIconButton(
                      useOwnLayer: true,
                      icon: const Icon(CupertinoIcons.backward_end_fill),
                      onPressed: onPreviousChannel,
                    ),
                    const SizedBox(width: 8),
                    GlassIconButton(
                      useOwnLayer: true,
                      size: 54,
                      icon: Icon(
                        playing
                            ? CupertinoIcons.pause_fill
                            : CupertinoIcons.play_fill,
                      ),
                      onPressed: () {
                        showControls();
                        unawaited(player.playOrPause());
                      },
                    ),
                    const SizedBox(width: 8),
                    GlassIconButton(
                      useOwnLayer: true,
                      icon: const Icon(CupertinoIcons.forward_end_fill),
                      onPressed: onNextChannel,
                    ),
                    const SizedBox(width: 22),
                    Icon(
                      volume == 0
                          ? CupertinoIcons.speaker_slash_fill
                          : CupertinoIcons.speaker_2_fill,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 190,
                      child: GlassSlider(
                        useOwnLayer: true,
                        value: volume.clamp(0, 100).toDouble(),
                        min: 0,
                        max: 100,
                        onChangeStart: (value) =>
                            showControls(keepVisible: true),
                        onChanged: (value) =>
                            unawaited(player.setVolume(value)),
                        onChangeEnd: (value) => showControls(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 42,
                      child: Text(
                        '${volume.round()}%',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const Spacer(),
                    GlassIconButton(
                      useOwnLayer: true,
                      icon: const Icon(CupertinoIcons.list_bullet),
                      onPressed: () =>
                          showPanel(panel: PlayerControlPanel.channels),
                    ),
                    const SizedBox(width: 8),
                    GlassIconButton(
                      useOwnLayer: true,
                      icon: const Icon(CupertinoIcons.settings),
                      onPressed: () =>
                          showPanel(panel: PlayerControlPanel.settings),
                    ),
                  ],
                ),
              ),
            ),
            if (activePanel.value == PlayerControlPanel.channels)
              Positioned(
                right: 24,
                top: 88,
                bottom: 112,
                child: ChannelListPanel(
                  channels: channels,
                  channelIndex: channelIndex,
                  onSelected: onChannelSelected,
                ),
              ),
            if (activePanel.value == PlayerControlPanel.settings)
              Positioned(
                right: 24,
                bottom: 112,
                child: PlayerSettingsPanel(
                  videoFit: videoFit.value,
                  onVideoFitChanged: (value) => videoFit.value = value,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class ChannelIdentity extends StatelessWidget {
  const ChannelIdentity({
    required this.channel,
    required this.channelIndex,
    super.key,
  });

  final IptvChannel channel;
  final int channelIndex;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      useOwnLayer: true,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ChannelLogo(channel: channel),
          const SizedBox(width: 10),
          Text(
            '${channelIndex + 1}',
            style: const TextStyle(
              color: CupertinoColors.systemGrey2,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Text(
              channel.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class ChannelLogo extends StatelessWidget {
  const ChannelLogo({required this.channel, this.size = 38, super.key});

  final IptvChannel channel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: const Color(0xFF202630),
      child: Text(
        String.fromCharCodes(channel.name.runes.take(2)),
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: CachedNetworkImage(
        imageUrl: channel.logoUrl,
        width: size,
        height: size,
        fit: BoxFit.contain,
        placeholder: (context, url) => fallback,
        errorWidget: (context, url, error) => fallback,
      ),
    );
  }
}

class ChannelListPanel extends StatelessWidget {
  const ChannelListPanel({
    required this.channels,
    required this.channelIndex,
    required this.onSelected,
    super.key,
  });

  final List<IptvChannel> channels;
  final int channelIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      useOwnLayer: true,
      width: 360,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(10, 6, 10, 10),
            child: Text(
              '频道列表',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ColoredBox(
                color: const Color(0xB30A0D12),
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: channels.length,
                  itemBuilder: (context, index) {
                    final item = channels[index];
                    final selected = index == channelIndex;
                    return CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      color: selected
                          ? const Color(0x334FC3F7)
                          : const Color(0x00000000),
                      onPressed: () => onSelected(index),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 34,
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: CupertinoColors.systemGrey2,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          ChannelLogo(channel: item, size: 32),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: CupertinoColors.white,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PlayerSettingsPanel extends StatelessWidget {
  const PlayerSettingsPanel({
    required this.videoFit,
    required this.onVideoFitChanged,
    super.key,
  });

  final BoxFit videoFit;
  final ValueChanged<BoxFit> onVideoFitChanged;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      useOwnLayer: true,
      width: 300,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '播放设置',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          const Text(
            '画面比例',
            style: TextStyle(color: CupertinoColors.systemGrey2, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GlassButton.custom(
                  useOwnLayer: true,
                  height: 42,
                  onTap: () => onVideoFitChanged(BoxFit.contain),
                  child: Text(videoFit == BoxFit.contain ? '✓ 适应' : '适应'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GlassButton.custom(
                  useOwnLayer: true,
                  height: 42,
                  onTap: () => onVideoFitChanged(BoxFit.cover),
                  child: Text(videoFit == BoxFit.cover ? '✓ 填充' : '填充'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
