import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/channels/data/m3u_parser.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:iptv/shared/application/shared_preferences_provider.dart';

final channelListProvider = FutureProvider<List<IptvChannel>>((ref) async {
  final content = await rootBundle.loadString('assets/playlist.m3u');
  return const M3uParser().parse(content: content);
});

class PlaybackPreferences {
  const PlaybackPreferences({
    this.channelIndex = 0,
  });

  final int channelIndex;

  PlaybackPreferences copyWith({
    int? channelIndex,
  }) {
    return PlaybackPreferences(
      channelIndex: channelIndex ?? this.channelIndex,
    );
  }
}

final playbackPreferencesProvider =
    NotifierProvider<PlaybackPreferencesNotifier, PlaybackPreferences>(
      PlaybackPreferencesNotifier.new,
    );

class PlaybackPreferencesNotifier extends Notifier<PlaybackPreferences> {
  static const channelIndexKey = 'playback.channelIndex';

  @override
  PlaybackPreferences build() {
    final preferences = ref.watch(sharedPreferencesProvider);
    return PlaybackPreferences(
      channelIndex: preferences.getInt(channelIndexKey) ?? 0,
    );
  }

  void select({required int channelIndex}) {
    state = state.copyWith(channelIndex: channelIndex);
    final preferences = ref.read(sharedPreferencesProvider);
    unawaited(preferences.setInt(channelIndexKey, channelIndex));
  }
}
