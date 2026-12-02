import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'notifs.dart';
import 'store.dart';

const ink = Color(0xFF101418);
const sun = Color(0xFFFFD84A);
const ok = Color(0xFF1D7A4B);
const late = Color(0xFFC2410C);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = Store();
  await store.load();
  await Notifs.init();
  await store.trazerPendencias();
  runApp(FocoApp(store: store));
}

class FocoApp extends StatelessWidget {
  const FocoApp({super.key, required this.store});
  final Store store;

  ThemeData _tema(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: ink,
      brightness: b,
      primary: dark ? const Color(0xFFEEF1F4) : ink,
      onPrimary: dark ? ink : Colors.white,
      secondary: sun,
      surface: dark ? ink : Colors.white,
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: scheme.surface,
      cardTheme: CardTheme(
        elevation: 0,
        color: dark ? const Color(0xFF171E25) : const Color(0xFFF4F6F8),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(4))),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            minimumSize: const Size(44, 44),
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(4)))),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            minimumSize: const Size(44, 44),
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(4)))),
      ),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Foco CM',
        debugShowCheckedModeBanner: false,
        theme: _tema(Brightness.light),
        darkTheme: _tema(Brightness.dark),
        home: Home(store: store),
      );
}

class Home extends StatefulWidget {
  const Home({super.key, required this.store});
  final Store store;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  Store get s => widget.store;
  Timer? _debounce;
  bool _permitido = true;

