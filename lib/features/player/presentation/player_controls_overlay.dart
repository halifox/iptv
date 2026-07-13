import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

enum PlayerOverlayState { channelHint, hidden, controls, channels, settings }

class PlayerControlsOverlay extends HookWidget {
  const PlayerControlsOverlay({
    required this.channel,
    required this.channels,
    required this.channelIndex,
    required this.playing,
    required this.volume,
    required this.videoFit,
    required this.onPreviousChannel,
    required this.onNextChannel,
    required this.onChannelSelected,
    required this.onTogglePlayback,
    required this.onVolumeChanged,
    required this.onVideoFitChanged,
    required this.onExit,
    super.key,
  });

  final IptvChannel channel;
  final List<IptvChannel> channels;
  final int channelIndex;
  final bool playing;
  final double volume;
  final BoxFit videoFit;
  final VoidCallback onPreviousChannel;
  final VoidCallback onNextChannel;
  final ValueChanged<int> onChannelSelected;
  final VoidCallback onTogglePlayback;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<BoxFit> onVideoFitChanged;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final overlayState = useState(PlayerOverlayState.channelHint);
    final controlsTimer = useRef<Timer?>(null);

    void hideControls() {
      controlsTimer.value?.cancel();
      overlayState.value = PlayerOverlayState.hidden;
    }

    void showControls({bool keepVisible = false}) {
      controlsTimer.value?.cancel();
      overlayState.value = PlayerOverlayState.controls;
      if (!keepVisible) {
        controlsTimer.value = Timer(const Duration(seconds: 60), () {
          if (context.mounted) {
            hideControls();
          }
        });
      }
    }

    void openPanel({required PlayerOverlayState panel}) {
      controlsTimer.value?.cancel();
      overlayState.value = panel;
    }

    void handleBackgroundTap() {
      switch (overlayState.value) {
        case PlayerOverlayState.channels:
        case PlayerOverlayState.settings:
          showControls();
          return;
        case PlayerOverlayState.controls:
          hideControls();
          return;
        case PlayerOverlayState.channelHint:
        case PlayerOverlayState.hidden:
          showControls();
          return;
      }
    }

    useEffect(() {
      final timer = Timer(const Duration(seconds: 2), () {
        if (context.mounted &&
            overlayState.value == PlayerOverlayState.channelHint) {
          overlayState.value = PlayerOverlayState.hidden;
        }
      });
      return timer.cancel;
    }, const []);

