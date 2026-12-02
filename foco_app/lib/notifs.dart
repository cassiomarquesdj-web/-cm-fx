import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'store.dart';

/// Cobranças: notificações locais do sistema (iPhone, Mac, Windows, Android).
/// Tudo é agendado no próprio aparelho, então chegam mesmo com o app fechado
/// e sem internet. A agenda é refeita a cada mudança nos dados, para que o
/// texto de cada cobrança fale do que está realmente pendente.
class Notifs {
  static final _p = FlutterLocalNotificationsPlugin();
  static bool _ok = false;
  static const _timerId = 9000;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails('cobrancas', 'Cobranças',
        channelDescription: 'Plano do dia, checagens e prestação de contas',
        importance: Importance.high,
        priority: Priority.high),
    iOS: DarwinNotificationDetails(
        presentAlert: true, presentBanner: true, presentList: true, presentSound: true),
    macOS: DarwinNotificationDetails(
        presentAlert: true, presentBanner: true, presentList: true, presentSound: true),
    windows: WindowsNotificationDetails(),
  );

  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      var nome = 'America/Sao_Paulo';
      try {
        nome = await FlutterTimezone.getLocalTimezone();
      } catch (_) {}
      try {
        tz.setLocalLocation(tz.getLocation(nome));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
      }
      const darwin = DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false);
      await _p.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: darwin,
        macOS: darwin,
        windows: WindowsInitializationSettings(
            appName: 'Foco CM',
            appUserModelId: 'MarquesLab.FocoCM.App.1',
            guid: '6f1c2a8e-4b7d-4e0a-9c3f-2d5b8e7a1f40'),
      ));
      _ok = true;
    } catch (e) {
      debugPrint('Foco CM: notificações indisponíveis ($e)');
    }
  }

  /// Pede permissão ao sistema. Retorna true se liberado (ou se não precisa).
  static Future<bool> pedirPermissao() async {
    if (!_ok) return false;
    try {
      final ios = _p.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, badge: true, sound: true) ?? false;
      }
      final mac = _p.resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>();
      if (mac != null) {
        return await mac.requestPermissions(alert: true, badge: true, sound: true) ?? false;
      }
      final and = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (and != null) return await and.requestNotificationsPermission() ?? false;
    } catch (e) {
      debugPrint('Foco CM: permissão ($e)');
    }
    return true;
  }

  static Future<void> agora(String titulo, String corpo) async {
    if (!_ok) return;
    try {
      await _p.show(8999, titulo, corpo, _details);
    } catch (_) {}
  }

  static Future<void> _agendar(int id, String titulo, String corpo, DateTime quando) async {
    final t = tz.TZDateTime(tz.local, quando.year, quando.month, quando.day, quando.hour, quando.minute);
    if (!t.isAfter(tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5)))) return;
    try {
      await _p.zonedSchedule(id, titulo, corpo, t, _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle);
    } catch (e) {
      debugPrint('Foco CM: não agendou $id ($e)');
    }
  }

  static DateTime _em(DateTime dia, String hhmm) {
    final p = hhmm.split(':');
    final h = int.tryParse(p.isNotEmpty ? p[0] : '') ?? 0;
    final m = int.tryParse(p.length > 1 ? p[1] : '') ?? 0;
    return DateTime(dia.year, dia.month, dia.day, h, m);
  }

  static String _lista(Dia d) {
    final abertas = d.prioridades.where((p) => !p.feito).toList();
    if (abertas.isEmpty) return '';
    var i = 0;
    return abertas.take(3).map((p) => '${++i}) ${p.texto}').join('  ');
  }

  // ---------- timer de foco ----------
  static Future<void> agendarFimDoBloco(DateTime fim, String corpo) =>
      _agendar(_timerId, 'Foco CM · bloco concluído', corpo, fim);

  static Future<void> cancelarBloco() async {
    if (!_ok) return;
    try {
      await _p.cancel(_timerId);
    } catch (_) {}
  }

  /// Refaz toda a agenda dos próximos 7 dias (fica abaixo do limite de 64 do iOS).
  static Future<void> reagendar(Store s) async {
    if (!_ok) return;
    try {
      final pendTimer = (await _p.pendingNotificationRequests()).any((r) => r.id == _timerId);
      if (pendTimer) {
        // Cancela tudo menos o timer de foco em andamento.
        for (final r in await _p.pendingNotificationRequests()) {
          if (r.id != _timerId) await _p.cancel(r.id);
        }
      } else {
        await _p.cancelAll();
      }
    } catch (_) {}
    final c = s.cobrancas;
    if (!c.ativas) return;

    final hoje = DateTime.now();
    final pl = s.placar();
    for (var i = 0; i < 7; i++) {
      final dia = DateTime(hoje.year, hoje.month, hoje.day).add(Duration(days: i));
      final k = keyOf(dia);
      final d = s.diaSeExiste(k) ?? Dia();
      final lista = _lista(d);
      final base = 100 + i * 10;

      // 1) Plano do dia
      await _agendar(
          base,
          'Plano de hoje',
          d.prioridades.isEmpty
              ? 'Defina suas 3 prioridades agora. Uma tem que gerar dinheiro. Abra o Foco CM.'
              : 'Hoje: $lista. Comece pelo primeiro passo da nº 1 agora.',
          _em(dia, c.plano));

      // 2) Checagem da tarde (seg a sex)
      if (dia.weekday <= 5) {
        final abertas = d.prioridades.where((p) => !p.feito).toList();
        final corpo = (i == 0 && d.prioridades.isNotEmpty && abertas.isEmpty)
            ? 'As 3 já foram. Dia ganho. Se sobrar energia, adianta amanhã.'
            : abertas.isNotEmpty
                ? '${d.feitas}/3 feitas. Próxima: ${abertas.first.texto}.'
                    '${abertas.first.passo.isNotEmpty ? ' Primeiro passo: ${abertas.first.passo}.' : ''}'
                    ' Bloco de 25 min AGORA.'
                : 'Quantas das 3 já foram? Abra o Foco CM e comece um bloco de 25 min.';
        await _agendar(base + 1, 'Checagem: e aí?', corpo, _em(dia, c.checagem));
      }

      // 3) Prestação de contas
      final faltam = d.prioridades.where((p) => !p.feito).length;
      await _agendar(
          base + 2,
          'Prestação de contas',
          (i == 0 && d.prioridades.isNotEmpty)
              ? '${d.feitas}/${d.prioridades.length} feitas · sequência ${pl.streak} dias. '
                  '${faltam > 0 ? 'Faltam $faltam: marque o que fez ou adie com motivo.' : 'Escreva o relatório e planeje amanhã.'}'
              : 'Marque o que fez, adie o que não fez e escreva o relatório. Sem relatório, o dia não conta.',
          _em(dia, c.contas));

      // 4) Insistência noturna se o dia está fraco
      if (i == 0 && d.prioridades.isNotEmpty && d.feitas < 2) {
        await _agendar(base + 3, 'Ainda dá tempo',
            'Só ${d.feitas} feita(s). Faça 25 min da mais fácil antes de dormir para não zerar a sequência.',
            _em(dia, '22:30'));
      }

      // 5) Revisão semanal (domingo)
      if (dia.weekday == DateTime.sunday) {
        final ini = dia.subtract(const Duration(days: 6));
        var feitas = 0, total = 0, foco = 0;
        for (var j = 0; j < 7; j++) {
          final dd = s.diaSeExiste(keyOf(ini.add(Duration(days: j))));
          if (dd == null) continue;
          feitas += dd.feitas;
          total += dd.prioridades.length;
          foco += dd.focoMin;
        }
        await _agendar(
            base + 4,
            'Revisão da semana',
            i == 0
                ? 'Semana: $feitas/$total prioridades, $foco min de foco, R\$ ${s.rendaDoMes.toStringAsFixed(0)} no mês. Planeje as 3 de segunda.'
                : 'Hora da revisão: veja seu placar da semana e defina as 3 de segunda.',
            _em(dia, c.semanal));
      }

      // 6) Horário de cada prioridade (hoje e amanhã)
      if (i <= 1) {
        for (var j = 0; j < d.prioridades.length && j < 5; j++) {
          final p = d.prioridades[j];
          if (p.feito || p.hora.isEmpty) continue;
          await _agendar(base + 5 + j, 'Hora de: ${p.texto}',
              p.passo.isNotEmpty ? 'Primeiro passo: ${p.passo}' : 'Comece agora. 25 minutos.', _em(dia, p.hora));
        }
      }
    }

    // 7) Prazos: 3 dias antes, véspera e no dia, às 09:00
    var id = 300;
    for (final z in s.prazos) {
      final data = dayOf(z.data);
      for (final antes in [3, 1, 0]) {
        if (id > 340) break;
        final quando = DateTime(data.year, data.month, data.day, 9).subtract(Duration(days: antes));
        if (quando.difference(hoje).inDays > 30) continue;
        await _agendar(
            id++,
            antes == 0 ? 'Prazo HOJE: ${z.titulo}' : 'Prazo em $antes dia(s): ${z.titulo}',
            antes == 0 ? '${z.tipo}. Entregue hoje.' : '${z.tipo}. Coloque nas prioridades de hoje.',
            quando);
      }
    }
  }
}
