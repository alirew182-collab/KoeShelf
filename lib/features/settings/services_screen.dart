import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import '../reader/translate.dart';
import '../rooms/call.dart' show turnServer;
import '../spaces/spaces.dart' show defaultRelays;
import '../speech/speech.dart';

/// Сервис, с которым работает приложение: зачем он, что получает и сколько стоит.
class _Service {
  const _Service(
    this.icon,
    this.name,
    this.why,
    this.sends,
    this.cost,
    this.limits,
    this.state, {
    this.check,
    this.open,
  });
  final IconData icon;
  final String name, why, sends, cost, limits, state;
  final Future<void> Function()? check;
  final String? open;
}

/// Все внешние сервисы на одном экране. Проверка — настоящий запрос, время измерено.
class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen({super.key});
  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  /// Итог проверки: удачно ли и словами.
  final _results = <String, (bool, String)>{};
  final _busy = <String>{};

  Future<void> _check(_Service s) async {
    setState(() => _busy.add(s.name));
    final clock = Stopwatch()..start();
    (bool, String) r;
    try {
      await s.check!().timeout(const Duration(seconds: 25));
      r = (true, tr('Отвечает, {0} мс', [clock.elapsedMilliseconds]));
    } on TimeoutException {
      r = (false, tr('Не ответил за 25 секунд. Проверьте интернет и попробуйте позже.'));
    } catch (e) {
      r = (false, errorText(e));
    }
    if (!mounted) return;
    setState(() {
      _busy.remove(s.name);
      _results[s.name] = r;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider), dio = ref.read(dioProvider), t = Theme.of(context);
    final voices = ref.watch(voicePackProvider);
    Future<void> get(String url) => dio.get<Object?>(
      url,
      options: Options(responseType: ResponseType.plain, headers: {'Accept': '*/*'}),
    );
    final free = tr('Бесплатно'), noKey = tr('Работает без ключа');
    final list = [
      _Service(
        Icons.menu_book_outlined,
        'Shikimori',
        tr('Каталог, русские названия и описания, аниме'),
        tr('Названия, которые вы ищете'),
        free,
        tr('Частые запросы ждут своей очереди'),
        noKey,
        check: () => get('https://shikimori.io/api/genres'),
      ),
      _Service(
        Icons.auto_stories_outlined,
        'MangaDex',
        tr('Каталог и главы для чтения'),
        tr('Названия и номера глав, которые вы открываете'),
        free,
        tr('Часть глав есть только на сайте издателя'),
        noKey,
        check: () => get('https://api.mangadex.org/ping'),
      ),
      _Service(
        Icons.extension_outlined,
        tr('Источники'),
        tr('Каталоги и главы сайтов, которые вы подключили сами'),
        tr('Запросы идут прямо на сайты этих источников'),
        free,
        tr('Расширения пишут другие люди, приложение их не проверяет'),
        tr('Подключаются в «Читать» → «Подключить сайт»'),
        open: '/sources',
      ),
      _Service(
        Icons.smart_display_outlined,
        'YouTube',
        tr('Озвучки, каналы и плеер'),
        tr('Запросы и видео, которые вы открываете'),
        free,
        tr('Скачивать видео нельзя: таковы правила YouTube'),
        s.youtubeKey.isEmpty ? noKey : tr('Подключён ключ'),
        check: () => get(
          'https://www.youtube.com/oembed?format=json&url=https%3A%2F%2Fwww.youtube.com%2Fwatch%3Fv%3DjNQXAC9IVRw',
        ),
      ),
      _Service(
        Icons.auto_awesome_outlined,
        tr('Нейросеть'),
        tr('Узнаёт названия, советует и переводит'),
        tr('Ваш вопрос и названия, при переводе — текст страниц. Картинки не отправляются'),
        tr('У Google есть бесплатный предел, другие сервисы могут брать деньги'),
        tr('При исчерпанном пределе ответит позже'),
        s.aiReady
            ? tr('Подключена')
            : s.aiPossible
            ? tr('Выключена')
            : tr('Не подключена'),
        check: s.aiReady ? ref.read(aiProvider).check : null,
      ),
      _Service(
        Icons.translate_rounded,
        tr('Переводчик на устройстве'),
        tr('Переводит страницы без интернета'),
        tr('Ничего'),
        free,
        tr('Только русский и английский'),
        s.hasDevice('en-ru') || s.hasDevice('ru-en') ? tr('Скачан') : tr('Не скачан'),
        check: s.hasDevice('en-ru')
            ? () => ref.read(deviceTranslatorProvider).translate({0: 'Hello!'}, 'en-ru')
            : s.hasDevice('ru-en')
            ? () => ref.read(deviceTranslatorProvider).translate({0: 'Привет!'}, 'ru-en')
            : null,
      ),
      _Service(
        Icons.record_voice_over_outlined,
        tr('Голоса'),
        tr('Чтение вслух и студия без интернета'),
        tr('Ничего'),
        free,
        tr('На слабом телефоне готовит речь медленнее'),
        voices.ready ? tr('Скачаны') : tr('Работают голоса устройства'),
        open: '/voices',
      ),
      _Service(
        Icons.dns_outlined,
        tr('Связь серверов'),
        tr('Передаёт зашифрованные сообщения ваших серверов и комнат'),
        tr('Только шифр: прочитать его эти узлы не могут, но видят ваш сетевой адрес'),
        free,
        tr('Узлы держат добровольцы: они могут закрыться или ограничить частоту'),
        tr('Узлов в списке: {0}', [defaultRelays.length]),
        check: () async {
          // Достаточно одного живого узла: приложение пользуется всеми сразу.
          final ws = await Future.any([
            for (final r in defaultRelays) WebSocket.connect(r).timeout(const Duration(seconds: 10)),
          ]);
          await ws.close();
        },
      ),
      _Service(
        Icons.call_outlined,
        tr('Голосовой разговор'),
        tr('Помогает устройствам найти друг друга'),
        tr('Ваш сетевой адрес узнают Cloudflare, Google и участники разговора. Звук туда не идёт'),
        free,
        tr('До шести человек. В строгих сетях может не соединиться'),
        turnServer(s.raw) == null ? tr('Соединение напрямую') : tr('Подключён свой сервер'),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(tr('Подключённые сервисы'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(pagePadding(context), 8, pagePadding(context), 32),
        children: [
          Text(
            tr(
              'Само приложение ничего платного не подключает. «Проверить» отправляет один настоящий запрос.',
            ),
          ),
          const SizedBox(height: 12),
          for (final x in list)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ExpansionTile(
                leading: Icon(x.icon),
                title: Text(x.name),
                subtitle: Text(
                  _results[x.name]?.$2 ?? x.state,
                  style: _results[x.name]?.$1 == false ? TextStyle(color: t.colorScheme.error) : null,
                ),
                shape: const Border(),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                children: [
                  for (final (k, v) in [
                    (tr('Зачем'), x.why),
                    (tr('Что отправляется'), x.sends),
                    (tr('Стоимость'), x.cost),
                    (tr('Ограничения'), x.limits),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '$k: ',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            TextSpan(text: v),
                          ],
                        ),
                      ),
                    ),
                  if (x.check != null)
                    FilledButton.tonal(
                      onPressed: _busy.contains(x.name) ? null : () => _check(x),
                      child: Text(_busy.contains(x.name) ? tr('Проверяю…') : tr('Проверить')),
                    ),
                  if (x.open != null)
                    TextButton(onPressed: () => context.push(x.open!), child: Text(tr('Открыть'))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
