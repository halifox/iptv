import 'package:flutter/cupertino.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/channels/application/channel_providers.dart';
import 'package:iptv/features/player/presentation/channel_player.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class IptvPage extends HookConsumerWidget {
  const IptvPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channelsAsync = ref.watch(channelListProvider);
    return GlassScaffold(
      edgeToEdge: true,
      edgeFade: false,
      statusBarStyle: GlassStatusBarStyle.light,
      backgroundColor: CupertinoColors.black,
      body: channelsAsync.when(
        data: (channels) {
          if (channels.isEmpty) {
            return ColoredBox(
              color: CupertinoColors.black,
              child: GlassDialog(
                title: '暂无频道',
                message: '频道列表为空',
                actions: [
                  GlassDialogAction(
                    label: '重新加载',
                    isPrimary: true,
                    onPressed: () => ref.invalidate(channelListProvider),
                  ),
                ],
              ),
            );
          }
          return ChannelPlayer(channels: channels);
        },
        loading: () => const ColoredBox(
          color: CupertinoColors.black,
          child: Center(child: GlassProgressIndicator.circular(size: 28)),
        ),
        error: (error, stackTrace) => ColoredBox(
          color: CupertinoColors.black,
          child: GlassDialog(
            title: '频道加载失败',
            content: SizedBox(
              height: 120,
              child: SingleChildScrollView(child: Text(error.toString())),
            ),
            actions: [
              GlassDialogAction(
                label: '重新加载',
                isPrimary: true,
                onPressed: () => ref.invalidate(channelListProvider),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
