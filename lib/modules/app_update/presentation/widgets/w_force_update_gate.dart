import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:quran/modules/app_update/domain/entities/e_app_update.dart';
import 'package:quran/modules/app_update/presentation/cubits/cb_app_update.dart';
import 'package:quran/modules/app_update/presentation/cubits/s_app_update.dart';
import 'package:quran/modules/app_update/presentation/widgets/w_force_update_view.dart';

/// Holds the whole app behind [WForceUpdateView] while an update is required.
///
/// Mounted once in [MaterialApp.router]'s `builder`, around the Navigator, so
/// the screen sits above every route, dialog and toast, and nothing — a
/// notification tap, a home-widget tap, a deep link — can surface a screen
/// over it. The app underneath is also cut off from touch, focus and the
/// screen reader, not merely hidden.
///
/// The wrappers around [child] are always present and only toggled, so
/// blocking never rebuilds the Navigator or loses its state.
class WForceUpdateGate extends StatelessWidget {
  const WForceUpdateGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<CBAppUpdate, SAppUpdate, EAppUpdate?>(
      bloc: Modular.get<CBAppUpdate>(),
      selector: (s) => s.blockingUpdate,
      builder: (_, update) {
        final blocked = update != null;
        return Stack(
          children: [
            ExcludeSemantics(
              excluding: blocked,
              child: ExcludeFocus(
                excluding: blocked,
                child: IgnorePointer(ignoring: blocked, child: child),
              ),
            ),
            if (update != null) Positioned.fill(child: WForceUpdateView(update: update)),
          ],
        );
      },
    );
  }
}
