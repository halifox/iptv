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
  });

  final String? channelId;

  PlaybackPreferences copyWith({
    String? channelId,
  }) {
    return PlaybackPreferences(
      channelId: channelId ?? this.channelId,
    );
  }
}

final playbackPreferencesProvider =
    NotifierProvider<PlaybackPreferencesNotifier, PlaybackPreferences>(
      PlaybackPreferencesNotifier.new,
    );

class PlaybackPreferencesNotifier extends Notifier<PlaybackPreferences> {
  static const channelKey = 'playback.channelId';

  @override
  PlaybackPreferences build() {
    final preferences = ref.watch(sharedPreferencesProvider);
    return PlaybackPreferences(
      channelId: preferences.getString(channelKey),
    );
  }

  void select({required IptvChannel channel}) {
    state = state.copyWith(channelId: channel.id);
    final preferences = ref.read(sharedPreferencesProvider);
    unawaited(preferences.setString(channelKey, channel.id));
  }
}
