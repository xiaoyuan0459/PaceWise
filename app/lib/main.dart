import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pacebridge/app/app.dart';
import 'package:pacebridge/data/core.dart';
import 'package:pacebridge/src/rust/api/app.dart';
import 'package:pacebridge/src/rust/frb_generated.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RustLib.init();
  debugPrint('PaceWise: rust lib ready');
  try {
    final support = await getApplicationSupportDirectory();
    debugPrint('PaceWise: support=${support.path}');
    var appInfo = open(dataDir: '${support.path}/data');
    debugPrint(
      'PaceWise: opened schema=${appInfo.schemaVersion} ready=${appInfo.analyticsReady}',
    );
    if (!appInfo.analyticsReady) {
      runApp(const _PreparingApp());
      try {
        final computed = await recomputeAnalyticsAsync(windowDays: 365);
        debugPrint('PaceWise: analytics computed for $computed workouts');
        appInfo = info();
      } catch (error, stack) {
        debugPrint('PaceWise analytics failed: $error\n$stack');
      }
    }
    runApp(
      ProviderScope(
        overrides: [appInfoProvider.overrideWithValue(appInfo)],
        child: const PaceBridgeApp(),
      ),
    );
  } catch (error, stack) {
    debugPrint('PaceWise startup failed: $error\n$stack');
    runApp(_StartupError(error));
  }
}

class _PreparingApp extends StatelessWidget {
  const _PreparingApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError(this.error);

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Rust 内核启动失败：$error'),
          ),
        ),
      ),
    );
  }
}
