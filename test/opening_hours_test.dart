import 'package:flutter_test/flutter_test.dart';
import 'package:ta_aberto/domain/opening_hours.dart';

/// Os casos que fazem um app de "esta aberto agora" errar.
///
/// As datas sao reais e foram conferidas: 21/11/2026 cai num sabado,
/// 22 num domingo, 23 numa segunda e 24 numa terca.
void main() {
  DateTime sabado(int h, int m) => DateTime(2026, 11, 21, h, m);
  DateTime domingo(int h, int m) => DateTime(2026, 11, 22, h, m);
  DateTime segunda(int h, int m) => DateTime(2026, 11, 23, h, m);
  DateTime terca(int h, int m) => DateTime(2026, 11, 24, h, m);

  // Guarda contra um erro de digitacao nas datas acima tornar todo o
  // resto deste arquivo sem sentido.
  test('as datas usadas nos testes caem nos dias que dizem cair', () {
    expect(sabado(0, 0).weekday, DateTime.saturday);
    expect(domingo(0, 0).weekday, DateTime.sunday);
    expect(segunda(0, 0).weekday, DateTime.monday);
    expect(terca(0, 0).weekday, DateTime.tuesday);
  });

  group('TimeRange', () {
    test('le um turno comum', () {
      final r = TimeRange.parse('09:00-18:00');
      expect(r.start, 9 * 60);
      expect(r.end, 18 * 60);
      expect(r.crossesMidnight, isFalse);
    });

    test('um turno que termina antes de comecar vira a noite', () {
      final r = TimeRange.parse('18:00-02:00');
      expect(r.start, 18 * 60);
      expect(r.end, 26 * 60,
          reason: '02:00 do dia seguinte sao 26h contadas do dia que abriu');
      expect(r.crossesMidnight, isTrue);
    });

    test('recusa o que nao e horario em vez de inventar um', () {
      expect(() => TimeRange.parse('abre cedo'), throwsFormatException);
      expect(() => TimeRange.parse('25:00-26:00'), throwsFormatException);
      expect(() => TimeRange.parse('09:00'), throwsFormatException);
      expect(() => TimeRange.parse('09:70-10:00'), throwsFormatException);
    });

    test('ida e volta pelo texto preserva o turno', () {
      for (final s in ['09:00-18:00', '18:00-02:00', '00:00-23:59']) {
        expect(TimeRange.parse(s).toString(), s);
      }
    });
  });

  group('horario comercial 09:00-18:00 de segunda a sexta', () {
    final loja = OpeningHours.fromJson(const {
      'seg': ['09:00-18:00'],
      'ter': ['09:00-18:00'],
      'qua': ['09:00-18:00'],
      'qui': ['09:00-18:00'],
      'sex': ['09:00-18:00'],
    });

    test('aberto no meio do expediente', () {
      expect(loja.isOpenAt(terca(10, 30)), isTrue);
    });

    test('fechado depois do expediente', () {
      expect(loja.isOpenAt(terca(20, 0)), isFalse);
    });

    test('fechado no dia em que nao abre', () {
      expect(loja.isOpenAt(domingo(10, 30)), isFalse);
    });

    test('abre no minuto da abertura e fecha no minuto do fechamento', () {
      expect(loja.isOpenAt(terca(9, 0)), isTrue, reason: 'as 09:00 ja abriu');
      expect(loja.isOpenAt(terca(8, 59)), isFalse);
      expect(loja.isOpenAt(terca(17, 59)), isTrue);
      expect(loja.isOpenAt(terca(18, 0)), isFalse,
          reason: 'as 18:00 em ponto ja fechou');
    });
  });

  group('bar que abre 18:00 e fecha 02:00 — o caso que quebra o ingenuo', () {
    final bar = OpeningHours.fromJson(const {
      'sex': ['18:00-02:00'],
      'sab': ['18:00-02:00'],
    });

    test('aberto na noite de sabado', () {
      expect(bar.isOpenAt(sabado(23, 0)), isTrue);
    });

    test('aberto a 1h da manha de domingo, pelo turno do sabado', () {
      expect(bar.isOpenAt(domingo(1, 0)), isTrue,
          reason: 'domingo nao tem turno proprio; quem vale e o de sabado');
    });

    test('fechado as 3h da manha de domingo', () {
      expect(bar.isOpenAt(domingo(3, 0)), isFalse);
    });

    test('fechado na tarde de sabado, antes de abrir', () {
      expect(bar.isOpenAt(sabado(15, 0)), isFalse);
    });

    test('fechado na madrugada de sabado — sexta tambem vira, e ja acabou', () {
      expect(bar.isOpenAt(sabado(1, 0)), isTrue,
          reason: 'o turno da sexta vai ate 02:00 de sabado');
      expect(bar.isOpenAt(sabado(2, 30)), isFalse);
    });
  });

  group('restaurante com dois turnos no mesmo dia', () {
    final rest = OpeningHours.fromJson(const {
      'ter': ['11:00-14:00', '18:00-23:00'],
    });

    test('aberto no almoco', () => expect(rest.isOpenAt(terca(12, 0)), isTrue));
    test('aberto na janta', () => expect(rest.isOpenAt(terca(19, 0)), isTrue));
    test('fechado entre os dois turnos', () {
      expect(rest.isOpenAt(terca(15, 30)), isFalse,
          reason: 'as 15:30 fica no buraco entre almoco e janta');
    });
  });

  group('o que o app mostra alem de aberto/fechado', () {
    final loja = OpeningHours.fromJson(const {
      'seg': ['09:00-18:00'],
      'ter': ['09:00-18:00'],
      'qua': ['09:00-18:00'],
    });
    final bar = OpeningHours.fromJson(const {
      'sab': ['18:00-02:00'],
    });

    test('aberto: diz a que horas fecha', () {
      final s = loja.statusAt(terca(10, 0));
      expect(s.isOpen, isTrue);
      expect(s.changesAt, terca(18, 0));
    });

    test('fechado: diz quando abre de novo', () {
      final s = loja.statusAt(terca(20, 0));
      expect(s.isOpen, isFalse);
      expect(s.changesAt, DateTime(2026, 11, 25, 9, 0), reason: 'quarta 09:00');
    });

    test('fechado num dia sem turno: pula para o proximo dia que abre', () {
      final s = loja.statusAt(domingo(10, 0));
      expect(s.isOpen, isFalse);
      expect(s.changesAt, segunda(9, 0));
    });

    test('turno que vira a noite: o fechamento cai no dia seguinte', () {
      final s = bar.statusAt(sabado(23, 30));
      expect(s.isOpen, isTrue);
      expect(s.changesAt, domingo(2, 0));
    });

    test('sem nenhum horario cadastrado nao inventa resposta', () {
      const vazio = OpeningHours.empty;
      final s = vazio.statusAt(terca(10, 0));
      expect(s.isOpen, isFalse);
      expect(s.changesAt, isNull,
          reason: 'nao sabemos quando abre — melhor nulo do que um chute');
      expect(vazio.isUnknown, isTrue);
    });
  });

  group('json', () {
    test('ida e volta preserva os horarios', () {
      const json = {
        'ter': ['11:00-14:00', '18:00-23:00'],
        'sab': ['18:00-02:00'],
      };
      final h = OpeningHours.fromJson(json);
      expect(h.toJson(), json);
    });

    test('ignora dia com nome que nao existe em vez de estourar', () {
      final h = OpeningHours.fromJson(const {
        'ter': ['09:00-18:00'],
        'quartafeira': ['09:00-18:00'],
      });
      expect(h.toJson(), {
        'ter': ['09:00-18:00']
      });
    });

    test('ignora turno escrito errado mas mantem os certos do mesmo dia', () {
      final h = OpeningHours.fromJson(const {
        'ter': ['09:00-18:00', 'de manha'],
      });
      expect(h.toJson(), {
        'ter': ['09:00-18:00']
      });
    });
  });
}
