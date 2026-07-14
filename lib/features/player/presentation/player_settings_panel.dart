import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/player/application/player_session_provider.dart';
import 'package:iptv/features/player/domain/player_settings.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit/media_kit.dart';

class PlayerSettingsPanel extends HookConsumerWidget {
  const PlayerSettingsPanel({super.key});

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
    final notifier = ref.read(playerSessionProvider.notifier);
    final settingsAreDefault =
        session.videoFit == BoxFit.contain &&
        session.decodeMode == PlayerDecodeMode.automatic &&
        videoTrack.id == 'auto' &&
        audioTrack.id == 'auto' &&
        session.colorSettings.isDefault;

    return GlassContainer(
      width: 300,
      useOwnLayer: true,
      quality: .premium,
      margin: EdgeInsets.zero,
      shape: const LiquidRoundedSuperellipse(borderRadius: 26),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 22,
          children: [
            SettingsChoiceSection<BoxFit>(
              title: '画面比例',
              values: const [BoxFit.contain, BoxFit.cover],
              selectedValue: session.videoFit,
              labelBuilder: ({required BoxFit value}) =>
                  videoFitLabel(fit: value),
              onSelected: (value) => notifier.setVideoFit(value: value),
            ),
            SettingsChoiceSection<VideoTrack>(
              title: '视频轨',
              values: videoTracks,
              selectedValue: videoTrack,
              labelBuilder: ({required VideoTrack value}) =>
                  videoTrackLabel(track: value),
              onSelected: (value) => notifier.setVideoTrack(value: value),
            ),
            SettingsChoiceSection<AudioTrack>(
              title: '音频轨',
              values: audioTracks,
              selectedValue: audioTrack,
              labelBuilder: ({required AudioTrack value}) =>
                  audioTrackLabel(track: value),
              onSelected: (value) => notifier.setAudioTrack(value: value),
            ),
            SettingsChoiceSection<PlayerDecodeMode>(
              title: '解码方式',
              values: kIsWeb
                  ? const [PlayerDecodeMode.automatic]
                  : PlayerDecodeMode.values,
              selectedValue: kIsWeb
                  ? PlayerDecodeMode.automatic
                  : session.decodeMode,
              labelBuilder: ({required PlayerDecodeMode value}) =>
                  kIsWeb ? '浏览器自动' : value.label,
              onSelected: kIsWeb
                  ? null
                  : (value) => notifier.setDecodeMode(value: value),
            ),
            SettingsAdjustmentSection(
              title: '红色调节',
              value: colorPercentLabel(value: session.colorSettings.red),
              sliderValue: colorPercentValue(
                value: session.colorSettings.red,
              ),
              min: 0,
              max: 100,
              divisions: 100,
              activeColor: CupertinoColors.systemRed,
              onChanged: (value) => notifier.setColorSettings(
                value: session.colorSettings.copyWith(
                  red: colorFromPercent(value: value),
                ),
              ),
            ),
            SettingsAdjustmentSection(
              title: '绿色调节',
              value: colorPercentLabel(value: session.colorSettings.green),
              sliderValue: colorPercentValue(
                value: session.colorSettings.green,
              ),
              min: 0,
              max: 100,
              divisions: 100,
              activeColor: CupertinoColors.systemGreen,
              onChanged: (value) => notifier.setColorSettings(
                value: session.colorSettings.copyWith(
                  green: colorFromPercent(value: value),
                ),
              ),
            ),
            SettingsAdjustmentSection(
              title: '蓝色调节',
              value: colorPercentLabel(value: session.colorSettings.blue),
              sliderValue: colorPercentValue(
                value: session.colorSettings.blue,
              ),
              min: 0,
              max: 100,
              divisions: 100,
              activeColor: CupertinoColors.systemBlue,
              onChanged: (value) => notifier.setColorSettings(
                value: session.colorSettings.copyWith(
                  blue: colorFromPercent(value: value),
                ),
              ),
            ),
            SettingsAdjustmentSection(
              title: '灰度调节',
              value: percentLabel(value: session.colorSettings.grayscale),
              sliderValue: unitIntervalValue(
                value: session.colorSettings.grayscale,
              ),
              min: 0,
              max: 1,
              divisions: 100,
              activeColor: CupertinoColors.systemGrey,
              onChanged: (value) => notifier.setColorSettings(
                value: session.colorSettings.copyWith(grayscale: value),
              ),
            ),
            SettingsAdjustmentSection(
              title: '亮度调节',
              value: brightnessPercentLabel(
                value: session.colorSettings.brightness,
              ),
              sliderValue: brightnessPercentValue(
                value: session.colorSettings.brightness,
              ),
              min: 0,
              max: 100,
              divisions: 100,
              activeColor: CupertinoColors.white,
              onChanged: (value) => notifier.setColorSettings(
                value: session.colorSettings.copyWith(
                  brightness: brightnessFromPercent(value: value),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: GlassChip(
                label: '恢复默认设置',
                icon: const Icon(CupertinoIcons.arrow_counterclockwise),
                useOwnLayer: true,
                onTap: settingsAreDefault ? null : notifier.resetSettings,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

typedef SettingsLabelBuilder<T> = String Function({required T value});

class SettingsChoiceSection<T> extends StatelessWidget {
  const SettingsChoiceSection({
    required this.title,
    required this.values,
    required this.selectedValue,
    required this.labelBuilder,
    required this.onSelected,
    super.key,
  });

  final String title;
  final List<T> values;
  final T selectedValue;
  final SettingsLabelBuilder<T> labelBuilder;
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        SettingsSectionTitle(title: title),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            spacing: 8,
            children: [
              for (final value in values)
                GlassChip(
                  label: labelBuilder(value: value),
                  selected: value == selectedValue,
                  selectedColor: CupertinoColors.activeBlue.withValues(
                    alpha: 0.42,
                  ),
                  useOwnLayer: true,
                  quality: .minimal,
                  onTap: onSelected == null
                      ? null
                      : () => onSelected!(value),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class SettingsAdjustmentSection extends StatelessWidget {
  const SettingsAdjustmentSection({
    required this.title,
    required this.value,
    required this.sliderValue,
    required this.min,
    required this.max,
    required this.divisions,
    required this.activeColor,
    required this.onChanged,
    super.key,
  });

  final String title;
  final String value;
  final double sliderValue;
  final double min;
  final double max;
  final int divisions;
  final Color activeColor;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        SettingsSectionTitle(title: title, value: value),
        GlassSlider(
          useOwnLayer: true,
          quality: .premium,
          value: sliderValue,
          min: min,
          max: max,
          divisions: divisions,
          label: value,
          activeColor: activeColor,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class SettingsSectionTitle extends StatelessWidget {
  const SettingsSectionTitle({
    required this.title,
    this.value,
    super.key,
  });

  final String title;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        if (value case final currentValue?)
          Text(
            currentValue,
            style: const TextStyle(
              fontSize: 13,
              color: CupertinoColors.systemGrey2,
            ),
          ),
      ],
    );
  }
}

List<VideoTrack> availableVideoTracks({required PlayerSessionState session}) {
  final values = session.tracks.video
      .where((value) => value.id != 'no')
      .toList(growable: false);
  return values.isEmpty ? [session.track.video] : values;
}

List<AudioTrack> availableAudioTracks({required PlayerSessionState session}) {
  final values = session.tracks.audio
      .where((value) => value.id != 'no')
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
  return '${(unitIntervalValue(value: value) * 100).round()}%';
}

double unitIntervalValue({required double value}) {
  return value.clamp(0, 1).toDouble();
}

double colorPercentValue({required double value}) {
  return value.clamp(0, 2).toDouble() * 50;
}

double colorFromPercent({required double value}) {
  return value.clamp(0, 100).toDouble() / 50;
}

String colorPercentLabel({required double value}) {
  return '${colorPercentValue(value: value).round()}%';
}

double brightnessPercentValue({required double value}) {
  return 50 + value.clamp(-0.5, 0.5).toDouble() * 100;
}

double brightnessFromPercent({required double value}) {
  return (value.clamp(0, 100).toDouble() - 50) / 100;
}

String brightnessPercentLabel({required double value}) {
  return '${brightnessPercentValue(value: value).round()}%';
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
