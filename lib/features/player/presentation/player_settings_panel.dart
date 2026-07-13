import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/player/application/player_session_provider.dart';
import 'package:iptv/features/player/domain/player_settings.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit/media_kit.dart';

enum PlayerSettingSection {
  videoFit,
  videoTrack,
  audioTrack,
  decodeMode,
  red,
  green,
  blue,
  grayscale,
  brightness,
}

class PlayerSettingsPanel extends ConsumerWidget {
  const PlayerSettingsPanel({required this.onOpenDetail, super.key});

  final ValueChanged<PlayerSettingSection> onOpenDetail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(playerSessionProvider);
    final videoTracks = availableVideoTracks(session: session);
    final audioTracks = availableAudioTracks(session: session);
    final videoTrack = selectedVideoTrack(
      session: session,
      tracks: videoTracks,
    );
    final audioTrack = selectedAudioTrack(
      session: session,
      tracks: audioTracks,
    );

    return SizedBox(
      width: 340,
      child: SingleChildScrollView(
        child: GlassGroupedSection(
          useOwnLayer: true,
          quality: .minimal,
          margin: EdgeInsets.zero,
          shape: const LiquidRoundedSuperellipse(borderRadius: 26),
          header: const Text('播放设置'),
          children: [
            SettingsNavigationTile(
              title: '画面比例',
              value: videoFitLabel(fit: session.videoFit),
              onTap: () => onOpenDetail(PlayerSettingSection.videoFit),
            ),
            SettingsNavigationTile(
              title: '视频轨',
              value: videoTrackLabel(track: videoTrack),
              subtitle: videoTrackDetails(track: videoTrack),
              onTap: () => onOpenDetail(PlayerSettingSection.videoTrack),
            ),
            SettingsNavigationTile(
              title: '音频轨',
              value: audioTrackLabel(track: audioTrack),
              subtitle: audioTrackDetails(track: audioTrack),
              onTap: () => onOpenDetail(PlayerSettingSection.audioTrack),
            ),
            SettingsNavigationTile(
              title: '解码方式',
              value: kIsWeb ? '浏览器自动' : session.decodeMode.label,
              subtitle: kIsWeb ? 'Web 平台由浏览器决定解码方式' : null,
              onTap: kIsWeb
                  ? null
                  : () => onOpenDetail(PlayerSettingSection.decodeMode),
            ),
            SettingsNavigationTile(
              title: '红色调节',
              value: percentLabel(value: session.colorSettings.red),
              onTap: () => onOpenDetail(PlayerSettingSection.red),
            ),
            SettingsNavigationTile(
              title: '绿色调节',
              value: percentLabel(value: session.colorSettings.green),
              onTap: () => onOpenDetail(PlayerSettingSection.green),
            ),
            SettingsNavigationTile(
              title: '蓝色调节',
              value: percentLabel(value: session.colorSettings.blue),
              onTap: () => onOpenDetail(PlayerSettingSection.blue),
            ),
            SettingsNavigationTile(
              title: '灰度调节',
              value: percentLabel(value: session.colorSettings.grayscale),
              onTap: () => onOpenDetail(PlayerSettingSection.grayscale),
            ),
            SettingsNavigationTile(
              title: '亮度调节',
              value: signedPercentLabel(
                value: session.colorSettings.brightness,
              ),
              onTap: () => onOpenDetail(PlayerSettingSection.brightness),
            ),
            GlassListTile(
              title: const Text('恢复默认调色'),
              trailing: const Icon(CupertinoIcons.arrow_counterclockwise),
              onTap: session.colorSettings.isDefault
                  ? null
                  : ref
                        .read(playerSessionProvider.notifier)
                        .resetColorSettings,
            ),
          ],
        ),
      ),
    );
  }
}

class PlayerSettingDetailPanel extends ConsumerWidget {
  const PlayerSettingDetailPanel({
    required this.section,
    required this.onClose,
    super.key,
  });

