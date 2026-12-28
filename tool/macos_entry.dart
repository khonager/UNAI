import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:unai/main.dart' as app;

/// The distribution entry point uses the same home screen and storage as
/// flutter run. A launch check can observe rasterization without collecting
/// window contents, lesson details or a screenshot.
void main() {
  app.main();
  if (Platform.environment['UNAI_VERIFY_FRAME'] == '1') {
    WidgetsBinding.instance.waitUntilFirstFrameRasterized.then((_) {
      stdout.writeln('UNAI rendered its first frame');
    });
  }
}
