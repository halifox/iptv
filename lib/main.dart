import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iptv/features/channels/presentation/iptv_page.dart';
import 'package:iptv/shared/application/shared_preferences_provider.dart';
import 'package:iptv/shared/presentation/app_theme.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  await LiquidGlassWidgets.initialize();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  final sharedPreferences = await SharedPreferences.getInstance();
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  });
  runApp(
    LiquidGlassWidgets.wrap(
      adaptiveQuality: true,
      child: ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        ],
        retry: (retryCount, error) => null,
        child: const IptvApp(),
      ),
    ),
  );
}

class IptvApp extends HookConsumerWidget {
  const IptvApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CupertinoApp(
      debugShowCheckedModeBanner: false,
      title: 'IPTV',
      theme: AppTheme.dark(),
      home: const IptvPage(),
    );
  }
}
