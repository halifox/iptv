import 'dart:async';

import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/channels/data/m3u_parser.dart';
import 'package:iptv/features/channels/domain/iptv_channel.dart';
import 'package:iptv/shared/application/shared_preferences_provider.dart';

final channelListProvider = FutureProvider<List<IptvChannel>>((ref) async {
  const playlistUrl = String.fromEnvironment('PLAYLIST_URL');
  if (playlistUrl.isEmpty) {
    throw StateError('未配置 PLAYLIST_URL，请通过 --dart-define 注入播放列表地址');
  }

  final dio = Dio();
  final response = await dio.get<String>(playlistUrl);
  final content = response.data;
  if (response.statusCode != 200 || content == null) {
    throw Exception('无法获取频道列表（HTTP ${response.statusCode}）');
  }

  return const M3uParser().parse(content: content);
});

class PlaybackPreferences {
  const PlaybackPreferences({this.channelIndex = 0});

  final int channelIndex;

  PlaybackPreferences copyWith({int? channelIndex}) {
    return PlaybackPreferences(channelIndex: channelIndex ?? this.channelIndex);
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
