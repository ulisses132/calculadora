import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(
    const MaterialApp(debugShowCheckedModeBanner: false, home: Calculadora()),
  );
}

// StatefulWidget permite atualizar o ecrã quando os valores mudam.
class Calculadora extends StatefulWidget {
  const Calculadora({super.key});

  @override
  State<Calculadora> createState() => _CalculadoraState();
}

class _CalculadoraState extends State<Calculadora> {
  String numero = ''; // Número que estás a escrever ou resultado recebido.
  String primeiroNumero = '';
  String segundoNumero =
      ''; // Guarda o segundo número antes de mostrar o resultado.
  String operacao = '';
  String mensagem = '';
  bool terminou = false;
  bool ocupado = false;

  void limpar() {
    setState(() {
      numero = '';
      primeiroNumero = '';
      segundoNumero = '';
      operacao = '';
      mensagem = '';
      terminou = false;
    });
  }

  void escrever(String digito) {
    if (terminou) limpar();
    setState(() {
      mensagem = '';
      if (digito == '.') {
        if (numero.contains('.')) return;
        if (numero.isEmpty) numero = '0';
      }
      if (numero.length < 16) numero += digito;
    });
  }

  void escolherOperacao(String simbolo) {
    // Uma conta de cada vez: primeiro número, operação, segundo número, igual.
    if (numero.isEmpty || operacao.isNotEmpty || terminou) return;
    setState(() {
      primeiroNumero = numero;
      operacao = simbolo;
      numero = '';
    });
  }

  Future<void> calcular() async {
    if (operacao.isEmpty || numero.isEmpty || terminou) return;
    setState(() {
      segundoNumero = numero;
      ocupado = true;
      mensagem = 'A calcular...';
    });

    try {
      final endereco = Uri.http('127.0.0.1:8080', '/calcular', {
        'a': primeiroNumero,
        'b': numero,
        'operacao': operacao,
      });
      final resposta = await http
          .get(endereco)
          .timeout(const Duration(seconds: 5));
      final dados = jsonDecode(utf8.decode(resposta.bodyBytes));
      if (!mounted) return;

      setState(() {
        if (resposta.statusCode == 200) {
          numero = dados['resultado'].toString();
          mensagem = '';
        } else {
          mensagem = dados['erro'] ?? 'Não foi possível calcular.';
        }
        terminou = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        mensagem =
            'Não foi possível comunicar com o Rust. Confirma o cargo run.';
      });
    } finally {
      if (mounted) {
        setState(() {
          ocupado = false;
        });
      }
    }
  }

  // Cria um botão. A ação indica o que acontece quando clicas nele.
  Widget tecla(String texto, VoidCallback acao) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: OutlinedButton(
          onPressed: ocupado ? null : acao,
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.black,
            shape: const RoundedRectangleBorder(),
            minimumSize: const Size(0, 60),
            padding: EdgeInsets.zero,
          ),
          child: Text(texto, style: const TextStyle(fontSize: 24)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  operacao.isEmpty
                      ? ''
                      : '$primeiroNumero $operacao ${terminou ? segundoNumero : numero}',
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      numero.isEmpty ? '0' : numero,
                      style: const TextStyle(fontSize: 48),
                    ),
                  ),
                ),
                Text(mensagem),
                const SizedBox(height: 16),
                Row(
                  children: [
                    tecla('7', () => escrever('7')),
                    tecla('8', () => escrever('8')),
                    tecla('9', () => escrever('9')),
                    tecla('÷', () => escolherOperacao('/')),
                  ],
                ),
                Row(
                  children: [
                    tecla('4', () => escrever('4')),
                    tecla('5', () => escrever('5')),
                    tecla('6', () => escrever('6')),
                    tecla('×', () => escolherOperacao('*')),
                  ],
                ),
                Row(
                  children: [
                    tecla('1', () => escrever('1')),
                    tecla('2', () => escrever('2')),
                    tecla('3', () => escrever('3')),
                    tecla('−', () => escolherOperacao('-')),
                  ],
                ),
                Row(
                  children: [
                    tecla('C', limpar),
                    tecla('0', () => escrever('0')),
                    tecla(',', () => escrever('.')),
                    tecla('+', () => escolherOperacao('+')),
                  ],
                ),
                Row(children: [tecla('=', calcular)]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
