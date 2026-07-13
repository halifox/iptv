import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/channels/application/channel_providers.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:iptv/features/player/presentation/channel_player.dart';
import 'package:iptv/shared/presentation/ambient_background.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class IptvPage extends HookConsumerWidget {
  const IptvPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchController = useTextEditingController();
    final query = useState('');
    final selectedGroup = useState('全部');
    final favoritesOnly = useState(false);
    final sidebarVisible = useState(true);
    final channelsAsync = ref.watch(channelListProvider);
    final preferences = ref.watch(playbackPreferencesProvider);

    return GlassScaffold(
      edgeToEdge: true,
      edgeFade: false,
      statusBarStyle: GlassStatusBarStyle.light,
      background: const AmbientBackground(),
      body: SafeArea(
        child: channelsAsync.when(
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (error, stackTrace) => ChannelLoadError(
            message: error.toString(),
            onRetry: () => ref.invalidate(channelListProvider),
          ),
          data: (channels) {
            if (channels.isEmpty) {
              return const Center(child: Text('channels.m3u 中没有可播放频道'));
            }

            final selectedChannel = findSelectedChannel(
              channels: channels,
              channelId: preferences.channelId,
            );
            final selectedSource = findSelectedSource(
              channel: selectedChannel,
              sourceUrl: preferences.sourceUrl,
            );

            return LayoutBuilder(
              builder: (context, constraints) {
                final sidebarWidth = (constraints.maxWidth * .32)
                    .clamp(300.0, 420.0)
                    .toDouble();
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      if (sidebarVisible.value) ...[
                        SizedBox(
                          width: sidebarWidth,
                          child: ChannelBrowser(
                            channels: channels,
                            selectedChannel: selectedChannel,
                            favoriteChannelIds:
                                preferences.favoriteChannelIds,
                            query: query.value,
                            selectedGroup: selectedGroup.value,
                            favoritesOnly: favoritesOnly.value,
                            searchController: searchController,
                            onQueryChanged: (value) => query.value = value,
                            onGroupChanged: (value) =>
                                selectedGroup.value = value,
                            onFavoritesChanged: (value) =>
                                favoritesOnly.value = value,
                            onChannelSelected: (channel) {
                              ref
                                  .read(playbackPreferencesProvider.notifier)
                                  .select(
                                    channel: channel,
                                    source: channel.sources.first,
                                  );
                            },
                            onFavoritePressed: (channel) {
                              ref
                                  .read(playbackPreferencesProvider.notifier)
                                  .toggleFavorite(channelId: channel.id);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: ChannelPlayer(
                          key: ValueKey(selectedSource.url),
                          channel: selectedChannel,
                          source: selectedSource,
                          sidebarVisible: sidebarVisible.value,
                          isFavorite: preferences.favoriteChannelIds.contains(
                            selectedChannel.id,
                          ),
                          onSidebarToggle: () =>
                              sidebarVisible.value = !sidebarVisible.value,
                          onFavoritePressed: () {
                            ref
                                .read(playbackPreferencesProvider.notifier)
                                .toggleFavorite(channelId: selectedChannel.id);
                          },
                          onSourceSelected: (source) {
                            ref
                                .read(playbackPreferencesProvider.notifier)
                                .selectSource(source: source);
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

IptvChannel findSelectedChannel({
  required List<IptvChannel> channels,
  required String? channelId,
}) {
  for (final channel in channels) {
    if (channel.id == channelId) {
      return channel;
    }
  }
  return channels.first;
}

IptvSource findSelectedSource({
  required IptvChannel channel,
  required String? sourceUrl,
}) {
  for (final source in channel.sources) {
    if (source.url == sourceUrl) {
      return source;
    }
  }
  return channel.sources.first;
}

class ChannelBrowser extends StatelessWidget {
  const ChannelBrowser({
    required this.channels,
    required this.selectedChannel,
    required this.favoriteChannelIds,
    required this.query,
    required this.selectedGroup,
    required this.favoritesOnly,
    required this.searchController,
    required this.onQueryChanged,
    required this.onGroupChanged,
    required this.onFavoritesChanged,
    required this.onChannelSelected,
    required this.onFavoritePressed,
    super.key,
  });

  final List<IptvChannel> channels;
  final IptvChannel selectedChannel;
  final Set<String> favoriteChannelIds;
  final String query;
  final String selectedGroup;
  final bool favoritesOnly;
  final TextEditingController searchController;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onGroupChanged;
  final ValueChanged<bool> onFavoritesChanged;
  final ValueChanged<IptvChannel> onChannelSelected;
  final ValueChanged<IptvChannel> onFavoritePressed;

  @override
  Widget build(BuildContext context) {
    final groups = <String>{'全部', ...channels.map((channel) => channel.group)};
    final normalizedQuery = query.trim().toLowerCase();
    final filteredChannels = channels.where((channel) {
      final matchesGroup =
          selectedGroup == '全部' || channel.group == selectedGroup;
      final matchesFavorite =
          !favoritesOnly || favoriteChannelIds.contains(channel.id);
      final matchesQuery =
          normalizedQuery.isEmpty ||
          channel.name.toLowerCase().contains(normalizedQuery) ||
          channel.tvgId.toLowerCase().contains(normalizedQuery);
      return matchesGroup && matchesFavorite && matchesQuery;
    }).toList();

    return Column(
      children: [
        GlassContainer(
          useOwnLayer: true,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(CupertinoIcons.tv, size: 22),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      '频道',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.all(6),
                    minimumSize: Size.zero,
                    onPressed: () => onFavoritesChanged(!favoritesOnly),
                    child: Icon(
                      favoritesOnly
                          ? CupertinoIcons.star_fill
                          : CupertinoIcons.star,
                      color: favoritesOnly
                          ? CupertinoColors.systemYellow
                          : CupertinoColors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GlassTextField.search(
                controller: searchController,
                useOwnLayer: true,
                placeholder: '搜索频道',
                prefixIcon: const Icon(CupertinoIcons.search, size: 18),
                suffixIcon: query.isEmpty
                    ? null
                    : const Icon(CupertinoIcons.clear_circled_solid, size: 18),
                onSuffixTap: () {
                  searchController.clear();
                  onQueryChanged('');
                },
                onChanged: onQueryChanged,
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: groups.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 7),
                  itemBuilder: (context, index) {
                    final group = groups.elementAt(index);
                    final selected = group == selectedGroup;
                    return CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      borderRadius: BorderRadius.circular(17),
                      color: selected
                          ? CupertinoTheme.of(context).primaryColor
                          : const Color(0x292A3342),
                      onPressed: () => onGroupChanged(group),
                      child: Text(
                        group,
                        style: TextStyle(
                          fontSize: 12,
                          color: selected
                              ? CupertinoColors.black
                              : CupertinoColors.white,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: DecoratedBox(
              decoration: const BoxDecoration(color: Color(0xC910141C)),
              child: filteredChannels.isEmpty
                  ? Center(
                      child: Text(
                        favoritesOnly ? '还没有收藏频道' : '没有匹配的频道',
                        style: const TextStyle(color: CupertinoColors.systemGrey),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: filteredChannels.length,
                      itemBuilder: (context, index) {
                        final channel = filteredChannels[index];
                        return ChannelListTile(
                          channel: channel,
                          selected: channel.id == selectedChannel.id,
                          favorite: favoriteChannelIds.contains(channel.id),
                          onTap: () => onChannelSelected(channel),
                          onFavoritePressed: () => onFavoritePressed(channel),
                        );
                      },
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class ChannelListTile extends StatelessWidget {
  const ChannelListTile({
    required this.channel,
    required this.selected,
    required this.favorite,
    required this.onTap,
    required this.onFavoritePressed,
    super.key,
  });

  final IptvChannel channel;
  final bool selected;
  final bool favorite;
  final VoidCallback onTap;
  final VoidCallback onFavoritePressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        borderRadius: BorderRadius.circular(13),
        color: selected ? const Color(0x334FC3F7) : const Color(0x0010141C),
        onPressed: onTap,
        child: Row(
          children: [
            ChannelLogo(channel: channel),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    channel.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${channel.sources.length} 条线路',
                    style: const TextStyle(
                      color: CupertinoColors.systemGrey,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            CupertinoButton(
              padding: const EdgeInsets.all(7),
              minimumSize: Size.zero,
              onPressed: onFavoritePressed,
              child: Icon(
                favorite ? CupertinoIcons.star_fill : CupertinoIcons.star,
                size: 17,
                color: favorite
                    ? CupertinoColors.systemYellow
                    : CupertinoColors.systemGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChannelLogo extends StatelessWidget {
  const ChannelLogo({required this.channel, super.key});

  final IptvChannel channel;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF252B36),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        String.fromCharCodes(channel.name.runes.take(2)),
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
    if (channel.logoUrl.isEmpty) {
      return fallback;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: CachedNetworkImage(
        imageUrl: channel.logoUrl,
        width: 42,
        height: 42,
        fit: BoxFit.contain,
        placeholder: (context, url) => fallback,
        errorWidget: (context, url, error) => fallback,
      ),
    );
  }
}

class ChannelLoadError extends StatelessWidget {
  const ChannelLoadError({
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GlassContainer(
        useOwnLayer: true,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.exclamationmark_triangle, size: 30),
            const SizedBox(height: 10),
            const Text('频道列表加载失败'),
            const SizedBox(height: 6),
            Text(message, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 14),
            CupertinoButton.filled(onPressed: onRetry, child: const Text('重试')),
          ],
        ),
      ),
    );
  }
}
