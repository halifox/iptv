import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/player/domain/player_settings.dart';
import 'package:media_kit/media_kit.dart';

@immutable
class PlayerSessionState {
  const PlayerSessionState({
    this.playing = false,
    this.volume = 100,
    this.buffering = false,
    this.videoFit = BoxFit.contain,
    this.decodeMode = PlayerDecodeMode.automatic,
    this.colorSettings = const VideoColorSettings(),
    this.tracks = const Tracks(),
    this.track = const Track(),
  });

  final bool playing;
  final double volume;
  final bool buffering;
  final BoxFit videoFit;
  final PlayerDecodeMode decodeMode;
  final VideoColorSettings colorSettings;
  final Tracks tracks;
  final Track track;

  PlayerSessionState copyWith({
    bool? playing,
    double? volume,
    bool? buffering,
    BoxFit? videoFit,
    PlayerDecodeMode? decodeMode,
    VideoColorSettings? colorSettings,
    Tracks? tracks,
    Track? track,
  }) {
    return PlayerSessionState(
      playing: playing ?? this.playing,
      volume: volume ?? this.volume,
      buffering: buffering ?? this.buffering,
      videoFit: videoFit ?? this.videoFit,
      decodeMode: decodeMode ?? this.decodeMode,
      colorSettings: colorSettings ?? this.colorSettings,
      tracks: tracks ?? this.tracks,
      track: track ?? this.track,
    );
  }
}

final playerSessionProvider =
    NotifierProvider<PlayerSessionNotifier, PlayerSessionState>(
      PlayerSessionNotifier.new,
    );

class PlayerSessionNotifier extends Notifier<PlayerSessionState> {
  Player? activePlayer;
  final List<StreamSubscription<dynamic>> subscriptions = [];

  @override
  PlayerSessionState build() {
    ref.onDispose(cancelSubscriptions);
    return const PlayerSessionState();
  }

  void attach({required Player player}) {
    cancelSubscriptions();
    activePlayer = player;
    state = state.copyWith(
      playing: player.state.playing,
      buffering: player.state.buffering,
      tracks: player.state.tracks,
      track: player.state.track,
    );
    subscriptions.addAll([
      player.stream.playing.listen((value) {
        if (identical(activePlayer, player)) {
          state = state.copyWith(playing: value);
        }
      }),
      player.stream.volume.listen((value) {
        if (identical(activePlayer, player)) {
          state = state.copyWith(volume: value);
        }
      }),
      player.stream.buffering.listen((value) {
        if (identical(activePlayer, player)) {
          state = state.copyWith(buffering: value);
        }
      }),
      player.stream.tracks.listen((value) {
        if (identical(activePlayer, player)) {
          state = state.copyWith(tracks: value);
        }
      }),
      player.stream.track.listen((value) {
        if (identical(activePlayer, player)) {
          state = state.copyWith(track: value);
        }
      }),
    ]);
  }

  void detach({required Player player}) {
    if (!identical(activePlayer, player)) {
      return;
    }
    activePlayer = null;
    cancelSubscriptions();
  }

  void cancelSubscriptions() {
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
    subscriptions.clear();
  }

  void togglePlayback() {
    final player = activePlayer;
    if (player != null) {
      unawaited(player.playOrPause());
    }
  }

  void setVolume({required double value}) {
    state = state.copyWith(volume: value);
    final player = activePlayer;
    if (player != null) {
      unawaited(player.setVolume(value));
    }
  }

  void setVideoFit({required BoxFit value}) {
    state = state.copyWith(videoFit: value);
  }

  void setDecodeMode({required PlayerDecodeMode value}) {
    if (!kIsWeb) {
      state = state.copyWith(decodeMode: value);
    }
  }

  void setColorSettings({required VideoColorSettings value}) {
    state = state.copyWith(colorSettings: value);
  }

  void resetSettings() {
    state = state.copyWith(
      videoFit: BoxFit.contain,
      decodeMode: PlayerDecodeMode.automatic,
      colorSettings: const VideoColorSettings(),
    );
    final player = activePlayer;
    if (player != null) {
      unawaited(player.setVideoTrack(VideoTrack.auto()));
      unawaited(player.setAudioTrack(AudioTrack.auto()));
    }
  }

  void setVideoTrack({required VideoTrack value}) {
    final player = activePlayer;
    if (player != null) {
      unawaited(player.setVideoTrack(value));
    }
  }

  void setAudioTrack({required AudioTrack value}) {
    final player = activePlayer;
    if (player != null) {
      unawaited(player.setAudioTrack(value));
    }
  }
}
