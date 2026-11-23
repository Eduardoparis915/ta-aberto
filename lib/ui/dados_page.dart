import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../data/backup.dart';

/// Onde os dados moram, e como levá-los embora.
///
/// Tudo que a pessoa cadastra vive no armazenamento deste navegador. Sem uma
/// saída, limpar os dados do site apaga o trabalho de cadastrar uma cidade
/// inteira — e ninguém faz esse trabalho sem uma rede embaixo.
class DadosPage extends StatefulWidget {
  final AppState state;

  const DadosPage({super.key, required this.state});

  @override
  State<DadosPage> createState() => _DadosPageState();
}

class _DadosPageState extends State<DadosPage> {
  final TextEditingController _colado = TextEditingController();
  String? _erro;

  AppState get state => widget.state;

  @override
  void dispose() {
    _colado.dispose();
    super.dispose();
  }

  Backup get _copia => state.places.montarBackup(state.reviews.all());

  Future<void> _copiar() async {
    await Clipboard.setData(ClipboardData(text: _copia.toText()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Cópia na área de transferência. Cole num arquivo seguro.'),
    ));
  }

  Future<void> _restaurar() async {
    setState(() => _erro = null);
    final Backup copia;
    try {
      copia = lerBackup(_colado.text);
    } on BackupInvalido catch (e) {
      setState(() => _erro = e.motivo);
      return;
    }
    if (copia.vazio) {
      setState(() => _erro = 'Essa cópia não tem nada dentro.');
      return;
    }

    final resumo = await state.restaurarDe(copia);
    if (!mounted) return;
    _colado.clear();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Restaurado: ${resumo.lugares} '
          '${resumo.lugares == 1 ? "lugar" : "lugares"}'
          '${resumo.cidades > 0 ? " e ${resumo.cidades} cidade(s)" : ""}.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final copia = _copia;

    return Scaffold(
      appBar: AppBar(title: const Text('Meus dados')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        size: 20, color: theme.colorScheme.tertiary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tudo que você cadastra fica guardado neste navegador, '
                        'neste aparelho. Não vai para servidor nenhum — e se '
                        'você limpar os dados do site, some.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text('O que você tem hoje',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              _contagem(context, Icons.storefront_outlined,
                  copia.lugares.length, 'lugar cadastrado', 'lugares cadastrados'),
              _contagem(context, Icons.location_city_outlined,
                  copia.cidades.length, 'cidade sua', 'cidades suas'),
              _contagem(context, Icons.star_outline, copia.avaliacoes.length,
                  'avaliação', 'avaliações'),
              _contagem(context, Icons.favorite_border, copia.favoritos.length,
                  'favorito', 'favoritos'),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: copia.vazio ? null : _copiar,
                icon: const Icon(Icons.copy_all_outlined),
                label: const Text('Copiar cópia de segurança'),
              ),
              if (copia.vazio)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Você ainda não cadastrou nada seu — só há os exemplos, '
                    'que já vêm com o app.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              const SizedBox(height: 32),
              Text('Restaurar',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                'Cole aqui uma cópia e os lugares entram junto com os que já '
                'existem. Nada é apagado.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _colado,
                maxLines: 6,
                minLines: 4,
                style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                decoration: InputDecoration(
                  hintText: '{ "app": "ta-aberto", ... }',
                  errorText: _erro,
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _restaurar,
                icon: const Icon(Icons.restore),
                label: const Text('Restaurar do texto colado'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contagem(BuildContext context, IconData icone, int n,
      String singular, String plural) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icone, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Text('$n ', style: theme.textTheme.titleMedium),
          Text(n == 1 ? singular : plural, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
