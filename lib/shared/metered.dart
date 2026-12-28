import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../core/i18n.dart';
import 'format.dart';
import 'widgets.dart';

/// Перед большой загрузкой: есть ли сеть и не платная ли она.
Future<bool> mayDownload(BuildContext context, int bytes) async {
  final net = await Connectivity().checkConnectivity();
  if (!context.mounted) return false;
  if (net.isEmpty || net.every((x) => x == ConnectivityResult.none)) {
    toast(context, tr('Нет соединения с интернетом.'));
    return false;
  }
  if (net.contains(ConnectivityResult.wifi) || net.contains(ConnectivityResult.ethernet)) return true;
  return confirm(
    context,
    tr('Вы не в Wi-Fi'),
    tr('Скачать {0} через мобильную сеть? Оператор может взять за это деньги.', [formatBytes(bytes)]),
    action: tr('Скачать'),
  );
}
