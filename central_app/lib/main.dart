import 'dart:async';
import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

// Central do Panda: abre o painel de vendas do PandaPOS (servidor no PC)
// e avisa cada venda nova enquanto o app estiver aberto.

const laranja = Color(0xFFFF7A1A);
const fundo = Color(0xFF0B0A09);
const chapa = Color(0xFF15110E);
const creme = Color(0xFFF6EFE7);
const fraco = Color(0xFFB9AB9C);

final avisos = FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await avisos.initialize(
    settings: const InitializationSettings(
      iOS: DarwinInitializationSettings(),
    ),
  );
  final prefs = await SharedPreferences.getInstance();
  runApp(CentralApp(prefs: prefs));
}

/// Endereço da Central e chave, lidos do link que o PC mostra
/// (ex.: https://algo.trycloudflare.com/entrar?chave=XXXX).
class Acesso {
  final Uri base;
  final String chave;
  const Acesso(this.base, this.chave);

  static Acesso? doLink(String texto) {
    final t = texto.trim();
    final u = Uri.tryParse(t.startsWith('http') ? t : 'https://$t');
    if (u == null || u.host.isEmpty) return null;
    final chave = u.queryParameters['chave'] ?? '';
    if (chave.isEmpty) return null;
    return Acesso(Uri(scheme: u.scheme, host: u.host, port: u.hasPort ? u.port : null), chave);
  }

  Uri get entrar => base.replace(path: '/entrar', queryParameters: {'chave': chave});
  Uri get hoje => base.replace(path: '/api/hoje');
  String get link => entrar.toString();
}

class CentralApp extends StatefulWidget {
  final SharedPreferences prefs;
  const CentralApp({super.key, required this.prefs});
  @override
  State<CentralApp> createState() => _CentralAppState();
}

class _CentralAppState extends State<CentralApp> {
  Acesso? acesso;

  @override
  void initState() {
    super.initState();
    acesso = Acesso.doLink(widget.prefs.getString('link') ?? '');
  }

  void salvar(Acesso? a) {
    if (a == null) {
      widget.prefs.remove('link');
    } else {
      widget.prefs.setString('link', a.link);
    }
    setState(() => acesso = a);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Panda',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: fundo,
        colorScheme: const ColorScheme.dark(primary: laranja, surface: fundo),
      ),
      home: acesso == null
          ? TelaLink(aoSalvar: salvar, atual: widget.prefs.getString('link'))
          : TelaCentral(
              key: ValueKey(acesso!.link),
              acesso: acesso!,
              prefs: widget.prefs,
              trocarLink: () => salvar(null),
            ),
    );
  }
}

// ---------------------------------------------------------------- link

class TelaLink extends StatefulWidget {
  final void Function(Acesso) aoSalvar;
  final String? atual;
  const TelaLink({super.key, required this.aoSalvar, this.atual});
  @override
  State<TelaLink> createState() => _TelaLinkState();
}

class _TelaLinkState extends State<TelaLink> {
  late final campo = TextEditingController(text: widget.atual ?? '');
  String? erro;

