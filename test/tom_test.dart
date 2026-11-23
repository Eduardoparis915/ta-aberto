import 'package:flutter_test/flutter_test.dart';
import 'package:ta_aberto/domain/opening_hours.dart';
import 'package:ta_aberto/ui/format.dart';

/// "Fecha às 23:00" obriga a pessoa a olhar o relógio e fazer a conta.
/// "Fecha em 20 min" responde direto — e é a informação mais útil que o
/// app tem sobre um lugar que está acabando o expediente.
void main() {
  final loja = OpeningHours.fromJson(const {
    'ter': ['09:00-18:00'],
    'qua': ['09:00-18:00'],
  });
  // 24/11/2026 é uma terça.
  DateTime terca(int h, int m) => DateTime(2026, 11, 24, h, m);

  group('contagem para fechar', () {
    test('faltando 20 minutos, conta os minutos', () {
      final s = loja.statusAt(terca(17, 40));
      expect(statusLine(s, terca(17, 40)), 'Fecha em 20 min');
    });

    test('faltando 1 minuto, fala no singular', () {
      final s = loja.statusAt(terca(17, 59));
      expect(statusLine(s, terca(17, 59)), 'Fecha em 1 min');
    });

    test('faltando mais de uma hora, volta a dizer a hora', () {
      final s = loja.statusAt(terca(16, 30));
      expect(statusLine(s, terca(16, 30)), 'Aberto até às 18:00',
          reason: 'faltando 90 min, a contagem regressiva não acrescenta nada');
    });

    test('na virada da hora cheia ainda conta os minutos', () {
      final s = loja.statusAt(terca(17, 0));
      expect(statusLine(s, terca(17, 0)), 'Fecha em 60 min');
    });
  });

  group('contagem para abrir', () {
    test('faltando 15 minutos para abrir, conta os minutos', () {
      final s = loja.statusAt(terca(8, 45));
      expect(statusLine(s, terca(8, 45)), 'Abre em 15 min');
    });

    test('faltando muito, diz a hora', () {
      final s = loja.statusAt(terca(6, 0));
      expect(statusLine(s, terca(6, 0)), 'Fechado · abre às 09:00');
    });
  });

  group('o tom decide a cor do selo', () {
    test('aberto com folga é tom de aberto', () {
      expect(toneFor(loja.statusAt(terca(12, 0)), terca(12, 0)),
          StatusTone.aberto);
    });

    test('prestes a fechar ganha tom próprio — não é verde nem vermelho', () {
      expect(toneFor(loja.statusAt(terca(17, 40)), terca(17, 40)),
          StatusTone.fechandoEmBreve);
    });

    test('prestes a abrir também', () {
      expect(toneFor(loja.statusAt(terca(8, 45)), terca(8, 45)),
          StatusTone.abrindoEmBreve);
    });

    test('fechado de verdade', () {
      expect(toneFor(loja.statusAt(terca(6, 0)), terca(6, 0)),
          StatusTone.fechado);
    });

    test('sem horário cadastrado não recebe cor de estado', () {
      const vazio = OpeningHours.empty;
      expect(toneFor(vazio.statusAt(terca(12, 0)), terca(12, 0)),
          StatusTone.desconhecido);
    });

    test('24 horas nunca entra em "fechando em breve"', () {
      final sempre = OpeningHours.fromJson(const {
        'ter': ['00:00-00:00'],
      });
      final quase = terca(23, 50);
      expect(toneFor(sempre.statusAt(quase), quase), StatusTone.aberto,
          reason: 'faltam 10 min para a meia-noite, mas ele não fecha');
      expect(statusLine(sempre.statusAt(quase), quase), 'Aberto · 24 horas');
    });
  });
}
