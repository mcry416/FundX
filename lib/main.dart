import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'common/util/fund_log.dart';
import 'common/util/network_probe.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FundLog.i('app starting');
  await NetworkProbe().run(reason: 'startup');
  FundLog.i('app ready, runApp');
  runApp(const ProviderScope(child: FundXApp()));
}
