import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'push/channel.dart';
import 'push/push.dart';

Future<void> main() async {
  registerFynonaLicenses();
  PushRegistrar push = const NoopPushRegistrar();
  if (pushChannelDefine.isNotEmpty) {
    WidgetsFlutterBinding.ensureInitialized();
    push = await choosePushRegistrar();
  }
  runApp(
    ProviderScope(
      overrides: [pushRegistrarProvider.overrideWithValue(push)],
      child: const FynonaApp(),
    ),
  );
}
