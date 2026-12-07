import 'dart:io';

import 'package:meter_readings/meter_readings.dart';

/// Точка входу консольного застосунку: лише передає аргументи в [runCli].
Future<void> main(List<String> arguments) async {
  exitCode = await runCli(arguments);
}
