import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_state.dart';
import '../data/local_store.dart';
import '../domain/opening_hours.dart';
import '../domain/place.dart';
import 'format.dart';
import 'widgets.dart';

const List<int> _week = [
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
  DateTime.saturday,
  DateTime.sunday,
];

/// Cadastra um lugar novo ou corrige um existente.
class PlaceFormPage extends StatefulWidget {
  final AppState state;
  final Place? existing;

  const PlaceFormPage({super.key, required this.state, this.existing});

  @override
  State<PlaceFormPage> createState() => _PlaceFormPageState();
}

class _PlaceFormPageState extends State<PlaceFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late PlaceKind _kind;
  late String _cityId;
  late Map<int, List<TimeRange>> _hours;

  /// Ligado quando alguém tenta salvar sem nenhum horário. Um lugar sem
  /// horário aparece fechado para sempre — não responde a pergunta do site.
  bool _faltaHorario = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _name = TextEditingController(text: p?.name ?? '');
    _address = TextEditingController(text: p?.address ?? '');
    _phone = TextEditingController(text: p?.phone ?? '');
    _kind = p?.kind ?? PlaceKind.restaurante;
    _cityId = p?.cityId ?? widget.state.cityId;
    _hours = {
      for (final day in _week)
        day: List<TimeRange>.from(p?.hours.shiftsOn(day) ?? const []),
    };
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _addShift(int weekday) async {
    final opens = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      helpText: 'Que horas ABRE em ${weekdayLong(weekday)}',
    );
    if (opens == null || !mounted) return;

    final closes = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (opens.hour + 8) % 24, minute: opens.minute),
      helpText: 'Que horas FECHA em ${weekdayLong(weekday)}',
    );
    if (closes == null || !mounted) return;

    // Fechar antes de abrir e lido como "vira a noite" pelo proprio
    // TimeRange — e o caso do bar que fecha as 2h.
    final shift = TimeRange(
      opens.hour * 60 + opens.minute,
      () {
        final s = opens.hour * 60 + opens.minute;
        var e = closes.hour * 60 + closes.minute;
        if (e <= s) e += minutesPerDay;
        return e;
      }(),
    );

    setState(() {
      _hours[weekday] = [..._hours[weekday]!, shift]
        ..sort((a, b) => a.start.compareTo(b.start));
      _faltaHorario = false;
    });
  }

  void _copyTo(int from, List<int> targets) {
    setState(() {
      for (final day in targets) {
        _hours[day] = List<TimeRange>.from(_hours[from]!);
      }
    });
  }

  Future<void> _save() async {
    final camposOk = _formKey.currentState!.validate();
    final temHorario = _hours.values.any((turnos) => turnos.isNotEmpty);
    setState(() => _faltaHorario = !temHorario);
    if (!camposOk || !temHorario) return;

    final json = <String, List<String>>{};
    const keys = {
      DateTime.monday: 'seg',
      DateTime.tuesday: 'ter',
      DateTime.wednesday: 'qua',
      DateTime.thursday: 'qui',
      DateTime.friday: 'sex',
      DateTime.saturday: 'sab',
      DateTime.sunday: 'dom',
    };
    for (final day in _week) {
      final shifts = _hours[day]!;
      if (shifts.isEmpty) continue;
      json[keys[day]!] = shifts.map((s) => s.toString()).toList();
    }

    final phone = _phone.text.trim();
    final place = Place(
      id: widget.existing?.id ?? IdGenerator.next('lug'),
      cityId: _cityId,
      name: _name.text.trim(),
      kind: _kind,
      address: _address.text.trim(),
      phone: phone.isEmpty ? null : phone,
      hours: OpeningHours.fromJson(json),
      // Um lugar que passou por aqui foi conferido por uma pessoa, entao
      // deixa de carregar a marca de inventado.
      isExample: false,
    );

    await widget.state.savePlace(place);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (context.canPop()) {
      context.pop();
    } else {
      // Entrou direto pelo endereço de cadastro: não há para onde voltar.
      context.go('/');
    }
    messenger.showSnackBar(SnackBar(
      content: Text(_isEditing
          ? '${place.name} atualizado.'
          : '${place.name} cadastrado.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) => _build(context, limites.maxWidth),
    );
  }

  Widget _build(BuildContext context, double largura) {
    final duasColunas = largura >= bpDuasColunasPagina;
    final dados = _camposDoLugar(context);
    final horarios = _camposDeHorario(context);
    final botao = _botaoSalvar(context);

    return Scaffold(
      appBar: BarraDoSite(
        titulo: _isEditing ? 'Editar lugar' : 'Novo lugar',
        largura: largura,
      ),
      // Em coluna única o botão fica fixo embaixo, ao alcance do polegar.
      // Na tela larga ele acompanha o formulário: uma faixa de ponta a ponta
      // num monitor não parece um botão, parece um rodapé.
      bottomNavigationBar: duasColunas
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: botao,
              ),
            ),
      body: Form(
        key: _formKey,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: larguraMaximaDoSite),
            child: duasColunas
                ? SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 40),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 420,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              dados,
                              const SizedBox(height: 26),
                              botao,
                            ],
                          ),
                        ),
                        const SizedBox(width: 36),
                        // Teto na coluna de horários: esticada por um monitor
                        // inteiro, cada linha vira um vão entre o dia e o
                        // botão de somar.
                        Expanded(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 560),
                            child: horarios,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      dados,
                      const SizedBox(height: 26),
                      horarios,
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _botaoSalvar(BuildContext context) => FilledButton.icon(
        onPressed: _save,
        icon: const Icon(Icons.check),
        label: Text(_isEditing ? 'Salvar alterações' : 'Cadastrar lugar'),
      );

  Widget _camposDoLugar(BuildContext context) {
    final theme = Theme.of(context);
    final cities = widget.state.cities;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nome do lugar *',
            border: OutlineInputBorder(),
          ),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'O nome é obrigatório' : null,
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<PlaceKind>(
          initialValue: _kind,
          decoration: const InputDecoration(
            labelText: 'Tipo',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final k in PlaceKind.values)
              DropdownMenuItem(value: k, child: Text(k.label)),
          ],
          onChanged: (k) => setState(() => _kind = k ?? _kind),
        ),
        const SizedBox(height: 14),
        if (cities.isNotEmpty)
          DropdownButtonFormField<String>(
            initialValue: cities.any((c) => c.id == _cityId) ? _cityId : null,
            decoration: const InputDecoration(
              labelText: 'Cidade',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final c in cities)
                DropdownMenuItem(value: c.id, child: Text(c.label)),
            ],
            onChanged: (id) => setState(() => _cityId = id ?? _cityId),
          ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _address,
          decoration: const InputDecoration(
            labelText: 'Endereço *',
            hintText: 'Rua, número e bairro',
            border: OutlineInputBorder(),
          ),
          validator: (v) => (v == null || v.trim().isEmpty)
              ? 'O endereço é obrigatório'
              : null,
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Telefone',
            border: OutlineInputBorder(),
          ),
        ),
        if (widget.existing?.isExample == true) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.tertiaryContainer.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Este lugar veio marcado como EXEMPLO. Ao salvar, a marca sai — '
              'o app passa a tratá-lo como um lugar real conferido por você.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ],
    );
  }

  Widget _camposDeHorario(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Horários',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
          'Toque em + para marcar a hora de abrir e a de fechar. Se fechar for '
          'antes de abrir, o app entende que vira a noite — como um bar que '
          'fecha às 02:00.',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        if (_faltaHorario) ...[
          const SizedBox(height: 8),
          Text(
            'Marque o horário de pelo menos um dia.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.error),
          ),
        ],
        const SizedBox(height: 12),
        for (final day in _week) _dayRow(context, day),
      ],
    );
  }

  Widget _dayRow(BuildContext context, int weekday) {
    final theme = Theme.of(context);
    final shifts = _hours[weekday]!;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 104,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  weekdayLong(weekday),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            Expanded(
              child: shifts.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        'Fechado',
                        style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                    )
                  : Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (var i = 0; i < shifts.length; i++)
                          InputChip(
                            label: Text(shiftLabel(shifts[i])),
                            onDeleted: () => setState(() {
                              _hours[weekday] = [...shifts]..removeAt(i);
                            }),
                          ),
                      ],
                    ),
            ),
            IconButton(
              tooltip: 'Adicionar horário',
              onPressed: () => _addShift(weekday),
              icon: const Icon(Icons.add_circle_outline),
            ),
            if (shifts.isNotEmpty)
              PopupMenuButton<String>(
                tooltip: 'Copiar este horário',
                icon: const Icon(Icons.copy_all_outlined, size: 20),
                onSelected: (value) {
                  if (value == 'uteis') {
                    _copyTo(weekday, const [
                      DateTime.monday,
                      DateTime.tuesday,
                      DateTime.wednesday,
                      DateTime.thursday,
                      DateTime.friday,
                    ]);
                  } else {
                    _copyTo(weekday, _week);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                      value: 'uteis', child: Text('Copiar para seg a sex')),
                  PopupMenuItem(
                      value: 'todos', child: Text('Copiar para todos os dias')),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
