import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Мелкие действия Android: ссылки, «Поделиться», место, память, сохранение файла.
const appChannel = MethodChannel('koeshelf/app');

/// Ссылки, с которыми приложение открыли: из мессенджера, браузера или командной строки.
final appLinks = StreamController<String>.broadcast();
String? _first;

/// Из уведомления Android нажали «Выйти из разговора» или приложение смахнули.
final callEnds = StreamController<void>.broadcast();

/// Ссылка, пришедшая раньше, чем появился экран.
String? takeFirstLink() {
  final l = _first;
  _first = null;
  return l;
}

void gotLink(String l) => appLinks.hasListener ? appLinks.add(l) : _first = l;

Future<void> listenLinks() async {
  if (!Platform.isAndroid) return;
  appChannel.setMethodCallHandler((c) async {
    if (c.method == 'link') gotLink('${c.arguments}');
    if (c.method == 'callLeave') callEnds.add(null);
  });
  final l = await appChannel.invokeMethod<String>('firstLink');
  if (l != null) gotLink(l);
}

/// Страница KoeShelf в настройках Android: там возвращают запрещённый доступ.
Future<void> openAppSettings() => appChannel.invokeMethod<void>('settings');

/// true — открылось системное окно «Поделиться», false — текст скопирован.
Future<bool> shareText(String text) async {
  if (Platform.isAndroid) {
    await appChannel.invokeMethod<void>('share', text);
    return true;
  }
  await Clipboard.setData(ClipboardData(text: text));
  return false;
}
