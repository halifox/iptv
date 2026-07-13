import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/channels/application/channel_providers.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:iptv/features/player/presentation/channel_player.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class IptvPage extends HookConsumerWidget {
  const IptvPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channelsAsync = ref.watch(channelListProvider);
    final preferences = ref.watch(playbackPreferencesProvider);
    return GlassScaffold(
      edgeToEdge: true,
      edgeFade: false,
      statusBarStyle: GlassStatusBarStyle.light,
      backgroundColor: CupertinoColors.black,
      body: channelsAsync.when(
        loading: () => const ColoredBox(
          color: CupertinoColors.black,
          child: Center(
            child: GlassProgressIndicator.circular(
              useOwnLayer: true,
              size: 28,
            ),
          ),
        ),
        error: (error, stackTrace) => FullScreenLoadError(
          message: error.toString(),
          onRetry: () => ref.invalidate(channelListProvider),
        ),
        data: (channels) {
          final channel = findSelectedChannel(
            channels: channels,
            channelId: preferences.channelId,
          );

          void changeChannel({required int offset}) {
            final currentIndex = channels.indexWhere(
              (item) => item.id == channel.id,
            );
            final nextIndex = (currentIndex + offset) % channels.length;
            ref
                .read(playbackPreferencesProvider.notifier)
                .select(channel: channels[nextIndex]);
          }

          return ChannelPlayer(
            key: ValueKey(channel.id),
            channel: channel,
            onNextChannel: () => changeChannel(offset: 1),
            onPreviousChannel: () => changeChannel(offset: -1),
          );
        },
      ),
    );
  }
}

IptvChannel findSelectedChannel({
  required List<IptvChannel> channels,
  required String? channelId,
}) {
  final selectedChannelId = channelId ?? '';
  for (final channel in channels) {
    if (channel.id == selectedChannelId) {
      return channel;
    }
  }
  return channels.first;
}

class FullScreenLoadError extends StatelessWidget {
  const FullScreenLoadError({
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onRetry,
      child: ColoredBox(
        color: CupertinoColors.black,
        child: Center(
          child: GlassContainer(
            useOwnLayer: true,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(CupertinoIcons.exclamationmark_triangle, size: 28),
                const SizedBox(height: 10),
                const Text('频道加载失败，点击重试'),
                const SizedBox(height: 6),
                Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
    );
  }
}
