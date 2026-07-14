import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/channels/application/channel_providers.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:iptv/features/player/application/player_session_provider.dart';
import 'package:iptv/features/player/presentation/channel_list_panel.dart';
import 'package:iptv/features/player/presentation/player_settings_panel.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

enum PlayerOverlayState {
  channelHint,
  hidden,
  controls,
  channels,
  settings,
}

class PlayerControlsOverlay extends HookConsumerWidget {
  const PlayerControlsOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channels = ref.watch(channelListProvider).requireValue;
    final preferences = ref.watch(playbackPreferencesProvider);
    final channelIndex = preferences.channelIndex
        .clamp(0, channels.length - 1)
        .toInt();
    final channel = channels[channelIndex];
    final playback = ref.watch(
      playerSessionProvider.select(
        (value) => (playing: value.playing, volume: value.volume),
      ),
    );
    final notifier = ref.read(playerSessionProvider.notifier);
    final overlayState = useState(PlayerOverlayState.hidden);
    final controlsTimer = useRef<Timer?>(null);

    void selectChannel({required int index}) {
      ref
          .read(playbackPreferencesProvider.notifier)
          .select(channelIndex: index);
    }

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
      Timer? timer;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted ||
            overlayState.value != PlayerOverlayState.hidden) {
          return;
        }
        overlayState.value = PlayerOverlayState.channelHint;
        timer = Timer(const Duration(seconds: 2), () {
          if (context.mounted &&
              overlayState.value == PlayerOverlayState.channelHint) {
            overlayState.value = PlayerOverlayState.hidden;
          }
        });
      });
      return () => timer?.cancel();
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
        Positioned(
          left: 24,
          top: 24,
          child: PlayerOverlayAnimatedSwitcher(
            visible:
                overlayState.value == PlayerOverlayState.channelHint || 
                overlayState.value == PlayerOverlayState.controls,
            hiddenOffset: const Offset(0, -1),
            child: ChannelIdentity(
              channel: channel,
              channelIndex: channelIndex,
            ),
          ),
        ),
        Positioned(
          right: 24,
          top: 24,
          child: PlayerOverlayAnimatedSwitcher(
            visible: overlayState.value == PlayerOverlayState.controls,
            hiddenOffset: const Offset(0, -1),
            child: GlassIconButton(
              icon: const Icon(CupertinoIcons.xmark),
              onPressed: () => unawaited(SystemNavigator.pop()),
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 16,
          child: PlayerOverlayAnimatedSwitcher(
            visible: overlayState.value == PlayerOverlayState.controls,
            hiddenOffset: const Offset(0, 1),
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
                    onPressed: () => selectChannel(
                      index: (channelIndex - 1) % channels.length,
                    ),
                  ),
                  GlassIconButton(
                    useOwnLayer: true,
                    icon: Icon(
                      playback.playing
                          ? CupertinoIcons.pause
                          : CupertinoIcons.play,
                    ),
                    onPressed: () {
                      showControls();
                      notifier.togglePlayback();
                    },
                  ),
                  GlassIconButton(
                    useOwnLayer: true,
                    icon: const Icon(CupertinoIcons.forward_end),
                    onPressed: () => selectChannel(
                      index: (channelIndex + 1) % channels.length,
                    ),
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
                            playback.volume == 0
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
                            value: playback.volume.clamp(0, 100).toDouble(),
                            min: 0,
                            max: 100,
                            onChangeStart: (value) =>
                                showControls(keepVisible: true),
                            onChanged: (value) =>
                                notifier.setVolume(value: value),
                            onChangeEnd: (value) => showControls(),
                          ),
                        ),
                        SizedBox(
                          width: 42,
                          child: Text(
                            '${playback.volume.round()}%',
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
        ),
        Positioned(
          top: 16,
          right: 16,
          bottom: 16,
          child: PlayerOverlayAnimatedSwitcher(
            visible: overlayState.value == PlayerOverlayState.channels,
            hiddenOffset: const Offset(1, 0),
            child: ChannelListPanel(
              channels: channels,
              channelIndex: channelIndex,
              onSelected: (index) => selectChannel(index: index),
            ),
          ),
        ),
        Positioned(
          top: 16,
          right: 16,
          bottom: 16,
          child: PlayerOverlayAnimatedSwitcher(
            visible: overlayState.value == PlayerOverlayState.settings,
            hiddenOffset: const Offset(1, 0),
            child: const PlayerSettingsPanel(),
          ),
        ),
      ],
    );
  }
}

class PlayerOverlayAnimatedSwitcher extends StatelessWidget {
  const PlayerOverlayAnimatedSwitcher({
    required this.visible,
    required this.hiddenOffset,
    required this.child,
    super.key,
  });

  final bool visible;
  final Offset hiddenOffset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        reverseDuration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: hiddenOffset,
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: visible
            ? KeyedSubtree(key: const ValueKey('visible'), child: child)
            : const SizedBox.shrink(key: ValueKey('hidden')),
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
      height: 44,
      padding: .symmetric(horizontal: 16),
      quality: .premium,
      alignment: .center,
      shape: const LiquidRoundedSuperellipse(borderRadius: 44),
      child: Text(
        "#${(channelIndex + 1).toString().padLeft(3, '0')} ${channel.name}",
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
    );
  }
}
