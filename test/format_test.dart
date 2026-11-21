import 'package:flutter_test/flutter_test.dart';
import 'package:ta_aberto/domain/opening_hours.dart';
import 'package:ta_aberto/ui/format.dart';

void main() {
  // 21/11/2026 e sabado, 22 domingo, 23 segunda, 24 terca.
  final sabado23h = DateTime(2026, 11, 21, 23, 0);
  final terca10h = DateTime(2026, 11, 24, 10, 0);
  final terca20h = DateTime(2026, 11, 24, 20, 0);

  test('hora com dois digitos', () {
    expect(clock(DateTime(2026, 11, 24, 9, 5)), '09:05');
    expect(clock(DateTime(2026, 11, 24, 18, 0)), '18:00');
  });

  test('aberto diz ate que horas', () {
    final s = OpenStatus(isOpen: true, changesAt: DateTime(2026, 11, 24, 18, 0));
    expect(statusLine(s, terca10h), 'Aberto até às 18:00');
  });

  test('aberto virando a noite nao diz "amanha" — e a mesma noite', () {
    final s = OpenStatus(isOpen: true, changesAt: DateTime(2026, 11, 22, 2, 0));
    expect(statusLine(s, sabado23h), 'Aberto até às 02:00',
        reason: 'quem le as 23h de sabado entende 02:00 como daqui a pouco');
  });

  test('fechado hoje mais tarde', () {
    final s = OpenStatus(isOpen: false, changesAt: DateTime(2026, 11, 24, 18, 0));
    expect(statusLine(s, DateTime(2026, 11, 24, 15, 0)),
        'Fechado · abre às 18:00');
  });

  test('fechado ate amanha', () {
    final s = OpenStatus(isOpen: false, changesAt: DateTime(2026, 11, 25, 9, 0));
    expect(statusLine(s, terca20h), 'Fechado · abre amanhã às 09:00');
  });

  test('fechado por varios dias diz o nome do dia', () {
    final s = OpenStatus(isOpen: false, changesAt: DateTime(2026, 11, 27, 9, 0));
    expect(statusLine(s, terca20h), 'Fechado · abre sexta-feira às 09:00');
  });

  test('sem horario cadastrado nao promete nada', () {
    const s = OpenStatus(isOpen: false, changesAt: null);
    expect(statusLine(s, terca10h), 'Horário não cadastrado');
  });

  _casoVinteQuatroHoras();

  group('rotulo dos turnos', () {
    test('turno normal', () {
      expect(shiftLabel(TimeRange.parse('09:00-18:00')), '09:00 às 18:00');
    });
    test('turno que vira a noite mostra a hora do dia seguinte', () {
      expect(shiftLabel(TimeRange.parse('18:00-02:00')), '18:00 às 02:00');
    });
    test('o dia inteiro vira "24 horas"', () {
      expect(shiftLabel(TimeRange.parse('00:00-00:00')), '24 horas');
    });
    test('dois turnos no mesmo dia', () {
      expect(
        dayLabel([TimeRange.parse('11:00-14:00'), TimeRange.parse('18:00-23:00')]),
        '11:00 às 14:00 e 18:00 às 23:00',
      );
    });
    test('dia sem turno', () => expect(dayLabel(const []), 'Fechado'));
  });
}

void _casoVinteQuatroHoras() {
  test('um lugar de 24 horas nao diz que fecha a meia-noite', () {
    final sempre = OpeningHours.fromJson(const {
      'ter': ['00:00-00:00'],
    });
    final s = sempre.statusAt(DateTime(2026, 11, 24, 23, 40));
    expect(s.isOpen, isTrue);
    expect(s.allDay, isTrue);
    expect(statusLine(s, DateTime(2026, 11, 24, 23, 40)), 'Aberto · 24 horas',
        reason: '"aberto ate as 00:00" le-se como prestes a fechar');
  });

  test('um turno normal nao e marcado como 24 horas', () {
    final loja = OpeningHours.fromJson(const {
      'ter': ['09:00-18:00'],
    });
    expect(loja.statusAt(DateTime(2026, 11, 24, 10, 0)).allDay, isFalse);
  });
}
