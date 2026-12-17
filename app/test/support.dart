import 'dart:io';

import 'package:flutter/services.dart';
import 'package:questgrove/platform.dart';

/// Real fonts, so that widths and line breaks are those of a phone.
Future<void> loadFonts() async {
  final material =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  for (final MapEntry(key: family, value: files) in {
    'Roboto': [
      '$material/Roboto-Regular.ttf',
      '$material/Roboto-Medium.ttf',
      '$material/Roboto-Bold.ttf',
    ],
    'MaterialIcons': ['$material/MaterialIcons-Regular.otf'],
    'Bricolage': ['assets/fonts/Bricolage.ttf'],
  }.entries) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(File(f).readAsBytes().then(ByteData.sublistView));
    }
    await loader.load();
  }
}

/// A phone without plugins.
class FakePhone implements PhonePlatform {
  FakePhone(this.dir);
  final Directory dir;
  String? token;
  Map<String, String> widgetData = {};
  List<({DateTime at, String title, String body})> reminders = [];
  final List<String> shared = [];

  @override
  Future<Directory> directory() async => dir;
  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> writeToken(String? value) async => token = value;
  @override
  Future<bool> askForNotifications() async => true;
  @override
  Future<void> schedule(
    List<({DateTime at, String title, String body})> list,
  ) async => reminders = list;
  @override
  Future<void> updateWidget(Map<String, String> data) async =>
      widgetData = data;
  @override
  Future<bool> canPinWidget() async => true;
  @override
  Future<void> pinWidget() async {}
  @override
  Future<void> share(String text) async => shared.add(text);
}
