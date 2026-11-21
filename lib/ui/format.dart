/// Texto em portugues para o que o dominio calculou.
///
/// Sem import de Flutter de proposito: assim as frases que a tela mostra
/// podem ser testadas sem abrir tela nenhuma.
library;

import '../domain/opening_hours.dart';

String _twoDigits(int n) => n.toString().padLeft(2, '0');

/// `18:05`
String clock(DateTime when) => '${_twoDigits(when.hour)}:${_twoDigits(when.minute)}';

/// `18:05` a partir de minutos desde a meia-noite (aceita passar de um dia).
String clockFromMinutes(int minutes) {
  final m = minutes % minutesPerDay;
  return '${_twoDigits(m ~/ 60)}:${_twoDigits(m % 60)}';
}

const Map<int, String> _long = {
  DateTime.monday: 'segunda-feira',
  DateTime.tuesday: 'terça-feira',
  DateTime.wednesday: 'quarta-feira',
  DateTime.thursday: 'quinta-feira',
  DateTime.friday: 'sexta-feira',
  DateTime.saturday: 'sábado',
  DateTime.sunday: 'domingo',
};

String weekdayLong(int weekday) => _long[weekday] ?? '';

/// Quantos dias inteiros separam dois instantes, ignorando a hora.
int daysBetween(DateTime from, DateTime to) {
  final a = DateTime(from.year, from.month, from.day);
  final b = DateTime(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

/// Como um turno aparece na tabela de horarios: `18:00 as 02:00`.
String shiftLabel(TimeRange shift) {
  if (shift.duration >= minutesPerDay) return '24 horas';
  return '${clockFromMinutes(shift.start)} às ${clockFromMinutes(shift.end)}';
}

/// Os turnos de um dia, ou o aviso de que o lugar nao abre nesse dia.
String dayLabel(List<TimeRange> shifts) {
  if (shifts.isEmpty) return 'Fechado';
  return shifts.map(shiftLabel).join(' e ');
}

/// A frase principal do cartao.
///
/// Exemplos: `Aberto até às 18:00`, `Fechado · abre amanhã às 09:00`,
/// `Fechado · abre segunda-feira às 09:00`.
String statusLine(OpenStatus status, DateTime now) {
  final changesAt = status.changesAt;

  if (status.isOpen) {
    if (status.allDay) return 'Aberto · 24 horas';
    if (changesAt == null) return 'Aberto';
    final days = daysBetween(now, changesAt);
    // Um turno que vira a noite fecha "amanhã" no calendario, mas quem le
    // esta dentro da mesma noite — dizer o dia so confunde.
    if (days <= 1) return 'Aberto até às ${clock(changesAt)}';
    return 'Aberto até ${weekdayLong(changesAt.weekday)} às ${clock(changesAt)}';
  }

  if (changesAt == null) return 'Horário não cadastrado';

  final days = daysBetween(now, changesAt);
  if (days == 0) return 'Fechado · abre às ${clock(changesAt)}';
  if (days == 1) return 'Fechado · abre amanhã às ${clock(changesAt)}';
  return 'Fechado · abre ${weekdayLong(changesAt.weekday)} às ${clock(changesAt)}';
}

const String _accented = 'aaaaaeeeeiiiiooooouuuucn';
const String _accents = 'áàâãäéèêëíìîïóòôõöúùûüçñ';

/// Tira acento e caixa para a busca.
///
/// Quem procura "cafe" tem que achar "Café Araucária" e quem digita "açai"
/// tem que achar "Açaí do Parque" — ninguem acentua ao buscar no celular.
String deaccent(String text) {
  final out = StringBuffer();
  for (final ch in text.toLowerCase().split('')) {
    final i = _accents.indexOf(ch);
    out.write(i >= 0 ? _accented[i] : ch);
  }
  return out.toString();
}