  void entrar() {
    final a = Acesso.doLink(campo.text);
    if (a == null) {
      setState(() => erro = 'Cole o link inteiro, com o "?chave=" no final.');
      return;
    }
    widget.aoSalvar(a);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Image.asset('assets/icone.png', width: 84, height: 84, alignment: Alignment.centerLeft),
            ),
            const SizedBox(height: 28),
            const Text('Central do Panda',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: creme)),
            const SizedBox(height: 10),
            const Text(
              'Cole o link da Central que o PC do Panda mostra. Ele começa com https:// e termina com ?chave=…',
              style: TextStyle(fontSize: 16, height: 1.4, color: fraco),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: campo,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.url,
              minLines: 2,
              maxLines: 4,
              style: const TextStyle(fontSize: 16, color: creme),
              decoration: InputDecoration(
                filled: true,
                fillColor: chapa,
                hintText: 'https://…trycloudflare.com/entrar?chave=…',
                errorText: erro,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onSubmitted: (_) => entrar(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 54,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: laranja,
                  foregroundColor: const Color(0xFF1A0D05),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: entrar,
                child: const Text('Entrar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- central

class TelaCentral extends StatefulWidget {
  final Acesso acesso;
  final SharedPreferences prefs;
  final VoidCallback trocarLink;
  const TelaCentral({super.key, required this.acesso, required this.prefs, required this.trocarLink});
  @override
  State<TelaCentral> createState() => _TelaCentralState();
}

class _TelaCentralState extends State<TelaCentral> with WidgetsBindingObserver {
  late final WebViewController web;
  Timer? relogio;
  bool falhou = false;
  bool carregando = true;
  Set<String> vistos = {};
  bool primeira = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    vistos = (widget.prefs.getStringList('vistos') ?? []).toSet();
    primeira = vistos.isEmpty;
    web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(fundo)
      ..setUserAgent('Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 '
          '(KHTML, like Gecko) Mobile/15E148 PandaCentralApp')
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => setState(() => carregando = false),
        onWebResourceError: (e) {
          if (e.isForMainFrame ?? true) setState(() => falhou = true);
        },
        onHttpError: (e) {
          if ((e.response?.statusCode ?? 0) >= 500) setState(() => falhou = true);
        },
      ))
      ..loadRequest(widget.acesso.entrar);
    pedirPermissao();
    ligar();
  }

  Future<void> pedirPermissao() async {
    await avisos
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  void ligar() {
    relogio?.cancel();
    conferir();
    relogio = Timer.periodic(const Duration(seconds: 15), (_) => conferir());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      ligar();
      if (!falhou) web.runJavaScript('typeof carregar==="function"&&carregar()').catchError((_) {});
    } else if (s == AppLifecycleState.paused) {
      relogio?.cancel();
    }
  }

  static String reais(num centavos) => 'R\$ ${(centavos / 100).round()}';

  /// Busca o dia na Central e avisa cada pedido que ainda não foi visto.
  Future<void> conferir() async {
    try {
      final r = await http.get(widget.acesso.hoje, headers: {'cookie': 'panda=${widget.acesso.chave}'})
          .timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) return;
      final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      if (falhou && mounted) {
        setState(() => falhou = false);
        web.loadRequest(widget.acesso.entrar);
      }
      final lista = (d['lista'] as List? ?? []).cast<Map<String, dynamic>>();
      final novos = <Map<String, dynamic>>[];
      for (final p in lista.reversed) {
        final id = '${d['dia']}#${p['n']}';
        if (vistos.add(id) && p['cancelado'] != true) novos.add(p);
      }
      if (vistos.length > 400) vistos = vistos.skip(vistos.length - 300).toSet();
      await widget.prefs.setStringList('vistos', vistos.toList());
      if (primeira) {
        primeira = false;
        return; // na primeira vez só marca o que já existia
      }
      for (final p in novos) {
        final itens = (p['itens'] as List? ?? [])
            .map((i) => '${i['q']}x ${i['nome']}')
            .join(', ');
        await avisos.show(
          id: (p['n'] as num).toInt(),
          title: '${p['pagNome'] ?? 'Venda'} · ${reais(p['t'] as num)}',
          body: '$itens · ${p['cliente'] ?? 'Cliente'}\nHoje: ${d['pedidos']} pedidos · ${reais(d['total'] as num)}',
          notificationDetails: const NotificationDetails(
            iOS: DarwinNotificationDetails(presentAlert: true, presentBanner: true, presentList: true, presentSound: true),
          ),
        );
      }
      if (novos.isNotEmpty && !falhou) {
        web.runJavaScript('typeof carregar==="function"&&carregar()').catchError((_) {});
      }
    } catch (_) {
      // sem rede ou PC desligado: tenta de novo no próximo ciclo
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    relogio?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: falhou
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Não achei a Central',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: creme)),
                    const SizedBox(height: 10),
                    const Text(
                      'O PC do Panda pode estar desligado, ou o link mudou. Se ele reiniciou, cole o link novo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, height: 1.4, color: fraco),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: laranja, foregroundColor: const Color(0xFF1A0D05)),
                      onPressed: () {
                        setState(() {
                          falhou = false;
                          carregando = true;
                        });
                        web.loadRequest(widget.acesso.entrar);
                      },
                      child: const Text('Tentar de novo'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(onPressed: widget.trocarLink, child: const Text('Colar link novo')),
                  ]),
                ),
              )
            : Stack(children: [
                WebViewWidget(controller: web),
                if (carregando) const Center(child: CircularProgressIndicator(color: laranja)),
              ]),
      ),
    );
  }
}