  final PlayerSettingSection section;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(playerSessionProvider);
    final notifier = ref.read(playerSessionProvider.notifier);
    final videoTracks = availableVideoTracks(session: session);
    final audioTracks = availableAudioTracks(session: session);

    return SizedBox(
      width: 380,
      child: SingleChildScrollView(
        child: switch (section) {
          PlayerSettingSection.videoFit => SettingsChoicePanel<BoxFit>(
            title: '画面比例',
            values: const [BoxFit.contain, BoxFit.cover],
            selectedValue: session.videoFit,
            labelBuilder: ({required BoxFit value}) =>
                videoFitLabel(fit: value),
            onClose: onClose,
            onSelected: (value) {
              notifier.setVideoFit(value: value);
              onClose();
            },
          ),
          PlayerSettingSection.videoTrack => SettingsChoicePanel<VideoTrack>(
            title: '视频轨',
            values: videoTracks,
            selectedValue: selectedVideoTrack(
              session: session,
              tracks: videoTracks,
            ),
            labelBuilder: ({required VideoTrack value}) =>
                videoTrackLabel(track: value),
            subtitleBuilder: ({required VideoTrack value}) =>
                videoTrackDetails(track: value),
            onClose: onClose,
            onSelected: (value) {
              notifier.setVideoTrack(value: value);
              onClose();
            },
          ),
          PlayerSettingSection.audioTrack => SettingsChoicePanel<AudioTrack>(
            title: '音频轨',
            values: audioTracks,
            selectedValue: selectedAudioTrack(
              session: session,
              tracks: audioTracks,
            ),
            labelBuilder: ({required AudioTrack value}) =>
                audioTrackLabel(track: value),
            subtitleBuilder: ({required AudioTrack value}) =>
                audioTrackDetails(track: value),
            onClose: onClose,
            onSelected: (value) {
              notifier.setAudioTrack(value: value);
              onClose();
            },
          ),
          PlayerSettingSection.decodeMode =>
            SettingsChoicePanel<PlayerDecodeMode>(
              title: '解码方式',
              values: PlayerDecodeMode.values,
              selectedValue: session.decodeMode,
              labelBuilder: ({required PlayerDecodeMode value}) => value.label,
              subtitleBuilder: decodeModeDescription,
              onClose: onClose,
              onSelected: (value) {
                notifier.setDecodeMode(value: value);
                onClose();
              },
            ),
          PlayerSettingSection.red => buildAdjustment(
            title: '红色调节',
            value: session.colorSettings.red,
            min: 0,
            max: 2,
            divisions: 200,
            valueLabel: percentLabel(value: session.colorSettings.red),
            activeColor: CupertinoColors.systemRed,
            onChanged: (value) => notifier.setColorSettings(
              value: session.colorSettings.copyWith(red: value),
            ),
          ),
          PlayerSettingSection.green => buildAdjustment(
            title: '绿色调节',
            value: session.colorSettings.green,
            min: 0,
            max: 2,
            divisions: 200,
            valueLabel: percentLabel(value: session.colorSettings.green),
            activeColor: CupertinoColors.systemGreen,
            onChanged: (value) => notifier.setColorSettings(
              value: session.colorSettings.copyWith(green: value),
            ),
          ),
          PlayerSettingSection.blue => buildAdjustment(
            title: '蓝色调节',
            value: session.colorSettings.blue,
            min: 0,
            max: 2,
            divisions: 200,
            valueLabel: percentLabel(value: session.colorSettings.blue),
            activeColor: CupertinoColors.systemBlue,
            onChanged: (value) => notifier.setColorSettings(
              value: session.colorSettings.copyWith(blue: value),
            ),
          ),
          PlayerSettingSection.grayscale => buildAdjustment(
            title: '灰度调节',
            value: session.colorSettings.grayscale,
            min: 0,
            max: 1,
            divisions: 100,
            valueLabel: percentLabel(value: session.colorSettings.grayscale),
            activeColor: CupertinoColors.systemGrey,
            onChanged: (value) => notifier.setColorSettings(
              value: session.colorSettings.copyWith(grayscale: value),
            ),
          ),
          PlayerSettingSection.brightness => buildAdjustment(
            title: '亮度调节',
            value: session.colorSettings.brightness,
            min: -0.5,
            max: 0.5,
            divisions: 100,
            valueLabel: signedPercentLabel(
              value: session.colorSettings.brightness,
            ),
            activeColor: CupertinoColors.white,
            onChanged: (value) => notifier.setColorSettings(
              value: session.colorSettings.copyWith(brightness: value),
            ),
          ),
        },
      ),
    );
  }

  Widget buildAdjustment({
    required String title,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String valueLabel,
    required Color activeColor,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsBackTile(title: title, onTap: onClose),
        const SizedBox(height: 10),
        GlassListTile.standalone(
          title: Text(title),
          trailing: Text(valueLabel),
          quality: .minimal,
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: GlassSlider(
            useOwnLayer: true,
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            label: valueLabel,
            activeColor: activeColor,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

typedef SettingsLabelBuilder<T> = String Function({required T value});
typedef SettingsSubtitleBuilder<T> = String? Function({required T value});

class SettingsChoicePanel<T> extends StatelessWidget {
  const SettingsChoicePanel({
    required this.title,
    required this.values,
    required this.selectedValue,
    required this.labelBuilder,
    required this.onClose,
    required this.onSelected,
    this.subtitleBuilder,
    super.key,
  });

  final String title;
  final List<T> values;
  final T selectedValue;
  final SettingsLabelBuilder<T> labelBuilder;
  final SettingsSubtitleBuilder<T>? subtitleBuilder;
  final VoidCallback onClose;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsBackTile(title: title, onTap: onClose),
        const SizedBox(height: 10),
        GlassGroupedSection(
          useOwnLayer: true,
          quality: .minimal,
          margin: EdgeInsets.zero,
          shape: const LiquidRoundedSuperellipse(borderRadius: 26),
          children: [
            for (final value in values)
              GlassListTile(
                title: Text(labelBuilder(value: value)),
                subtitle: buildSubtitle(value: value),
                trailing: value == selectedValue
                    ? const Icon(
                        CupertinoIcons.check_mark,
                        color: CupertinoColors.activeBlue,
                      )
                    : null,
                onTap: () => onSelected(value),
              ),
          ],
        ),
      ],
    );
  }

  Widget? buildSubtitle({required T value}) {
    final subtitle = subtitleBuilder?.call(value: value);
    return subtitle == null ? null : Text(subtitle);
  }
}

class SettingsBackTile extends StatelessWidget {
  const SettingsBackTile({required this.title, required this.onTap, super.key});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassListTile.standalone(
      quality: .minimal,
      leading: const Icon(CupertinoIcons.chevron_back),
      title: Text(title),
      onTap: onTap,
    );
  }
}

