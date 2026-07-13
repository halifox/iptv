import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/channels/data/m3u_parser.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:iptv/shared/application/shared_preferences_provider.dart';

final channelListProvider = FutureProvider<List<IptvChannel>>((ref) async {
  final content = await rootBundle.loadString('channels.m3u');
  return const M3uParser().parse(content: content);
});

class PlaybackPreferences {
  const PlaybackPreferences({
    this.channelId,
    this.sourceUrl,
    this.favoriteChannelIds = const <String>{},
  });

  final String? channelId;
  final String? sourceUrl;
  final Set<String> favoriteChannelIds;

  PlaybackPreferences copyWith({
    String? channelId,
    String? sourceUrl,
    Set<String>? favoriteChannelIds,
  }) {
    return PlaybackPreferences(
      channelId: channelId ?? this.channelId,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      favoriteChannelIds: favoriteChannelIds ?? this.favoriteChannelIds,
    );
  }
}

final playbackPreferencesProvider =
    NotifierProvider<PlaybackPreferencesNotifier, PlaybackPreferences>(
      PlaybackPreferencesNotifier.new,
    );

class PlaybackPreferencesNotifier extends Notifier<PlaybackPreferences> {
  static const channelKey = 'playback.channelId';
  static const sourceKey = 'playback.sourceUrl';
  static const favoritesKey = 'playback.favoriteChannelIds';

  @override
  PlaybackPreferences build() {
    final preferences = ref.watch(sharedPreferencesProvider);
    return PlaybackPreferences(
      channelId: preferences.getString(channelKey),
      sourceUrl: preferences.getString(sourceKey),
      favoriteChannelIds: preferences.getStringList(favoritesKey)?.toSet() ?? {},
    );
  }

  void select({required IptvChannel channel, required IptvSource source}) {
    state = state.copyWith(channelId: channel.id, sourceUrl: source.url);
    final preferences = ref.read(sharedPreferencesProvider);
    unawaited(preferences.setString(channelKey, channel.id));
    unawaited(preferences.setString(sourceKey, source.url));
  }

  void selectSource({required IptvSource source}) {
    state = state.copyWith(sourceUrl: source.url);
    unawaited(
      ref.read(sharedPreferencesProvider).setString(sourceKey, source.url),
    );
  }

  void toggleFavorite({required String channelId}) {
    final favorites = {...state.favoriteChannelIds};
    if (!favorites.add(channelId)) {
      favorites.remove(channelId);
    }
    state = state.copyWith(favoriteChannelIds: favorites);
    unawaited(
      ref
          .read(sharedPreferencesProvider)
          .setStringList(favoritesKey, favorites.toList()),
    );
  }
}
