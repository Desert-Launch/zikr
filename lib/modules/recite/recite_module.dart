import 'package:flutter_modular/flutter_modular.dart';
import 'package:quran/core/services/routes/routes_names.dart';
import 'package:quran/modules/recite/presentation/screens/sn_recite.dart';

/// Home › Recite: the web recitation checker. Nothing to bind — the page does
/// the work; the app only gates it on the microphone (see `SNHome`).
class ReciteModule extends Module {
  @override
  void binds(Injector i) {}

  @override
  void routes(RouteManager r) {
    r.child(ReciteRoutes.home, child: (_) => const SNRecite());
  }
}
