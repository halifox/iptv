import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:iptv/shared/presentation/app_theme.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

enum PlayerControlPanel { channels, settings }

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
    final showChannelHint = useState(true);
    final controlsVisible = useState(false);
    final activePanel = useState<PlayerControlPanel?>(null);
    final controlsTimer = useRef<Timer?>(null);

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
        controlsTimer.value = Timer(const Duration(seconds: 60), () {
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

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: controlsVisible.value ? hideControls : showControls,
        ),
        if (showChannelHint.value || controlsVisible.value)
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
                        showPanel(panel: PlayerControlPanel.channels),
                  ),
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
              top: 0,
              right: 0,
              bottom: 0,
              child: ChannelListPanel(
                channels: channels,
                channelIndex: channelIndex,
                onSelected: onChannelSelected,
                onClose: () => showPanel(panel: PlayerControlPanel.channels),
              ),
            ),
          if (activePanel.value == PlayerControlPanel.settings)
            Positioned(
              right: 24,
              bottom: 112,
              child: PlayerSettingsPanel(
                videoFit: videoFit,
                onVideoFitChanged: onVideoFitChanged,
              ),
            ),
        ],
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
      padding: const EdgeInsets.only(left: 8, right: 18),
      quality: .premium,
      shape: const LiquidRoundedSuperellipse(borderRadius: 44),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          SizedBox(
            height: 32,
            width: 32,
            child: Center(
              child: Text(
                '${channelIndex + 1}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Text(
            channel.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class ChannelListPanel extends HookWidget {
  const ChannelListPanel({
    required this.channels,
    required this.channelIndex,
    required this.onSelected,
    required this.onClose,
    super.key,
  });

  final List<IptvChannel> channels;
  final int channelIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final searchController = useTextEditingController();
    final query = useState('');
    final normalizedQuery = query.value.trim().toLowerCase();
    final filteredChannels = [
      for (final (index, channel) in channels.indexed)
        if (normalizedQuery.isEmpty ||
            channel.name.toLowerCase().contains(normalizedQuery) ||
            '${index + 1}'.contains(normalizedQuery))
          (index: index, channel: channel),
    ];

    return GlassContainer(
      useOwnLayer: true,
      width: 400,
      quality: .premium,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '频道列表',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${filteredChannels.length} / ${channels.length} 个频道',
                      style: const TextStyle(
                        color: CupertinoColors.systemGrey2,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              GlassIconButton(
                useOwnLayer: true,
                icon: const Icon(CupertinoIcons.chevron_right),
                onPressed: onClose,
              ),
            ],
          ),
          const SizedBox(height: 16),
          GlassContainer(
            useOwnLayer: true,
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: const LiquidRoundedSuperellipse(borderRadius: 44),
            child: Row(
              spacing: 10,
              children: [
                const Icon(
                  CupertinoIcons.search,
                  color: CupertinoColors.systemGrey2,
                  size: 18,
                ),
                Expanded(
                  child: CupertinoTextField(
                    controller: searchController,
                    placeholder: '搜索频道名称或序号',
                    decoration: null,
                    padding: EdgeInsets.zero,
                    style: const TextStyle(color: CupertinoColors.white),
                    placeholderStyle: const TextStyle(
                      color: CupertinoColors.systemGrey2,
                    ),
                    onChanged: (value) => query.value = value,
                  ),
                ),
                if (query.value.isNotEmpty)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      searchController.clear();
                      query.value = '';
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        CupertinoIcons.xmark_circle_fill,
                        color: CupertinoColors.systemGrey2,
                        size: 17,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ColoredBox(
                color: const Color(0xCC0A0D12),
                child: filteredChannels.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.search,
                              color: CupertinoColors.systemGrey2,
                              size: 24,
                            ),
                            SizedBox(height: 10),
                            Text(
                              '没有匹配的频道',
                              style: TextStyle(
                                color: CupertinoColors.systemGrey2,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(8),
                        itemCount: filteredChannels.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 4),
                        itemBuilder: (context, filteredIndex) {
                          final entry = filteredChannels[filteredIndex];
                          final index = entry.index;
                          final selected = index == channelIndex;
                          return DecoratedBox(
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0x3364D2FF)
                                  : const Color(0x00000000),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              onPressed: () => onSelected(index),
                              child: Row(
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? const Color(0x3364D2FF)
                                          : const Color(0x14FFFFFF),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: SizedBox(
                                      width: 36,
                                      height: 36,
                                      child: Center(
                                        child: Text(
                                          '${index + 1}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: selected
                                                ? AppTheme.accent
                                                : CupertinoColors.systemGrey2,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      entry.channel.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: CupertinoColors.white,
                                        fontSize: 15,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                  if (selected) ...[
                                    const SizedBox(width: 8),
                                    const Icon(
                                      CupertinoIcons.checkmark_circle_fill,
                                      color: AppTheme.accent,
                                      size: 18,
                                    ),
                                  ],
                                ],
                              ),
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
