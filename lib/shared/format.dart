import 'package:intl/intl.dart';

import '../core/i18n.dart';
export '../core/i18n.dart' show plural;

String formatDuration(int? sec) {
  if (sec == null || sec <= 0) return '';
  final h = sec ~/ 3600, m = sec % 3600 ~/ 60, s = sec % 60;
  String z(int x) => x.toString().padLeft(2, '0');
  return h > 0 ? '$h:${z(m)}:${z(s)}' : '$m:${z(s)}';
}

String formatBytes(num b) {
  final u = [tr('Б'), tr('КБ'), tr('МБ'), tr('ГБ'), tr('ТБ')];
  var i = 0;
  var v = b.toDouble();
  while (v >= 1024 && i < u.length - 1) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(v < 10 && i > 0 ? 1 : 0).replaceAll('.', isEn ? '.' : ',')} ${u[i]}';
}

String formatAgo(DateTime? d) {
  if (d == null) return '';
  final x = DateTime.now().difference(d);
  if (x.inMinutes < 1) return tr('только что');
  if (x.inMinutes < 60) return tr('{0} назад', [plural(x.inMinutes, 'минуту', 'минуты', 'минут')]);
  if (x.inHours < 24) return tr('{0} назад', [plural(x.inHours, 'час', 'часа', 'часов')]);
  if (x.inDays < 7) return tr('{0} назад', [plural(x.inDays, 'день', 'дня', 'дней')]);
  return DateFormat(d.year == DateTime.now().year ? 'd MMMM' : 'd MMM y', lang).format(d);
}

String formatChapter(double d) => d == d.roundToDouble() ? '${d.toInt()}' : '$d';

/// 27.12.2026 13:42
String formatDate(DateTime d) {
  String z(int n) => '$n'.padLeft(2, '0');
  return '${z(d.day)}.${z(d.month)}.${d.year} ${z(d.hour)}:${z(d.minute)}';
}
