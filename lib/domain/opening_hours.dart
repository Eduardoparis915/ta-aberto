/// Horarios de funcionamento e a conta de "esta aberto agora".
///
/// Nada aqui conhece tela, arquivo ou rede, e o instante chega sempre por
/// parametro — nunca `DateTime.now()` escondido dentro da conta. E o que
/// torna possivel testar a meia-noite de um sabado sem esperar o sabado.
library;

/// Minutos num dia. Um turno que passa disso virou a noite.
const int minutesPerDay = 24 * 60;

/// Um turno de atendimento.
///
/// [start] e [end] sao minutos contados da meia-noite do dia em que o turno
/// **comeca**. Um bar que abre as 18h e fecha as 2h tem `start` 1080 e `end`
/// 1560 — e nao 120. Guardar o fim ja esticado e o que faz a comparacao
/// `start <= agora < end` continuar valendo depois da meia-noite, em vez de
/// precisar de um caso especial em cada lugar que le um horario.
class TimeRange {
  final int start;
  final int end;

  const TimeRange(this.start, this.end);

  static final RegExp _format = RegExp(r'^(\d{1,2}):(\d{2})-(\d{1,2}):(\d{2})$');

  /// Le `HH:MM-HH:MM`. Lanca [FormatException] no que nao for isso.
  factory TimeRange.parse(String text) {
    final m = _format.firstMatch(text.trim());
    if (m == null) {
      throw FormatException('turno fora do formato HH:MM-HH:MM', text);
    }
    final startHour = int.parse(m[1]!);
    final startMinute = int.parse(m[2]!);
    final endHour = int.parse(m[3]!);
    final endMinute = int.parse(m[4]!);
    if (startHour > 23 || endHour > 23 || startMinute > 59 || endMinute > 59) {
      throw FormatException('hora ou minuto fora da faixa', text);
    }
    final start = startHour * 60 + startMinute;
    var end = endHour * 60 + endMinute;
    // Fechar antes de abrir so pode significar que virou a noite.
    if (end <= start) end += minutesPerDay;
    return TimeRange(start, end);
  }

  bool get crossesMidnight => end > minutesPerDay;

  /// Quantos minutos o turno dura.
  int get duration => end - start;

  static String _asClock(int minutes) {
    final m = minutes % minutesPerDay;
    final h = (m ~/ 60).toString().padLeft(2, '0');
    return '$h:${(m % 60).toString().padLeft(2, '0')}';
  }

  @override
  String toString() => '${_asClock(start)}-${_asClock(end)}';

  @override
  bool operator ==(Object other) =>
      other is TimeRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// Resposta do app: aberto ou fechado, e quando isso muda.
///
/// [changesAt] e a hora de fechar quando esta aberto, e a proxima abertura
/// quando esta fechado. E nulo quando nao da para saber — um lugar sem
/// horario cadastrado nao recebe um palpite.
class OpenStatus {
  final bool isOpen;
  final DateTime? changesAt;

  /// O turno em curso cobre o dia inteiro.
  ///
  /// Sem isto um lugar de 24 horas aparece como "aberto até às 00:00", que é
  /// verdade no relógio e mentira na prática: lê-se como "está prestes a
  /// fechar" justamente no lugar que nunca fecha.
  final bool allDay;

  const OpenStatus({
    required this.isOpen,
    required this.changesAt,
    this.allDay = false,
  });

  @override
  String toString() =>
      'OpenStatus(isOpen: $isOpen, changesAt: $changesAt, allDay: $allDay)';
}

/// As chaves usadas no JSON, na ordem em que a semana e lida.
const Map<String, int> _weekdayKeys = {
  'seg': DateTime.monday,
  'ter': DateTime.tuesday,
  'qua': DateTime.wednesday,
  'qui': DateTime.thursday,
  'sex': DateTime.friday,
  'sab': DateTime.saturday,
  'dom': DateTime.sunday,
};

/// A semana inteira de um lugar.
class OpeningHours {
  /// Turnos por dia, com as chaves de [DateTime.monday] a [DateTime.sunday].
  /// Um dia sem turno simplesmente nao aparece.
  final Map<int, List<TimeRange>> byWeekday;

  const OpeningHours(this.byWeekday);

