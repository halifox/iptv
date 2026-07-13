import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:iptv/features/player/presentation/player_video_settings.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit/media_kit.dart';

enum PlayerOverlayState { channelHint, hidden, controls, channels, settings }

class PlayerControlsOverlay extends HookWidget {
  const PlayerControlsOverlay({
    required this.channel,
    required this.channels,
    required this.channelIndex,
    required this.playing,
    required this.volume,
    required this.videoFit,
    required this.decodeMode,
    required this.decodeModeSupported,
    required this.colorSettings,
    required this.tracks,
    required this.track,
    required this.onPreviousChannel,
    required this.onNextChannel,
    required this.onChannelSelected,
    required this.onTogglePlayback,
    required this.onVolumeChanged,
    required this.onVideoFitChanged,
    required this.onDecodeModeChanged,
    required this.onColorSettingsChanged,
    required this.onVideoTrackChanged,
    required this.onAudioTrackChanged,
    required this.onExit,
    super.key,
  });

  final IptvChannel channel;
  final List<IptvChannel> channels;
  final int channelIndex;
  final bool playing;
  final double volume;
  final BoxFit videoFit;
  final PlayerDecodeMode decodeMode;
  final bool decodeModeSupported;
  final VideoColorSettings colorSettings;
  final Tracks tracks;
  final Track track;
  final VoidCallback onPreviousChannel;
  final VoidCallback onNextChannel;
  final ValueChanged<int> onChannelSelected;
  final VoidCallback onTogglePlayback;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<BoxFit> onVideoFitChanged;
  final ValueChanged<PlayerDecodeMode> onDecodeModeChanged;
  final ValueChanged<VideoColorSettings> onColorSettingsChanged;
  final ValueChanged<VideoTrack> onVideoTrackChanged;
  final ValueChanged<AudioTrack> onAudioTrackChanged;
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
                decodeMode: decodeMode,
                decodeModeSupported: decodeModeSupported,
                colorSettings: colorSettings,
                tracks: tracks,
                track: track,
                onVideoFitChanged: onVideoFitChanged,
                onDecodeModeChanged: onDecodeModeChanged,
                onColorSettingsChanged: onColorSettingsChanged,
                onVideoTrackChanged: onVideoTrackChanged,
                onAudioTrackChanged: onAudioTrackChanged,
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

enum PlayerSettingsPage {
  root,
  videoFit,
  videoTrack,
  audioTrack,
  decodeMode,
  red,
  green,
  blue,
  grayscale,
  brightness,
}

class PlayerSettingsPanel extends HookWidget {
  const PlayerSettingsPanel({
    required this.videoFit,
    required this.decodeMode,
    required this.decodeModeSupported,
    required this.colorSettings,
    required this.tracks,
    required this.track,
    required this.onVideoFitChanged,
    required this.onDecodeModeChanged,
    required this.onColorSettingsChanged,
    required this.onVideoTrackChanged,
    required this.onAudioTrackChanged,
    super.key,
  });

  final BoxFit videoFit;
  final PlayerDecodeMode decodeMode;
  final bool decodeModeSupported;
  final VideoColorSettings colorSettings;
  final Tracks tracks;
  final Track track;
  final ValueChanged<BoxFit> onVideoFitChanged;
  final ValueChanged<PlayerDecodeMode> onDecodeModeChanged;
  final ValueChanged<VideoColorSettings> onColorSettingsChanged;
  final ValueChanged<VideoTrack> onVideoTrackChanged;
  final ValueChanged<AudioTrack> onAudioTrackChanged;