    useEffect(() {
      return () {
        controlsTimer.value?.cancel();
      };
    }, const []);

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: handleBackgroundTap,
        ),
        ...switch (overlayState.value) {
          PlayerOverlayState.channelHint => [
            Positioned(
              left: 24,
              top: 24,
              child: ChannelIdentity(
                channel: channel,
                channelIndex: channelIndex,
              ),
            ),
          ],
          PlayerOverlayState.hidden => const [],
          PlayerOverlayState.controls => [
            Positioned(
              left: 24,
              top: 24,
              child: ChannelIdentity(
                channel: channel,
                channelIndex: channelIndex,
              ),
            ),
            Positioned(
              right: 24,
              top: 24,
              child: GlassIconButton(
                icon: const Icon(CupertinoIcons.xmark),
                onPressed: onExit,
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 16,
              child: GlassContainer(
                useOwnLayer: true,
                shape: const LiquidRoundedSuperellipse(borderRadius: 44),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  spacing: 8,
                  children: [
                    GlassIconButton(
                      useOwnLayer: true,
                      icon: const Icon(CupertinoIcons.backward_end),
                      onPressed: onPreviousChannel,
                    ),
                    GlassIconButton(
                      useOwnLayer: true,
                      icon: Icon(
                        playing ? CupertinoIcons.pause : CupertinoIcons.play,
                      ),
                      onPressed: () {
                        showControls();
                        onTogglePlayback();
                      },
                    ),
                    GlassIconButton(
                      useOwnLayer: true,
                      icon: const Icon(CupertinoIcons.forward_end),
                      onPressed: onNextChannel,
                    ),
                    GlassContainer(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: const LiquidRoundedSuperellipse(borderRadius: 44),
                      child: Row(
                        spacing: 8,
                        children: [
                          GestureDetector(
                            onTap: () {},
                            child: Icon(
                              volume == 0
                                  ? CupertinoIcons.speaker_slash
                                  : CupertinoIcons.speaker_2,
                              color: CupertinoColors.white,
                              size: 20,
                            ),
                          ),
                          SizedBox(
                            width: 190,
                            child: GlassSlider(
                              useOwnLayer: true,
                              value: volume.clamp(0, 100).toDouble(),
                              min: 0,
                              max: 100,
                              onChangeStart: (value) =>
                                  showControls(keepVisible: true),
                              onChanged: onVolumeChanged,
                              onChangeEnd: (value) => showControls(),
                            ),
                          ),
                          SizedBox(
                            width: 42,
                            child: Text(
                              '${volume.round()}%',
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),
                    GlassIconButton(
                      useOwnLayer: true,
                      icon: const Icon(CupertinoIcons.list_bullet),
                      onPressed: () =>
                          openPanel(panel: PlayerOverlayState.channels),
                    ),
                    GlassIconButton(
                      useOwnLayer: true,
                      icon: const Icon(CupertinoIcons.settings),
                      onPressed: () =>
                          openPanel(panel: PlayerOverlayState.settings),
                    ),
                  ],
                ),
              ),
            ),
          ],
          PlayerOverlayState.channels => [
            Positioned(
              top: 16,
              right: 16,
              bottom: 16,
              child: ChannelListPanel(
                channels: channels,
                channelIndex: channelIndex,
                onSelected: onChannelSelected,
              ),
            ),
          ],
          PlayerOverlayState.settings => [
            Positioned(
              top: 16,
              right: 16,
              bottom: 16,
              child: PlayerSettingsPanel(
                videoFit: videoFit,
                onVideoFitChanged: onVideoFitChanged,
              ),
            ),
          ],
        },
      ],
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
      height: 44,
      padding: .symmetric(horizontal: 16),
      quality: .premium,
      alignment: .center,
      shape: const LiquidRoundedSuperellipse(borderRadius: 44),
      child: Text(
        "${(channelIndex + 1).toString().padLeft(3, '0')} ${channel.name}",
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class ChannelListPanel extends HookWidget {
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
    const tileHeight = 48.0;
    const indicatorInset = 2.0;
    final initialScrollOffset = (channelIndex * tileHeight - tileHeight * 2)
        .clamp(0.0, double.infinity)
        .toDouble();
    final scrollController = useScrollController(
      initialScrollOffset: initialScrollOffset,
    );
    final hasSelection = channelIndex >= 0 && channelIndex < channels.length;
    final labelColor =
        CupertinoTheme.of(context).textTheme.textStyle.color ??
        CupertinoColors.label;

    return GlassContainer(
      useOwnLayer: true,
      width: 200,
      quality: .minimal,
      shape: const LiquidRoundedSuperellipse(borderRadius: 26),
      child: ShaderMask(
        shaderCallback: (Rect bounds) {
          return const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              CupertinoColors.transparent,
              CupertinoColors.black,
              CupertinoColors.black,
              CupertinoColors.transparent,
            ],
            stops: [0.0, 0.1, 0.9, 1.0],
          ).createShader(bounds);
        },
        blendMode: BlendMode.dstIn,
        child: Stack(
          children: [
            if (hasSelection)
              TweenAnimationBuilder<double>(
                tween: Tween<double>(
                  begin: channelIndex.toDouble(),
                  end: channelIndex.toDouble(),
                ),
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutBack,
                child: GlassContainer(
                  useOwnLayer: true,
                  quality: .premium,
                  height: tileHeight - indicatorInset * 2,
                  allowElevation: true,
                  glowIntensity: 0.7,
                  shape: const LiquidRoundedSuperellipse(borderRadius: 14),
                  settings: const LiquidGlassSettings(
                    glassColor: Color(0x42FFFFFF),
                    thickness: 34,
                    blur: 7,
                    chromaticAberration: 0.16,
                    lightIntensity: 1,
                    ambientStrength: 0.18,
                    ambientRim: 0.32,
                    saturation: 1.8,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0x14FFFFFF),
                      border: Border.all(
                        color: const Color(0x70FFFFFF),
                        width: 1,
                      ),
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                ),
                builder: (context, animatedIndex, child) {
                  return AnimatedBuilder(
                    animation: scrollController,
                    child: child,
                    builder: (context, child) {
                      final scrollOffset = scrollController.hasClients
                          ? scrollController.offset
                          : initialScrollOffset;
                      return Positioned(
                        left: 6,
                        right: 6,
                        top:
                            4 +
                            animatedIndex * tileHeight +
                            indicatorInset -
                            scrollOffset,
                        child: IgnorePointer(child: child),
                      );
                    },
                  );
                },
              ),
            ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.all(4),
              itemExtent: tileHeight,
              itemCount: channels.length,
              itemBuilder: (context, index) {
                final channel = channels[index];
                final selected = index == channelIndex;
                return Semantics(
                  selected: selected,
                  child: GlassListTile(
                    title: Text(
                      "#${(index + 1).toString().padLeft(3, '0')} ${channel.name}",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    titleStyle: TextStyle(
                      color: labelColor,
                      fontSize: 16,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    onTap: () => onSelected(index),
                  ),
                );
              },
            ),
          ],
        ),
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
      width: 200,
      quality: .minimal,
      padding: .symmetric(vertical: 8, horizontal: 8),
      shape: const LiquidRoundedSuperellipse(borderRadius: 26),
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: .start,
          crossAxisAlignment: .start,
          children: [
            Text(
              '画面比例',
              style: TextStyle(
                color: CupertinoColors.systemGrey2,
                fontSize: 12,
              ),
            ),
            GlassSegmentedControl(
              useOwnLayer: true,
              segments: const [
                GlassSegment(label: '适应'),
                GlassSegment(label: '填充'),
              ],
              selectedIndex: videoFit == BoxFit.contain ? 0 : 1,
              onSegmentSelected: (index) =>
                  onVideoFitChanged(index == 0 ? BoxFit.contain : BoxFit.cover),
            ),
          ],
        ),
      ),
    );

    return SizedBox(
      width: 300,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const GlassContainer(
            useOwnLayer: true,
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '播放设置',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 4),
                Text(
                  '画面比例',
                  style: TextStyle(
                    color: CupertinoColors.systemGrey2,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          GlassSegmentedControl(
            useOwnLayer: true,
            height: 44,
            segments: const [
              GlassSegment(label: '适应'),
              GlassSegment(label: '填充'),
            ],
            selectedIndex: videoFit == BoxFit.contain ? 0 : 1,
            onSegmentSelected: (index) =>
                onVideoFitChanged(index == 0 ? BoxFit.contain : BoxFit.cover),
          ),
        ],
      ),
    );
  }
}
