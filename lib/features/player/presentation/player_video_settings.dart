import 'package:flutter/foundation.dart';

enum PlayerDecodeMode { automatic, software }

extension PlayerDecodeModeLabel on PlayerDecodeMode {
  String get label => switch (this) {
    PlayerDecodeMode.automatic => '自动（优先硬解）',
    PlayerDecodeMode.software => '软件解码',
  };
}

@immutable
class VideoColorSettings {
  const VideoColorSettings({
    this.red = 1,
    this.green = 1,
    this.blue = 1,
    this.grayscale = 0,
    this.brightness = 0,
  });

  final double red;
  final double green;
  final double blue;
  final double grayscale;
  final double brightness;

  bool get isDefault => this == const VideoColorSettings();

  List<double> get matrix {
    final gray = grayscale.clamp(0, 1).toDouble();
    final inverseGray = 1 - gray;
    final redLuminance = 0.2126 * gray;
    final greenLuminance = 0.7152 * gray;
    final blueLuminance = 0.0722 * gray;
    final brightnessOffset =
        brightness.clamp(-0.5, 0.5).toDouble() * 255;

    return [
      red * (inverseGray + redLuminance),
      red * greenLuminance,
      red * blueLuminance,
      0,
      brightnessOffset,
      green * redLuminance,
      green * (inverseGray + greenLuminance),
      green * blueLuminance,
      0,
      brightnessOffset,
      blue * redLuminance,
      blue * greenLuminance,
      blue * (inverseGray + blueLuminance),
      0,
      brightnessOffset,
      0,
      0,
      0,
      1,
      0,
    ];
  }

  VideoColorSettings copyWith({
    double? red,
    double? green,
    double? blue,
    double? grayscale,
    double? brightness,
  }) {
    return VideoColorSettings(
      red: red ?? this.red,
      green: green ?? this.green,
      blue: blue ?? this.blue,
      grayscale: grayscale ?? this.grayscale,
      brightness: brightness ?? this.brightness,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is VideoColorSettings &&
        red == other.red &&
        green == other.green &&
        blue == other.blue &&
        grayscale == other.grayscale &&
        brightness == other.brightness;
  }

  @override
  int get hashCode => Object.hash(red, green, blue, grayscale, brightness);
}
