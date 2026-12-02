import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

String two(int n) => n.toString().padLeft(2, '0');
String keyOf(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
DateTime dayOf(String k) => DateTime.parse('${k}T12:00:00');

const areas = ['Dinheiro', 'Estudos', 'Trabalho', 'Projeto', 'Hábito'];

class Prioridade {
  String texto;
  String passo;
  String hora; // "HH:MM" ou ""
  String area;
  bool feito;
  int adiada;

  Prioridade({
    required this.texto,
    this.passo = '',
    this.hora = '',
    this.area = 'Dinheiro',
    this.feito = false,
    this.adiada = 0,
  });

  Map<String, dynamic> toJson() => {
        'texto': texto,
        'passo': passo,
        'hora': hora,
        'area': area,
        'feito': feito,
        'adiada': adiada,
      };

  factory Prioridade.fromJson(Map<String, dynamic> j) => Prioridade(
        texto: (j['texto'] ?? '').toString(),
        passo: (j['passo'] ?? '').toString(),
        hora: (j['hora'] ?? '').toString(),
        area: (j['area'] ?? 'Dinheiro').toString(),
        feito: j['feito'] == true,
        adiada: (j['adiada'] is num) ? (j['adiada'] as num).toInt() : 0,
      );
}

class Dia {
  List<Prioridade> prioridades;
  String relatorio;
  int focoMin;

  Dia({List<Prioridade>? prioridades, this.relatorio = '', this.focoMin = 0})
      : prioridades = prioridades ?? [];

  int get feitas => prioridades.where((p) => p.feito).length;

  Map<String, dynamic> toJson() => {
        'prioridades': prioridades.map((p) => p.toJson()).toList(),
        'relatorio': relatorio,
        'focoMin': focoMin,
      };

  factory Dia.fromJson(Map<String, dynamic> j) => Dia(
        prioridades: ((j['prioridades'] as List?) ?? [])
            .map((e) => Prioridade.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        relatorio: (j['relatorio'] ?? '').toString(),
        focoMin: (j['focoMin'] is num) ? (j['focoMin'] as num).toInt() : 0,
      );
}

class Prazo {
  String id;
  String titulo;
  String tipo;
  String data; // AAAA-MM-DD

  Prazo({required this.id, required this.titulo, required this.tipo, required this.data});

  Map<String, dynamic> toJson() => {'id': id, 'titulo': titulo, 'tipo': tipo, 'data': data};

  factory Prazo.fromJson(Map<String, dynamic> j) => Prazo(
        id: (j['id'] ?? '').toString(),
        titulo: (j['titulo'] ?? '').toString(),
        tipo: (j['tipo'] ?? 'Faculdade').toString(),
        data: (j['data'] ?? '').toString(),
      );

  int diasAte(DateTime hoje) => dayOf(data).difference(dayOf(keyOf(hoje))).inHours ~/ 24;
}

class Cobrancas {
  String plano;
  String checagem;
  String contas;
  String semanal; // domingo
  bool ativas;

  Cobrancas({
    this.plano = '07:43',
    this.checagem = '15:17',
    this.contas = '21:07',
    this.semanal = '19:23',
    this.ativas = true,
  });

  Map<String, dynamic> toJson() =>
      {'plano': plano, 'checagem': checagem, 'contas': contas, 'semanal': semanal, 'ativas': ativas};

  factory Cobrancas.fromJson(Map<String, dynamic> j) => Cobrancas(
        plano: (j['plano'] ?? '07:43').toString(),
        checagem: (j['checagem'] ?? '15:17').toString(),
        contas: (j['contas'] ?? '21:07').toString(),
        semanal: (j['semanal'] ?? '19:23').toString(),
        ativas: j['ativas'] != false,
      );
}

class Placar {
  final int pontos, streak, melhor, hoje;
  const Placar(this.pontos, this.streak, this.melhor, this.hoje);
}

/// Todos os dados do app, salvos no aparelho.
class Store extends ChangeNotifier {
  SharedPreferences? _prefs;
  Map<String, Dia> dias = {};
  double rendaMeta = 0;
  double rendaMes = 0;
  String mesRef = '';
  String acordar = '';
  String dormir = '';
  String fontes = '';
  List<Prazo> prazos = [];
  Cobrancas cobrancas = Cobrancas();

  static const _k = 'foco_cm_v1';

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_k);
    if (raw != null) {
      try {
        final j = Map<String, dynamic>.from(jsonDecode(raw));
        dias = (Map<String, dynamic>.from(j['dias'] ?? {}))
            .map((k, v) => MapEntry(k, Dia.fromJson(Map<String, dynamic>.from(v))));
        final m = Map<String, dynamic>.from(j['metas'] ?? {});
        rendaMeta = (m['rendaMeta'] as num?)?.toDouble() ?? 0;
        rendaMes = (m['rendaMes'] as num?)?.toDouble() ?? 0;
        mesRef = (m['mesRef'] ?? '').toString();
        acordar = (m['acordar'] ?? '').toString();
        dormir = (m['dormir'] ?? '').toString();
        fontes = (m['fontes'] ?? '').toString();
        prazos = ((m['prazos'] as List?) ?? [])
            .map((e) => Prazo.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        cobrancas = Cobrancas.fromJson(Map<String, dynamic>.from(j['cobrancas'] ?? {}));
      } catch (e) {
        debugPrint('Foco CM: dados ilegíveis, começando do zero ($e)');
      }
    }
    if (dias.isEmpty) _primeiroDia();
    notifyListeners();
  }

  void _primeiroDia() {
    dias[keyOf(DateTime.now())] = Dia(prioridades: [
      Prioridade(
          texto: 'Preencher minhas metas no Foco CM',
          passo: 'Tocar em Metas e digitar a meta de renda do mês',
          hora: '',
          area: 'Hábito'),
      Prioridade(
          texto: 'Listar provas, trabalhos e entregas com data',
          passo: 'Abrir o portal da faculdade e o WhatsApp dos clientes',
          area: 'Estudos'),
      Prioridade(
          texto: 'Uma ação que gere dinheiro hoje',
          passo: 'Mandar 1 mensagem oferecendo meu trabalho de DJ ou um freela',
          area: 'Dinheiro'),
    ]);
  }

  Future<void> save() async {
    notifyListeners();
    final j = {
      'dias': dias.map((k, v) => MapEntry(k, v.toJson())),
      'metas': {
        'rendaMeta': rendaMeta,
        'rendaMes': rendaMes,
        'mesRef': mesRef,
        'acordar': acordar,
        'dormir': dormir,
        'fontes': fontes,
        'prazos': prazos.map((p) => p.toJson()).toList(),
      },
      'cobrancas': cobrancas.toJson(),
    };
    await _prefs?.setString(_k, jsonEncode(j));
  }

  Dia dia(String k) => dias.putIfAbsent(k, () => Dia());
  Dia? diaSeExiste(String k) => dias[k];
  Dia get hoje => dia(keyOf(DateTime.now()));

  String get mesAtual => keyOf(DateTime.now()).substring(0, 7);
  double get rendaDoMes => mesRef == mesAtual ? rendaMes : 0;

  // ---------- ações ----------
  Future<void> adicionar(Prioridade p) async {
    hoje.prioridades.add(p);
    await save();
  }

  Future<void> alternarFeito(int i) async {
    hoje.prioridades[i].feito = !hoje.prioridades[i].feito;
    await save();
  }

  Future<void> remover(int i) async {
    hoje.prioridades.removeAt(i);
    await save();
  }

  /// Passa para amanhã, no topo, contando quantas vezes foi adiada.
  Future<int> adiar(int i) async {
    final p = hoje.prioridades.removeAt(i);
    p.adiada += 1;
    final amanha = dia(keyOf(DateTime.now().add(const Duration(days: 1))));
    amanha.prioridades.insert(0, p);
    await save();
    return p.adiada;
  }

  /// Pendências de dias anteriores que não foram feitas nem adiadas voltam hoje.
  Future<void> trazerPendencias() async {
    final hojeK = keyOf(DateTime.now());
    final ontemK = keyOf(DateTime.now().subtract(const Duration(days: 1)));
    final ontem = dias[ontemK];
    final h = hoje;
    if (ontem == null || h.prioridades.isNotEmpty || hojeK == ontemK) return;
    final pend = ontem.prioridades.where((p) => !p.feito).toList();
    if (pend.isEmpty) return;
    for (final p in pend.take(3)) {
      h.prioridades.add(Prioridade(
          texto: p.texto, passo: p.passo, hora: p.hora, area: p.area, adiada: p.adiada + 1));
    }
    await save();
  }

  Future<void> somarFoco(int min) async {
    hoje.focoMin += min;
    await save();
  }

  Future<void> salvarRelatorio(String txt) async {
    hoje.relatorio = txt;
    await save();
  }

  Future<void> registrarGanho(double v) async {
    rendaMes = rendaDoMes + v;
    mesRef = mesAtual;
    await save();
  }

  Future<void> addPrazo(String titulo, String tipo, String data) async {
    prazos.add(Prazo(
        id: DateTime.now().microsecondsSinceEpoch.toRadixString(36),
        titulo: titulo,
        tipo: tipo,
        data: data));
    prazos.sort((a, b) => a.data.compareTo(b.data));
    await save();
  }

  Future<void> removerPrazo(String id) async {
    prazos.removeWhere((p) => p.id == id);
    await save();
  }

  // ---------- placar ----------
  Placar placar() {
    int feitas(String k) => dias[k]?.feitas ?? 0;
    var pontos = 0;
    for (final d in dias.values) {
      pontos += d.feitas;
    }
    var d = DateTime.now();
    if (feitas(keyOf(d)) < 2) d = d.subtract(const Duration(days: 1));
    var streak = 0;
    while (feitas(keyOf(d)) >= 2) {
      streak++;
      d = d.subtract(const Duration(days: 1));
    }
    final ks = dias.keys.toList()..sort();
    var melhor = 0, cur = 0;
    DateTime? prev;
    for (final k in ks) {
      if (feitas(k) >= 2) {
        final dt = dayOf(k);
        cur = (prev != null && dt.difference(prev).inHours <= 36) ? cur + 1 : 1;
        prev = dt;
        if (cur > melhor) melhor = cur;
      } else {
        cur = 0;
        prev = null;
      }
    }
    return Placar(pontos, streak, melhor > streak ? melhor : streak, feitas(keyOf(DateTime.now())));
  }
}