  // timer de foco
  int _min = 25;
  bool _pausa = false;
  int _restante = 25 * 60;
  DateTime? _fim;
  Timer? _tick;
  final _rel = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    s.addListener(_mudou);
    _rel.text = s.hoje.relatorio;
    _tick = Timer.periodic(const Duration(milliseconds: 500), (_) => _atualizarTimer());
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final p = await Notifs.pedirPermissao();
      if (mounted) setState(() => _permitido = p);
      await Notifs.reagendar(s);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    s.removeListener(_mudou);
    _tick?.cancel();
    _debounce?.cancel();
    _rel.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed) {
      s.trazerPendencias().then((_) => Notifs.reagendar(s));
      _atualizarTimer();
      setState(() {});
    }
  }

  void _mudou() {
    if (mounted) setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () => Notifs.reagendar(s));
  }

  void _toast(String m) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));
  }

  // ---------- timer ----------
  void _atualizarTimer() {
    if (_fim == null) return;
    final r = _fim!.difference(DateTime.now()).inSeconds;
    if (r <= 0) {
      final eraPausa = _pausa;
      final min = _min;
      _fim = null;
      if (!eraPausa) {
        s.somarFoco(min);
        HapticFeedback.heavyImpact();
        _toast('Bloco de $min min concluído. Marque o que fez e faça 5 min de pausa.');
        _config(5, true);
      } else {
        _toast('Pausa acabou. Volta pro foco.');
        _config(25, false);
      }
    } else if (mounted) {
      setState(() => _restante = r);
    }
  }

  void _config(int min, bool pausa) {
    Notifs.cancelarBloco();
    setState(() {
      _min = min;
      _pausa = pausa;
      _restante = min * 60;
      _fim = null;
    });
  }

  void _startStop() {
    if (_fim != null) {
      Notifs.cancelarBloco();
      setState(() => _fim = null);
    } else {
      final fim = DateTime.now().add(Duration(seconds: _restante));
      setState(() => _fim = fim);
      Notifs.agendarFimDoBloco(
          fim,
          _pausa
              ? 'Pausa acabou. Volta pro foco agora.'
              : 'Bloco de $_min min concluído. Abra o Foco CM e marque o que fez.');
    }
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    final pl = s.placar();
    final hoje = s.hoje;
    final agora = DateTime.now();
    const dias = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];
    const meses = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Foco CM',
                          style: t.displaySmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -1)),
                      Text('${dias[agora.weekday - 1]}, ${agora.day} de ${meses[agora.month - 1]}',
                          style: t.bodyMedium),
                    ]),
                  ),
                  IconButton(
                    tooltip: 'Metas e cobranças',
                    icon: const Icon(Icons.tune),
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => Ajustes(store: s))),
                  ),
                ]),
                const SizedBox(height: 14),
                _placar(pl, hoje),
                if (!_permitido) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.notifications_off, color: late),
                      title: const Text('Cobranças desligadas'),
                      subtitle: const Text('Libere as notificações do Foco CM nos Ajustes do sistema.'),
                      trailing: TextButton(
                          onPressed: () async {
                            final p = await Notifs.pedirPermissao();
                            setState(() => _permitido = p);
                          },
                          child: const Text('Tentar')),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                _titulo('As 3 de hoje'),
                ..._prioridades(hoje),
                const SizedBox(height: 24),
                _timer(),
                const SizedBox(height: 16),
                _dinheiro(),
                const SizedBox(height: 24),
                _titulo('Sequência (10 semanas)'),
                _parede(),
                const SizedBox(height: 24),
                _titulo('Prazos'),
                ..._prazos(),
                const SizedBox(height: 24),
                _titulo('Fim do dia'),
                TextField(
                  controller: _rel,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                      labelText: 'Relatório', hintText: 'feito: 1, 3\nnão feito: 2 — motivo\namanhã: …'),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                      onPressed: () {
                        s.salvarRelatorio(_rel.text.trim());
                        FocusScope.of(context).unfocus();
                        _toast('Relatório salvo.');
                      },
                      child: const Text('Salvar relatório')),
                ),
                if (s.acordar.isNotEmpty || s.dormir.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Acordar até ${s.acordar.isEmpty ? '—' : s.acordar} · dormir até ${s.dormir.isEmpty ? '—' : s.dormir}',
                      style: t.bodySmall),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _titulo(String x) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(x, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      );

  Widget _placar(Placar pl, Dia hoje) {
    Widget n(String v, String l) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(
                child: Text(v,
                    style: const TextStyle(
                        fontSize: 44, fontWeight: FontWeight.w800, color: ink, height: 1, letterSpacing: -1.5))),
            const SizedBox(height: 4),
            Text(l, style: const TextStyle(color: ink, fontWeight: FontWeight.w600, fontSize: 13)),
          ]),
        );
    final total = hoje.prioridades.length < 3 ? 3 : hoje.prioridades.length;
    return Container(
      color: sun,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          n('${pl.streak}', 'dias seguidos'),
          n('${pl.hoje}/$total', 'feitas hoje'),
          n('${pl.pontos}', 'pontos'),
        ]),
        const SizedBox(height: 8),
        Text('Recorde: ${pl.melhor} ${pl.melhor == 1 ? 'dia' : 'dias'} seguidos',
            style: const TextStyle(color: ink, fontSize: 13)),
      ]),
    );
  }

  List<Widget> _prioridades(Dia hoje) {
    final cs = Theme.of(context).colorScheme;
    final agora = DateTime.now();
    final hm = '${two(agora.hour)}:${two(agora.minute)}';
    final out = <Widget>[];
    if (hoje.prioridades.isEmpty) {
      out.add(Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(border: Border.all(color: cs.outlineVariant)),
        child: const Text('Nenhuma prioridade ainda. Coloque 3 agora: uma tem que gerar dinheiro.'),
      ));
    }
    for (var i = 0; i < hoje.prioridades.length; i++) {
      final p = hoje.prioridades[i];
      final atrasada = !p.feito && p.hora.isNotEmpty && p.hora.compareTo(hm) < 0;
      out.add(Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: cs.outlineVariant))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 34,
            child: Text('${i + 1}',
                style: TextStyle(
                    fontSize: 34, fontWeight: FontWeight.w800, height: 1, color: p.feito ? ok : cs.outline)),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.texto,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      decoration: p.feito ? TextDecoration.lineThrough : null,
                      color: p.feito ? cs.outline : null)),
              if (p.passo.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('Primeiro passo: ${p.passo}', style: TextStyle(color: cs.onSurfaceVariant)),
                ),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                _chip(p.area),
                if (p.hora.isNotEmpty) _chip(p.hora, cor: atrasada ? late : null),
                if (p.adiada > 0) _chip('adiada ${p.adiada}x', cor: late),
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          Column(children: [
            p.feito
                ? OutlinedButton(onPressed: () => s.alternarFeito(i), child: const Text('Desfazer'))
                : FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: ok, foregroundColor: Colors.white),
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      s.alternarFeito(i);
                      _toast(s.hoje.feitas >= 3 ? '3 de 3. Dia ganho.' : 'Feito. Próxima.');
                    },
                    child: const Text('Feito')),
            PopupMenuButton<String>(
              tooltip: 'Mais',
              onSelected: (v) async {
                if (v == 'adiar') {
                  final n = await s.adiar(i);
                  _toast(n >= 2
                      ? 'Adiada ${n}x. Amanhã quebre em um pedaço menor com horário.'
                      : 'Adiada para amanhã. Volta no topo.');
                } else if (v == 'editar') {
                  _editar(i);
                } else {
                  s.remover(i);
                }
              },
              itemBuilder: (_) => [
                if (!p.feito) const PopupMenuItem(value: 'adiar', child: Text('Adiar para amanhã')),
                const PopupMenuItem(value: 'editar', child: Text('Editar')),
                const PopupMenuItem(value: 'remover', child: Text('Remover')),
              ],
            ),
          ]),
        ]),
      ));
    }
    if (hoje.prioridades.length < 3) {
      out.add(Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
              onPressed: () => _editar(null), icon: const Icon(Icons.add), label: const Text('Adicionar prioridade')),
        ),
      ));
    }
    return out;
  }

  Widget _chip(String x, {Color? cor}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(border: Border.all(color: cor ?? Theme.of(context).colorScheme.outlineVariant)),
        child: Text(x, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: cor)),
      );

  Future<void> _editar(int? i) async {
    final p = i == null ? Prioridade(texto: '') : s.hoje.prioridades[i];
    final texto = TextEditingController(text: p.texto);
    final passo = TextEditingController(text: p.passo);
    var hora = p.hora;
    var area = p.area;
    final salvou = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(i == null ? 'Nova prioridade' : 'Editar prioridade',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(
                controller: texto,
                autofocus: true,
                decoration: const InputDecoration(
                    labelText: 'Prioridade', hintText: 'Ex.: Mandar proposta de DJ para o bar X')),
            const SizedBox(height: 10),
            TextField(
                controller: passo,
                decoration: const InputDecoration(
                    labelText: 'Primeiro passo (2 min)', hintText: 'Ex.: Abrir o WhatsApp do dono')),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.schedule),
                  label: Text(hora.isEmpty ? 'Horário' : hora),
                  onPressed: () async {
                    final r = await showTimePicker(context: ctx, initialTime: TimeOfDay.now());
                    if (r != null) set(() => hora = '${two(r.hour)}:${two(r.minute)}');
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: areas.contains(area) ? area : areas.first,
                  decoration: const InputDecoration(labelText: 'Área'),
                  items: areas.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                  onChanged: (v) => set(() => area = v ?? area),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salvar')),
          ]),
        ),
      ),
    );
    if (salvou != true || texto.text.trim().isEmpty) return;
    if (i == null) {
      await s.adicionar(
          Prioridade(texto: texto.text.trim(), passo: passo.text.trim(), hora: hora, area: area));
    } else {
      p
        ..texto = texto.text.trim()
        ..passo = passo.text.trim()
        ..hora = hora
        ..area = area;
      await s.save();
    }
  }

  Widget _timer() {
    final total = _min * 60;
    final rodando = _fim != null;
    final cor = _pausa ? ok : Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _titulo(_pausa ? 'Pausa' : 'Bloco de foco'),
          Wrap(
            spacing: 20,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 140,
                height: 140,
                child: Stack(fit: StackFit.expand, children: [
                  CircularProgressIndicator(
                      value: _restante / total, strokeWidth: 11, color: cor, backgroundColor: cor.withOpacity(.12)),
                  Center(
                    child: Text('${two(_restante ~/ 60)}:${two(_restante % 60)}',
                        style: const TextStyle(
                            fontSize: 32, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()])),
                  ),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 6, children: [
                  OutlinedButton(onPressed: rodando ? null : () => _config(25, false), child: const Text('25 foco')),
                  OutlinedButton(onPressed: rodando ? null : () => _config(50, false), child: const Text('50 foco')),
                  OutlinedButton(onPressed: rodando ? null : () => _config(5, true), child: const Text('5 pausa')),
                ]),
                const SizedBox(height: 8),
                Wrap(spacing: 6, children: [
                  FilledButton(
                      onPressed: _startStop,
                      child: Text(rodando ? 'Pausar' : (_restante < total ? 'Continuar' : 'Começar'))),
                  OutlinedButton(onPressed: () => _config(_min, _pausa), child: const Text('Zerar')),
                ]),
                const SizedBox(height: 6),
                Text('${s.hoje.focoMin} min de foco hoje', style: Theme.of(context).textTheme.bodySmall),
              ]),
            ],
          ),
        ]),
      ),
    );
  }

  Widget _dinheiro() {
    final renda = s.rendaDoMes, meta = s.rendaMeta;
    String brl(double v) => 'R\$ ${v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2)}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _titulo('Dinheiro do mês'),
          Text(brl(renda), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          LinearProgressIndicator(
              value: meta > 0 ? (renda / meta).clamp(0, 1).toDouble() : 0, minHeight: 14, color: ok),
          const SizedBox(height: 6),
          Text(
              meta > 0
                  ? '${(renda / meta * 100).round()}% de ${brl(meta)} · faltam ${brl((meta - renda).clamp(0, double.infinity).toDouble())}'
                  : 'Defina a meta em Metas (ícone no topo).',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: ok, foregroundColor: Colors.white),
            onPressed: () async {
              final c = TextEditingController();
              final v = await showDialog<double>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Entrou dinheiro'),
                  content: TextField(
                      controller: c,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Valor (R\$)')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, double.tryParse(c.text.replaceAll(',', '.'))),
                        child: const Text('Registrar')),
                  ],
                ),
              );
              if (v != null && v > 0) {
                await s.registrarGanho(v);
                _toast('+${brl(v)} registrado.');
              }
            },
            child: const Text('Registrar entrada'),
          ),
        ]),
      ),
    );
  }

  Widget _parede() {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cores = dark
        ? [const Color(0xFF1D252D), const Color(0xFF5C5222), const Color(0xFFB39A2A), const Color(0xFF4CC38A)]
        : [const Color(0xFFECEFF2), const Color(0xFFF7E6A0), const Color(0xFFF5CF3C), ok];
    final hoje = DateTime.now();
    final d0 = DateTime(hoje.year, hoje.month, hoje.day);
    final ini = d0.subtract(Duration(days: (d0.weekday - 1) + 63));
    final semanas = <Widget>[];
    for (var w = 0; w < 10; w++) {
      final col = <Widget>[];
      for (var d = 0; d < 7; d++) {
        final dia = ini.add(Duration(days: w * 7 + d));
        final futuro = dia.isAfter(d0);
        final n = futuro ? 0 : (s.diaSeExiste(keyOf(dia))?.feitas ?? 0).clamp(0, 3);
        col.add(Expanded(
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Container(
              decoration: BoxDecoration(
                color: futuro ? Colors.transparent : cores[n],
                border: keyOf(dia) == keyOf(d0) ? Border.all(color: cs.primary, width: 2) : null,
              ),
            ),
          ),
        ));
      }
      semanas.add(Expanded(child: Column(children: col)));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: AspectRatio(aspectRatio: 10 / 7, child: Row(children: semanas)),
      ),
      const SizedBox(height: 6),
      Text('Conta na sequência o dia com 2 ou mais das 3 feitas.', style: Theme.of(context).textTheme.bodySmall),
    ]);
  }

  List<Widget> _prazos() {
    final cs = Theme.of(context).colorScheme;
    final hoje = DateTime.now();
    final out = <Widget>[];
    if (s.prazos.isEmpty) {
      out.add(Text('Nenhum prazo. Coloque provas, trabalhos e entregas de clientes.',
          style: TextStyle(color: cs.onSurfaceVariant)));
    }
    for (final z in s.prazos) {
      final n = z.diasAte(hoje);
      final txt = n < 0 ? 'passou' : n == 0 ? 'hoje' : n == 1 ? 'amanhã' : '$n dias';
      out.add(Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: cs.outlineVariant))),
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: SizedBox(
              width: 70,
              child: Text(txt,
                  style: TextStyle(fontWeight: FontWeight.w800, color: n <= 3 ? late : null))),
          title: Text(z.titulo),
          subtitle: Text('${z.tipo} · ${z.data.split('-').reversed.join('/')}'),
          trailing: TextButton(onPressed: () => s.removerPrazo(z.id), child: const Text('Feito')),
        ),
      ));
    }
    out.add(Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(onPressed: _novoPrazo, icon: const Icon(Icons.event), label: const Text('Adicionar prazo')),
      ),
    ));
    return out;
  }

  Future<void> _novoPrazo() async {
    final tit = TextEditingController();
    var tipo = 'Faculdade';
    DateTime? data;
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Novo prazo'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: tit, autofocus: true, decoration: const InputDecoration(labelText: 'Entrega ou prova')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: tipo,
              decoration: const InputDecoration(labelText: 'Tipo'),
              items: const ['Faculdade', 'Cliente', 'Projeto']
                  .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                  .toList(),
              onChanged: (v) => set(() => tipo = v ?? tipo),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today),
              label: Text(data == null ? 'Escolher data' : '${two(data!.day)}/${two(data!.month)}/${data!.year}'),
              onPressed: () async {
                final d = await showDatePicker(
                    context: ctx,
                    firstDate: DateTime.now().subtract(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 730)));
                if (d != null) set(() => data = d);
              },
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Adicionar')),
          ],
        ),
      ),
    );
    if (r == true && tit.text.trim().isNotEmpty && data != null) {
      await s.addPrazo(tit.text.trim(), tipo, keyOf(data!));
    }
  }
}

