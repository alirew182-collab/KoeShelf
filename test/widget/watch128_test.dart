import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/features/extensions/languages.dart';
import 'package:koeshelf/shared/widgets.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('полный экран видео не убирает страницу под ним', (t) async {
    final nav = GlobalKey<NavigatorState>();
    await t.pumpWidget(MaterialApp(navigatorKey: nav, home: const Text('страница сайта')));
    nav.currentState!.push(videoRoute(const Text('видео')));
    await t.pumpAndSettle();
    expect(find.text('видео'), findsOneWidget);
    // Обычная страница ушла бы со сцены, и сайт поставил бы видео на паузу.
    expect(find.text('страница сайта'), findsOneWidget);
    nav.currentState!.pop();
    await t.pumpAndSettle();
    expect(find.text('видео'), findsNothing);
  });

  test('дорожка в видео называется словами', () {
    expect(trackName(null, 'rus', '1'), 'Русский');
    expect(trackName('Тест: студия', 'jpn', '2'), 'Японский · Тест: студия');
    expect(trackName('Русский', 'ru', '1'), 'Русский');
    expect(trackName('Надписи', null, '3'), 'Надписи');
    expect(trackName(null, 'und', '4'), 'Дорожка 4');
    expect(trackName('', '', '5'), 'Дорожка 5');
  });
}
