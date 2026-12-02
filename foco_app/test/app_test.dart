import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:foco_cm/main.dart';
import 'package:foco_cm/store.dart';

void main() {
  testWidgets('abre com as 3 prioridades e marca uma como feita', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    await tester.pumpWidget(FocoApp(store: store));
    await tester.pump();
    expect(find.text('Foco CM'), findsOneWidget);
    expect(find.text('As 3 de hoje'), findsOneWidget);
    expect(find.text('Uma ação que gere dinheiro hoje'), findsOneWidget);
    await tester.tap(find.text('Feito').first);
    await tester.pump();
    expect(store.hoje.feitas, 1);
    await tester.pump(const Duration(seconds: 5));
  });

  test('sequência conta dias com 2+ feitas', () async {
    SharedPreferences.setMockInitialValues({});
    final s = Store();
    await s.load();
    final hoje = DateTime.now();
    for (var i = 1; i <= 3; i++) {
      final d = s.dia(keyOf(hoje.subtract(Duration(days: i))));
      d.prioridades = [Prioridade(texto: 'a', feito: true), Prioridade(texto: 'b', feito: true)];
    }
    expect(s.placar().streak, 3);
    expect(s.placar().pontos, 6);
  });

  test('adiar leva para amanhã no topo e conta', () async {
    SharedPreferences.setMockInitialValues({});
    final s = Store();
    await s.load();
    final n = await s.adiar(0);
    expect(n, 1);
    final amanha = s.dia(keyOf(DateTime.now().add(const Duration(days: 1))));
    expect(amanha.prioridades.first.texto, 'Preencher minhas metas no Foco CM');
    expect(s.hoje.prioridades.length, 2);
  });
}