class Ajustes extends StatefulWidget {
  const Ajustes({super.key, required this.store});
  final Store store;
  @override
  State<Ajustes> createState() => _AjustesState();
}

class _AjustesState extends State<Ajustes> {
  Store get s => widget.store;
  late final _meta = TextEditingController(text: s.rendaMeta > 0 ? s.rendaMeta.toStringAsFixed(0) : '');
  late final _fontes = TextEditingController(text: s.fontes);

  Future<String?> _hora(String atual) async {
    final p = atual.split(':');
    final r = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: int.tryParse(p.first) ?? 8, minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0));
    return r == null ? null : '${two(r.hour)}:${two(r.minute)}';
  }

  Widget _linhaHora(String titulo, String valor, void Function(String) set) => ListTile(
        title: Text(titulo),
        trailing: Text(valor.isEmpty ? '—' : valor, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        onTap: () async {
          final h = await _hora(valor);
          if (h != null) {
            set(h);
            await s.save();
            setState(() {});
          }
        },
      );

  @override
  Widget build(BuildContext context) {
    final c = s.cobrancas;
    return Scaffold(
      appBar: AppBar(title: const Text('Metas e cobranças')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text('Metas', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            TextField(
                controller: _meta,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Meta de renda mensal (R\$)')),
            const SizedBox(height: 10),
            TextField(
                controller: _fontes,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'Fontes de renda e ideias')),
            _linhaHora('Acordar até', s.acordar, (h) => s.acordar = h),
            _linhaHora('Dormir até', s.dormir, (h) => s.dormir = h),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: () async {
                  s.rendaMeta = double.tryParse(_meta.text.replaceAll(',', '.')) ?? 0;
                  s.fontes = _fontes.text.trim();
                  await s.save();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Metas salvas.')));
                  }
                },
                child: const Text('Salvar metas'),
              ),
            ),
            const SizedBox(height: 28),
            Text('Cobranças', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            SwitchListTile(
              title: const Text('Cobranças ligadas'),
              subtitle: const Text('Notificações do sistema, mesmo com o app fechado.'),
              value: c.ativas,
              onChanged: (v) async {
                c.ativas = v;
                await s.save();
                setState(() {});
              },
            ),
            _linhaHora('Plano do dia', c.plano, (h) => c.plano = h),
            _linhaHora('Checagem (seg–sex)', c.checagem, (h) => c.checagem = h),
            _linhaHora('Prestação de contas', c.contas, (h) => c.contas = h),
            _linhaHora('Revisão semanal (domingo)', c.semanal, (h) => c.semanal = h),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.notifications_active),
              label: const Text('Testar notificação agora'),
              onPressed: () async {
                await Notifs.pedirPermissao();
                await Notifs.agora('Foco CM', 'Cobranças funcionando. Agora volta pro trabalho.');
              },
            ),
            const SizedBox(height: 16),
            Text(
                'Também avisa no horário de cada prioridade, 3 dias antes de cada prazo, na véspera e no dia, '
                'e às 22:30 se o dia estiver com menos de 2 feitas.',
                style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
      ),
    );
  }
}
