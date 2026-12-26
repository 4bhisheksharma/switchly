import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/app/theme.dart';
import 'landing_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: family, value: file) in AppFonts.licenses.entries) {
      yield LicenseEntryWithLineBreaks([family], await rootBundle.loadString(file));
    }
  });
  runApp(const LandingApp());
  // The page is painted on a canvas, so screen readers and search need the text beside it.
  SemanticsBinding.instance.ensureSemantics();
}
