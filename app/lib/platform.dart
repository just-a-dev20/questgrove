import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Everything that needs the phone. Tests replace it.
abstract interface class PhonePlatform {
  Future<Directory> directory();
  Future<String?> readToken();
  Future<void> writeToken(String? token);
  Future<bool> askForNotifications();
  Future<void> schedule(List<({DateTime at, String title, String body})> list);
  Future<void> updateWidget(Map<String, String> data);
  Future<bool> canPinWidget();
  Future<void> pinWidget();
  Future<void> share(String text);
}

class RealPhone implements PhonePlatform {
  static const _appGroup = 'group.io.github.justadev20.questgrove';
  static const _tokenKey = 'session';
  final _secure = const FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );
  final _notifications = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  @override
  Future<Directory> directory() => getApplicationSupportDirectory();

  @override
  Future<String?> readToken() async {
    try {
      return await _secure.read(key: _tokenKey);
    } catch (e) {
      debugPrint('Secure storage: $e');
      return null;
    }
  }

  @override
  Future<void> writeToken(String? token) async {
    try {
      token == null
          ? await _secure.delete(key: _tokenKey)
          : await _secure.write(key: _tokenKey, value: token);
    } catch (e) {
      debugPrint('Secure storage: $e');
    }
  }

  Future<void> _init() async {
    if (_ready) return;
    tz.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      // Unknown zone name: times below are converted from local time anyway.
    }
    await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> askForNotifications() async {
    await _init();
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> schedule(
    List<({DateTime at, String title, String body})> list,
  ) async {
    await _init();
    await _notifications.cancelAll();
    for (final (id, n) in list.indexed) {
      await _notifications.zonedSchedule(
        id: id,
        title: n.title,
        body: n.body,
        scheduledDate: tz.TZDateTime.from(n.at, tz.local),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails('reminder', 'Daily reminder'),
          iOS: DarwinNotificationDetails(),
        ),
      );
    }
  }

  @override
  Future<void> updateWidget(Map<String, String> data) async {
    await HomeWidget.setAppGroupId(_appGroup);
    for (final MapEntry(:key, :value) in data.entries) {
      await HomeWidget.saveWidgetData<String>(key, value);
    }
    await HomeWidget.updateWidget(
      androidName: 'GroveWidgetProvider',
      iOSName: 'GroveWidget',
    );
  }

  @override
  Future<bool> canPinWidget() async =>
      Platform.isAndroid &&
      (await HomeWidget.isRequestPinWidgetSupported() ?? false);

  @override
  Future<void> pinWidget() =>
      HomeWidget.requestPinWidget(androidName: 'GroveWidgetProvider');

  @override
  Future<void> share(String text) =>
      SharePlus.instance.share(ShareParams(text: text));
}