  @override
  Widget build(BuildContext context) {
    final page = useState(PlayerSettingsPage.root);
    final videoTracks = availableVideoTracks();
    final audioTracks = availableAudioTracks();
    final selectedVideoIndex = selectedVideoTrackIndex(tracks: videoTracks);
    final selectedAudioIndex = selectedAudioTrackIndex(tracks: audioTracks);

    void openPage({required PlayerSettingsPage value}) {
      page.value = value;
    }

    void closePage() {
      page.value = PlayerSettingsPage.root;
    }

    final content = switch (page.value) {
      PlayerSettingsPage.root => buildRootPage(
        videoTracks: videoTracks,
        selectedVideoIndex: selectedVideoIndex,
        audioTracks: audioTracks,
        selectedAudioIndex: selectedAudioIndex,
        onOpenPage: openPage,
      ),
      PlayerSettingsPage.videoFit => SettingsChoicePage<BoxFit>(
        title: '画面比例',
        values: const [BoxFit.contain, BoxFit.cover],
        selectedValue: videoFit,
        labelBuilder: ({required BoxFit value}) => videoFitLabel(fit: value),
        onBack: closePage,
        onSelected: (value) {
          onVideoFitChanged(value);
          closePage();
        },
      ),
      PlayerSettingsPage.videoTrack => SettingsChoicePage<VideoTrack>(
        title: '视频轨',
        values: videoTracks,
        selectedValue: videoTracks[selectedVideoIndex],
        labelBuilder: ({required VideoTrack value}) =>
            videoTrackLabel(track: value),
        subtitleBuilder: ({required VideoTrack value}) =>
            videoTrackDetails(track: value),
        onBack: closePage,
        onSelected: (value) {
          onVideoTrackChanged(value);
          closePage();
        },
      ),
      PlayerSettingsPage.audioTrack => SettingsChoicePage<AudioTrack>(
        title: '音频轨',
        values: audioTracks,
        selectedValue: audioTracks[selectedAudioIndex],
        labelBuilder: ({required AudioTrack value}) =>
            audioTrackLabel(track: value),
        subtitleBuilder: ({required AudioTrack value}) =>
            audioTrackDetails(track: value),
        onBack: closePage,
        onSelected: (value) {
          onAudioTrackChanged(value);
          closePage();
        },
      ),
      PlayerSettingsPage.decodeMode => SettingsChoicePage<PlayerDecodeMode>(
        title: '解码方式',
        values: PlayerDecodeMode.values,
        selectedValue: decodeMode,
        labelBuilder: ({required PlayerDecodeMode value}) => value.label,
        subtitleBuilder: decodeModeDescription,
        onBack: closePage,
        onSelected: (value) {
          onDecodeModeChanged(value);
          closePage();
        },
      ),
      PlayerSettingsPage.red => buildAdjustmentPage(
        title: '红色调节',
        value: colorSettings.red,
        min: 0,
        max: 2,
        divisions: 200,
        valueLabel: percentLabel(value: colorSettings.red),
        activeColor: CupertinoColors.systemRed,
        onBack: closePage,
        onChanged: (value) => onColorSettingsChanged(
          colorSettings.copyWith(red: value),
        ),
      ),
      PlayerSettingsPage.green => buildAdjustmentPage(
        title: '绿色调节',
        value: colorSettings.green,
        min: 0,
        max: 2,
        divisions: 200,
        valueLabel: percentLabel(value: colorSettings.green),
        activeColor: CupertinoColors.systemGreen,
        onBack: closePage,
        onChanged: (value) => onColorSettingsChanged(
          colorSettings.copyWith(green: value),
        ),
      ),
      PlayerSettingsPage.blue => buildAdjustmentPage(
        title: '蓝色调节',
        value: colorSettings.blue,
        min: 0,
        max: 2,
        divisions: 200,
        valueLabel: percentLabel(value: colorSettings.blue),
        activeColor: CupertinoColors.systemBlue,
        onBack: closePage,
        onChanged: (value) => onColorSettingsChanged(
          colorSettings.copyWith(blue: value),
        ),
      ),
      PlayerSettingsPage.grayscale => buildAdjustmentPage(
        title: '灰度调节',
        value: colorSettings.grayscale,
        min: 0,
        max: 1,
        divisions: 100,
        valueLabel: percentLabel(value: colorSettings.grayscale),
        activeColor: CupertinoColors.systemGrey,
        onBack: closePage,
        onChanged: (value) => onColorSettingsChanged(
          colorSettings.copyWith(grayscale: value),
        ),
      ),
      PlayerSettingsPage.brightness => buildAdjustmentPage(
        title: '亮度调节',
        value: colorSettings.brightness,
        min: -0.5,
        max: 0.5,
        divisions: 100,
        valueLabel: signedPercentLabel(value: colorSettings.brightness),
        activeColor: CupertinoColors.white,
        onBack: closePage,
        onChanged: (value) => onColorSettingsChanged(
          colorSettings.copyWith(brightness: value),
        ),
      ),
    };

    return SizedBox(
      width: 340,
      child: SingleChildScrollView(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: KeyedSubtree(key: ValueKey(page.value), child: content),
        ),
      ),
    );
  }

  List<VideoTrack> availableVideoTracks() {
    final values = tracks.video
        .where((value) => value.id != 'auto' && value.id != 'no')
        .toList(growable: false);
    if (values.isNotEmpty) {
      return values;
    }
    return [track.video];
  }

  List<AudioTrack> availableAudioTracks() {
    final values = tracks.audio
        .where((value) => value.id != 'auto' && value.id != 'no')
        .toList(growable: false);
    if (values.isNotEmpty) {
      return values;
    }
    return [track.audio];
  }

  int selectedVideoTrackIndex({required List<VideoTrack> tracks}) {
    final index = tracks.indexWhere((value) => value == track.video);
    return index < 0 ? 0 : index;
  }