class SettingsNavigationTile extends StatelessWidget {
  const SettingsNavigationTile({
    required this.title,
    required this.value,
    required this.onTap,
    this.subtitle,
    super.key,
  });

  final String title;
  final String value;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GlassListTile(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 150),
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: CupertinoColors.systemGrey2,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 4),
          if (onTap != null) GlassListTile.chevron,
        ],
      ),
      onTap: onTap,
    );
  }
}

List<VideoTrack> availableVideoTracks({required PlayerSessionState session}) {
  final values = session.tracks.video
      .where((value) => value.id != 'auto' && value.id != 'no')
      .toList(growable: false);
  return values.isEmpty ? [session.track.video] : values;
}

List<AudioTrack> availableAudioTracks({required PlayerSessionState session}) {
  final values = session.tracks.audio
      .where((value) => value.id != 'auto' && value.id != 'no')
      .toList(growable: false);
  return values.isEmpty ? [session.track.audio] : values;
}

VideoTrack selectedVideoTrack({
  required PlayerSessionState session,
  required List<VideoTrack> tracks,
}) {
  return tracks.firstWhere(
    (value) => value == session.track.video,
    orElse: () => tracks.first,
  );
}

AudioTrack selectedAudioTrack({
  required PlayerSessionState session,
  required List<AudioTrack> tracks,
}) {
  return tracks.firstWhere(
    (value) => value == session.track.audio,
    orElse: () => tracks.first,
  );
}

