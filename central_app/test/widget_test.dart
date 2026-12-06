import 'package:central_panda/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('le o link da Central', () {
    final a = Acesso.doLink('https://x.trycloudflare.com/entrar?chave=abc')!;
    expect(a.chave, 'abc');
    expect(a.hoje.toString(), 'https://x.trycloudflare.com/api/hoje');
    expect(Acesso.doLink('https://x.trycloudflare.com'), isNull);
  });
}