  /// Um lugar cujo horario ninguem preencheu ainda.
  static const OpeningHours empty = OpeningHours({});

  bool get isUnknown => byWeekday.isEmpty;

  /// Le o mapa do JSON.
  ///
  /// Um dia com nome desconhecido ou um turno escrito errado e **descartado**,
  /// e o resto do lugar sobrevive. Esse arquivo tambem recebe o que foi
  /// digitado na tela de cadastro, e perder a padaria inteira porque uma
  /// linha saiu torta e pior do que perder a linha.
  factory OpeningHours.fromJson(Map<String, dynamic> json) {
    final parsed = <int, List<TimeRange>>{};
    for (final entry in json.entries) {
      final weekday = _weekdayKeys[entry.key.trim().toLowerCase()];
      if (weekday == null) continue;
      final value = entry.value;
      if (value is! List) continue;
      final shifts = <TimeRange>[];
      for (final item in value) {
        if (item is! String) continue;
        try {
          shifts.add(TimeRange.parse(item));
        } on FormatException {
          continue;
        }
      }
      if (shifts.isEmpty) continue;
      shifts.sort((a, b) => a.start.compareTo(b.start));
      parsed[weekday] = shifts;
    }
    return OpeningHours(parsed);
  }

  Map<String, List<String>> toJson() {
    final out = <String, List<String>>{};
    for (final entry in _weekdayKeys.entries) {
      final shifts = byWeekday[entry.value];
      if (shifts == null || shifts.isEmpty) continue;
      out[entry.key] = shifts.map((s) => s.toString()).toList();
    }
    return out;
  }

  List<TimeRange> shiftsOn(int weekday) =>
      byWeekday[weekday] ?? const <TimeRange>[];

  bool isOpenAt(DateTime when) => _activeShift(when) != null;

  OpenStatus statusAt(DateTime when) {
    final active = _activeShift(when);
    if (active != null) {
      return OpenStatus(
        isOpen: true,
        changesAt: active.closesAt,
        allDay: active.shift.duration >= minutesPerDay,
      );
    }
    if (isUnknown) {
      return const OpenStatus(isOpen: false, changesAt: null);
    }
    return OpenStatus(isOpen: false, changesAt: _nextOpeningAfter(when));
  }

  /// Monta a hora da parede somando [minutes] a meia-noite de [day].
  ///
  /// Passar de 1440 minutos cai no dia seguinte sozinho: `DateTime` normaliza
  /// os campos. Somar um `Duration` faria quase a mesma coisa, mas contaria
  /// horas absolutas e erraria o dia numa virada de horario de verao.
  static DateTime _wallClock(DateTime day, int minutes) =>
      DateTime(day.year, day.month, day.day, 0, minutes);

  /// O turno que cobre [when], com a hora em que ele fecha.
  ({TimeRange shift, DateTime closesAt})? _activeShift(DateTime when) {
    final minutes = when.hour * 60 + when.minute;

    for (final shift in shiftsOn(when.weekday)) {
      if (minutes >= shift.start && minutes < shift.end) {
        return (shift: shift, closesAt: _wallClock(when, shift.end));
      }
    }

    // A madrugada de hoje ainda pode pertencer ao turno de ontem. Sem este
    // trecho, 1h da manha de domingo le o domingo — que costuma estar vazio —
    // e o bar aberto desde sabado as 18h aparece como fechado.
    final yesterday = DateTime(when.year, when.month, when.day - 1);
    for (final shift in shiftsOn(yesterday.weekday)) {
      if (!shift.crossesMidnight) continue;
      if (minutes + minutesPerDay < shift.end) {
        return (shift: shift, closesAt: _wallClock(yesterday, shift.end));
      }
    }

    return null;
  }

  /// A proxima abertura a partir de [when], olhando no maximo uma semana.
  DateTime? _nextOpeningAfter(DateTime when) {
    final minutes = when.hour * 60 + when.minute;
    for (var offset = 0; offset <= 7; offset++) {
      final day = DateTime(when.year, when.month, when.day + offset);
      for (final shift in shiftsOn(day.weekday)) {
        // Hoje, o que ja abriu nao conta como proxima abertura.
        if (offset == 0 && shift.start <= minutes) continue;
        return _wallClock(day, shift.start);
      }
    }
    return null;
  }
}