  int selectedAudioTrackIndex({required List<AudioTrack> tracks}) {
    final index = tracks.indexWhere((value) => value == track.audio);
    return index < 0 ? 0 : index;
  }

  Widget buildRootPage({
    required List<VideoTrack> videoTracks,
    required int selectedVideoIndex,
    required List<AudioTrack> audioTracks,
    required int selectedAudioIndex,
    required void Function({required PlayerSettingsPage value}) onOpenPage,
  }) {
    final videoTrack = videoTracks[selectedVideoIndex];
    final audioTrack = audioTracks[selectedAudioIndex];
    return GlassGroupedSection(
      key: const ValueKey('settings-root'),
      useOwnLayer: true,
      quality: .minimal,
      margin: EdgeInsets.zero,
      shape: const LiquidRoundedSuperellipse(borderRadius: 26),
      header: const Text('播放设置'),
      children: [
        SettingsNavigationTile(
          title: '画面比例',
          value: videoFitLabel(fit: videoFit),
          onTap: () => onOpenPage(value: PlayerSettingsPage.videoFit),
        ),
        SettingsNavigationTile(
          title: '视频轨',
          value: videoTrackLabel(track: videoTrack),
          subtitle: videoTrackDetails(track: videoTrack),
          onTap: () => onOpenPage(value: PlayerSettingsPage.videoTrack),
        ),
        SettingsNavigationTile(
          title: '音频轨',
          value: audioTrackLabel(track: audioTrack),
          subtitle: audioTrackDetails(track: audioTrack),
          onTap: () => onOpenPage(value: PlayerSettingsPage.audioTrack),
        ),
        SettingsNavigationTile(
          title: '解码方式',
          value: decodeModeSupported ? decodeMode.label : '浏览器自动',
          subtitle: decodeModeSupported ? null : 'Web 平台由浏览器决定解码方式',
          onTap: decodeModeSupported
              ? () => onOpenPage(value: PlayerSettingsPage.decodeMode)
              : null,
        ),
        SettingsNavigationTile(
          title: '红色调节',
          value: percentLabel(value: colorSettings.red),
          onTap: () => onOpenPage(value: PlayerSettingsPage.red),
        ),
        SettingsNavigationTile(
          title: '绿色调节',
          value: percentLabel(value: colorSettings.green),
          onTap: () => onOpenPage(value: PlayerSettingsPage.green),
        ),
        SettingsNavigationTile(
          title: '蓝色调节',
          value: percentLabel(value: colorSettings.blue),
          onTap: () => onOpenPage(value: PlayerSettingsPage.blue),
        ),
        SettingsNavigationTile(
          title: '灰度调节',
          value: percentLabel(value: colorSettings.grayscale),
          onTap: () => onOpenPage(value: PlayerSettingsPage.grayscale),
        ),
        SettingsNavigationTile(
          title: '亮度调节',
          value: signedPercentLabel(value: colorSettings.brightness),
          onTap: () => onOpenPage(value: PlayerSettingsPage.brightness),
        ),
        GlassListTile(
          title: const Text('恢复默认调色'),
          trailing: const Icon(CupertinoIcons.arrow_counterclockwise),
          onTap: colorSettings.isDefault
              ? null
              : () => onColorSettingsChanged(const VideoColorSettings()),
        ),
      ],
    );
  }

