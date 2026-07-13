import 'package:flutter/cupertino.dart';

abstract final class AppTheme {
  static const accent = Color(0xFF64D2FF);

  static CupertinoThemeData dark() {
    return const CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: accent,
      scaffoldBackgroundColor: Color(0xFF05070C),
      barBackgroundColor: Color(0xCC10141C),
      textTheme: CupertinoTextThemeData(
        textStyle: TextStyle(color: CupertinoColors.white),
      ),
    );
  }
}
