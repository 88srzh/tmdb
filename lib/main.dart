// Dart imports:
import 'dart:io';

// Flutter imports:
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Project imports:
import 'package:comics_db_app/configuration/configuration.dart';
import 'package:comics_db_app/ui/widgets/app/my_app.dart';

void main() async {
  if (Configuration.apiKey.isEmpty) {
    throw StateError('TMDB_API_KEY is not set: run with --dart-define-from-file=secrets.json (see README)');
  }
  FlutterError.onError = (FlutterErrorDetails details) {
    if (details.library == 'image resource service' && details.exception.toString().contains('404')) {
      if (kDebugMode) {
        print('Suppressed cachedNetworkImage exception');
        return;
      }
    }
    FlutterError.presentError(details);
    if (kReleaseMode) exit(1);
  };
  const app = MyApp();
  runApp(app);
}
