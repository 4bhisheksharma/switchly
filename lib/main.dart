// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'core/app/app.dart';
import 'core/platform/qs_channel.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(SwitchlyApp(channel: QsChannel()));
}

// flutter build appbundle --flavor play --release
// flutter build apk --flavor github --release