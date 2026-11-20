import 'dart:async';

import 'package:flutter/widgets.dart';

import '../app_state.dart';

/// Mantem o "agora" do app em dia enquanto houver tela montada.
///
/// Fica aqui, e nao dentro do [AppState], porque um timer so faz sentido
/// enquanto existe tela para avisar. Como efeito util, um estado montado em
/// teste nao sai disparando relogio.
class ClockTicker extends StatefulWidget {
  final AppState state;
  final Widget child;
  final Duration interval;

  const ClockTicker({
    super.key,
    required this.state,
    required this.child,
    this.interval = const Duration(seconds: 30),
  });

  @override
  State<ClockTicker> createState() => _ClockTickerState();
}

class _ClockTickerState extends State<ClockTicker> with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(widget.interval, (_) => widget.state.refreshNow());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Voltar para o app depois de um tempo fora tem que mostrar a hora certa
    // na hora, sem esperar o proximo tique.
    if (state == AppLifecycleState.resumed) widget.state.refreshNow();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