String videoFitLabel({required BoxFit fit}) {
  return fit == BoxFit.contain ? '适应' : '填充';
}

String percentLabel({required double value}) {
  return '${(value * 100).round()}%';
}

String signedPercentLabel({required double value}) {
  final percentage = (value * 100).round();
  return '${percentage > 0 ? '+' : ''}$percentage%';
}

String decodeModeDescription({required PlayerDecodeMode value}) {
  return switch (value) {
    PlayerDecodeMode.automatic => '优先使用硬件解码，不支持时自动回退',
    PlayerDecodeMode.software => '兼容性更好，但更耗电且可能导致设备发热',
  };
}

String videoTrackLabel({required VideoTrack track}) {
  if (track.id == 'auto') {
    return '自动检测';
  }
  if (track.id == 'no') {
    return '已关闭';
  }
  final title = track.title?.trim();
  if (title != null && title.isNotEmpty) {
    return title;
  }
  if (track.w != null && track.h != null) {
    return '${track.w}×${track.h}';
  }
  final codec = track.codec?.trim();
  if (codec != null && codec.isNotEmpty) {
    return codec.toUpperCase();
  }
  return '视频轨 ${track.id}';
}

String? videoTrackDetails({required VideoTrack track}) {
  final values = <String>[];
  if (track.w != null && track.h != null) {
    values.add('${track.w}×${track.h}');
  }
  final codec = track.codec?.trim();
  if (codec != null && codec.isNotEmpty) {
    values.add(codec.toUpperCase());
  }
  if (track.fps != null) {
    values.add('${track.fps!.toStringAsFixed(1)} fps');
  }
  final decoder = track.decoder?.trim();
  if (decoder != null && decoder.isNotEmpty) {
    values.add(decoder);
  }
  return values.isEmpty ? null : values.toSet().join(' · ');
}

String audioTrackLabel({required AudioTrack track}) {
  if (track.id == 'auto') {
    return '自动检测';
  }
  if (track.id == 'no') {
    return '已关闭';
  }
  final title = track.title?.trim();
  if (title != null && title.isNotEmpty) {
    return title;
  }
  final language = track.language?.trim();
  if (language != null && language.isNotEmpty) {
    return language;
  }
  final codec = track.codec?.trim();
  if (codec != null && codec.isNotEmpty) {
    return codec.toUpperCase();
  }
  return '音频轨 ${track.id}';
}

String? audioTrackDetails({required AudioTrack track}) {
  final values = <String>[];
  final language = track.language?.trim();
  if (language != null && language.isNotEmpty) {
    values.add(language);
  }
  final codec = track.codec?.trim();
  if (codec != null && codec.isNotEmpty) {
    values.add(codec.toUpperCase());
  }
  if (track.channels != null && track.channels!.isNotEmpty) {
    values.add(track.channels!);
  } else if (track.channelscount != null) {
    values.add('${track.channelscount} 声道');
  }
  if (track.samplerate != null) {
    values.add('${(track.samplerate! / 1000).toStringAsFixed(1)} kHz');
  }
  final decoder = track.decoder?.trim();
  if (decoder != null && decoder.isNotEmpty) {
    values.add(decoder);
  }
  return values.isEmpty ? null : values.toSet().join(' · ');
}