  Widget buildAdjustmentPage({
    required String title,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String valueLabel,
    required Color activeColor,
    required VoidCallback onBack,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      key: ValueKey(title),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsBackTile(title: title, onTap: onBack),
        const SizedBox(height: 10),
        GlassListTile.standalone(
          title: Text(title),
          trailing: Text(valueLabel),
          quality: .minimal,
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: GlassSlider(
            useOwnLayer: true,
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            label: valueLabel,
            activeColor: activeColor,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  String videoFitLabel({required BoxFit fit}) {
    return fit == BoxFit.contain ? '适应' : '填充';
  }

  String percentLabel({required double value}) {
    return '${(value * 100).round()}%';
  }

  String signedPercentLabel({required double value}) {
    final percentage = (value * 100).round();
    return '${percentage > 0 ? '+' : ''}$percentage%';
  }

  String decodeModeDescription({required PlayerDecodeMode value}) {
    return switch (value) {
      PlayerDecodeMode.automatic => '优先使用硬件解码，不支持时自动回退',
      PlayerDecodeMode.software => '兼容性更好，但更耗电且可能导致设备发热',
    };
  }

  String videoTrackLabel({required VideoTrack track}) {
    if (track.id == 'auto') {
      return '自动检测';
    }
    if (track.id == 'no') {
      return '已关闭';
    }
    final title = track.title?.trim();
    if (title != null && title.isNotEmpty) {
      return title;
    }
    if (track.w != null && track.h != null) {
      return '${track.w}×${track.h}';
    }
    final codec = track.codec?.trim();
    if (codec != null && codec.isNotEmpty) {
      return codec.toUpperCase();
    }
    return '视频轨 ${track.id}';
  }

  String? videoTrackDetails({required VideoTrack track}) {
    final values = <String>[];
    if (track.w != null && track.h != null) {
      values.add('${track.w}×${track.h}');
    }
    final codec = track.codec?.trim();
    if (codec != null && codec.isNotEmpty) {
      values.add(codec.toUpperCase());
    }
    if (track.fps != null) {
      values.add('${track.fps!.toStringAsFixed(1)} fps');
    }
    final decoder = track.decoder?.trim();
    if (decoder != null && decoder.isNotEmpty) {
      values.add(decoder);
    }
    return values.isEmpty ? null : values.toSet().join(' · ');
  }

  String audioTrackLabel({required AudioTrack track}) {
    if (track.id == 'auto') {
      return '自动检测';
    }
    if (track.id == 'no') {
      return '已关闭';
    }
    final title = track.title?.trim();
    if (title != null && title.isNotEmpty) {
      return title;
    }
    final language = track.language?.trim();
    if (language != null && language.isNotEmpty) {
      return language;
    }
    final codec = track.codec?.trim();
    if (codec != null && codec.isNotEmpty) {
      return codec.toUpperCase();
    }
    return '音频轨 ${track.id}';
  }

  String? audioTrackDetails({required AudioTrack track}) {
    final values = <String>[];
    final language = track.language?.trim();
    if (language != null && language.isNotEmpty) {
      values.add(language);
    }
    final codec = track.codec?.trim();
    if (codec != null && codec.isNotEmpty) {
      values.add(codec.toUpperCase());
    }
    if (track.channels != null && track.channels!.isNotEmpty) {
      values.add(track.channels!);
    } else if (track.channelscount != null) {
      values.add('${track.channelscount} 声道');
    }
    if (track.samplerate != null) {
      values.add('${(track.samplerate! / 1000).toStringAsFixed(1)} kHz');
    }
    final decoder = track.decoder?.trim();
    if (decoder != null && decoder.isNotEmpty) {
      values.add(decoder);
    }
    return values.isEmpty ? null : values.toSet().join(' · ');
  }
}

typedef SettingsLabelBuilder<T> = String Function({required T value});
typedef SettingsSubtitleBuilder<T> = String? Function({required T value});

class SettingsChoicePage<T> extends StatelessWidget {
  const SettingsChoicePage({
    required this.title,
    required this.values,
    required this.selectedValue,
    required this.labelBuilder,
    required this.onBack,
    required this.onSelected,
    this.subtitleBuilder,
    super.key,
  });

  final String title;
  final List<T> values;
  final T selectedValue;
  final SettingsLabelBuilder<T> labelBuilder;
  final SettingsSubtitleBuilder<T>? subtitleBuilder;
  final VoidCallback onBack;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: ValueKey(title),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsBackTile(title: title, onTap: onBack),
        const SizedBox(height: 10),
        GlassGroupedSection(
          useOwnLayer: true,
          quality: .minimal,
          margin: EdgeInsets.zero,
          shape: const LiquidRoundedSuperellipse(borderRadius: 26),
          children: [
            for (final value in values)
              GlassListTile(
                title: Text(labelBuilder(value: value)),
                subtitle: buildSubtitle(value: value),
                trailing: value == selectedValue
                    ? const Icon(
                        CupertinoIcons.check_mark,
                        color: CupertinoColors.activeBlue,
                      )
                    : null,
                onTap: () => onSelected(value),
              ),
          ],
        ),
      ],
    );
  }

  Widget? buildSubtitle({required T value}) {
    final subtitle = subtitleBuilder?.call(value: value);
    return subtitle == null ? null : Text(subtitle);
  }
}

class SettingsBackTile extends StatelessWidget {
  const SettingsBackTile({required this.title, required this.onTap, super.key});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassListTile.standalone(
      quality: .minimal,
      leading: const Icon(CupertinoIcons.chevron_back),
      title: Text(title),
      onTap: onTap,
    );
  }
}

class SettingsNavigationTile extends StatelessWidget {
  const SettingsNavigationTile({
    required this.title,
    required this.value,
    required this.onTap,
    this.subtitle,
    super.key,
  });

  final String title;
  final String value;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GlassListTile(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 150),
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: CupertinoColors.systemGrey2,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 4),
          if (onTap != null) GlassListTile.chevron,
        ],
      ),
      onTap: onTap,
    );
  }
}
