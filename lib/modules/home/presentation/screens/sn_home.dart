import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:quran/core/assets/assets.gen.dart';
import 'package:quran/core/extension/build_context.dart';
import 'package:quran/core/services/routes/routes_names.dart';
import 'package:quran/core/utils/helper/app_alert.dart';
import 'package:quran/core/widgets/w_shared_scaffold.dart';
import 'package:quran/modules/home/presentation/widgets/w_home_feature_card.dart';
import 'package:quran/modules/home/presentation/widgets/w_home_header_banner.dart';
import 'package:quran/modules/home/presentation/widgets/w_home_wide_feature.dart';
import 'package:quran/modules/prayer/presentation/cubits/cb_prayer_times.dart';
import 'package:quran/modules/quran/presentation/cubits/cb_daily_verse.dart';
import 'package:quran/modules/recite/presentation/widgets/w_recite_mic_dialog.dart';

class SNHome extends StatefulWidget {
  const SNHome({super.key});

  @override
  State<SNHome> createState() => _SNHomeState();
}

class _SNHomeState extends State<SNHome> {
  static const _green = Color(0xFF007A58);
  static const _gold = Color(0xFFD6A72C);
  static const _canvas = Color(0xFFF6F5F2);

  late final CBPrayerTimes _prayerCubit = Modular.get<CBPrayerTimes>();
  late final CBDailyVerse _verseCubit = Modular.get<CBDailyVerse>();
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    Future.microtask(_prayerCubit.refresh);
    Future.microtask(_verseCubit.load);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Recite records the user, so it opens only once the microphone is granted.
  /// Already blocked → the system won't ask again, so point to settings; denied
  /// just now → say why nothing opened and leave the next tap to ask again.
  Future<void> _openRecite() async {
    final mic = Permission.microphone;
    final current = await mic.status;
    if (!mounted) return;
    if (current.isPermanentlyDenied || current.isRestricted) {
      await WReciteMicDialog.show(context);
      return;
    }
    final granted = current.isGranted || (await mic.request()).isGranted;
    if (!mounted) return;
    if (granted) {
      unawaited(Modular.to.pushNamed(ReciteRoutes.fullHome()));
    } else {
      AppAlert.error('recite_mic_denied'.tr());
    }
  }

  @override
  Widget build(BuildContext context) {
    return WSharedScaffold(
      backgroundColor: _canvas,
      withSafeArea: false,
      padding: EdgeInsets.zero,
      body: BlocProvider.value(
        value: _prayerCubit,
        child: RefreshIndicator(
          color: _green,
          onRefresh: _prayerCubit.refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: WHomeHeaderBanner(green: _green, gold: _gold),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 24.h),
                sliver: SliverList.list(children: _buildGrid(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildGrid(BuildContext context) {
    // Four tiles across on a tablet instead of two. The design width doubles to
    // 780 there (see `ScreenUtilInit` in main), so a two-up row makes each tile
    // nearly 370pt wide — a banner with a small icon marooned in it — and pushes
    // most of the grid below the fold. The wide features stay full-width; those
    // are deliberately banners.
    final perRow = context.isTablet ? 4 : 2;

    Widget gap() => SizedBox(height: 10.h);

    // Lays [cards] out `perRow` to a line, gap-separated. A trailing short line
    // is padded with empty slots so its tiles keep the width they'd have in a
    // full row instead of stretching to fill it.
    List<Widget> grid(List<WHomeFeatureCard> cards) {
      final rows = <Widget>[];
      for (var i = 0; i < cards.length; i += perRow) {
        final end = i + perRow;
        final slice = cards.sublist(i, end > cards.length ? cards.length : end);
        final children = <Widget>[];
        for (var slot = 0; slot < perRow; slot++) {
          if (slot > 0) children.add(SizedBox(width: 10.w));
          children.add(
            Expanded(
              child: slot < slice.length ? slice[slot] : const SizedBox(),
            ),
          );
        }
        if (rows.isNotEmpty) rows.add(gap());
        // Stretched to the tallest tile: with a large system font one title
        // can wrap where its neighbour doesn't, and the pair should still match.
        rows.add(
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        );
      }
      return rows;
    }

    return [
      // Continue-reading CTA
      WHomeWideFeature(
        icon: Assets.icons.arrowRight.path,
        title: 'home_daily_wird'.tr(),
        color: _gold,
        route: KhatmaRoutes.fullHome(),
      ),
      gap(),
      ...grid([
        WHomeFeatureCard(
          icon: Assets.icons.bookClose.path,
          title: 'home_mushaf'.tr(),
          subtitle: 'home_mushaf_hint'.tr(),
          color: _green,
          // The gate, not the index: it reopens the last page read and only
          // falls back to the index on a first visit.
          route: QuranRoutes.fullEntry(),
        ),
        WHomeFeatureCard(
          icon: Assets.icons.clock.path,
          title: 'home_adhan'.tr(),
          subtitle: 'home_adhan_hint'.tr(),
          color: _gold,
          route: RoutesNames.prayerBase,
        ),
        WHomeFeatureCard(
          icon: Assets.icons.hand.path,
          title: 'home_azkar'.tr(),
          subtitle: 'home_azkar_hint'.tr(),
          color: _green,
          route: RoutesNames.azkarBase,
        ),
        WHomeFeatureCard(
          icon: Assets.icons.location.path,
          title: 'home_mosques'.tr(),
          subtitle: 'home_mosques_hint'.tr(),
          color: _gold,
          route: MosquesRoutes.fullNearby(),
        ),
        // WHomeFeatureCard(
        //   icon: Assets.icons.bookOpen.path,
        //   title: 'home_tahfeez'.tr(),
        //   subtitle: 'home_tahfeez_hint'.tr(),
        //   color: _gold,
        //   route: RoutesNames.quranBase,
        // ),
        // WHomeFeatureCard(
        //   icon: Assets.icons.microphone.path,
        //   title: 'home_tasmee'.tr(),
        //   subtitle: 'home_tasmee_hint'.tr(),
        //   color: _green,
        //   route: QuranRoutes.fullReciterPicker(),
        // ),
      ]),
      gap(),
      WHomeWideFeature(
        icon: Assets.icons.circle.path,
        title: 'home_tasbih'.tr(),
        subtitle: 'home_tasbih_hint'.tr(),
        color: _green,
        route: RoutesNames.tasbihBase,
      ),
      gap(),
      WHomeWideFeature(
        icon: Assets.icons.compass.path,
        title: 'home_qibla'.tr(),
        subtitle: 'home_qibla_hint'.tr(),
        color: _gold,
        route: RoutesNames.qiblaBase,
      ),
      gap(),
      ...grid([
        WHomeFeatureCard(
          icon: Assets.icons.tv.path,
          title: 'home_live'.tr(),
          subtitle: 'home_live_hint'.tr(),
          color: _green,
          route: LiveRoutes.fullHome(),
        ),
        WHomeFeatureCard(
          icon: Assets.icons.signal.path,
          title: 'home_radio'.tr(),
          subtitle: 'home_radio_hint'.tr(),
          color: _gold,
          route: RadioRoutes.fullHome(),
        ),
        WHomeFeatureCard(
          icon: Assets.icons.bell.path,
          title: 'home_reminders'.tr(),
          subtitle: 'home_reminders_hint'.tr(),
          color: _green,
          route: RoutesNames.remindersBase,
        ),
        WHomeFeatureCard(
          icon: Assets.icons.microphone.path,
          title: 'home_recite'.tr(),
          subtitle: 'home_recite_hint'.tr(),
          color: _gold,
          onTap: _openRecite,
        ),
      ]),
      gap(),
      WHomeWideFeature(
        icon: Assets.icons.heart.path,
        title: 'home_salawat'.tr(),
        subtitle: 'home_salawat_hint'.tr(),
        color: _gold,
        route: TasbihRoutes.fullSalawat(),
      ),
    ];
  }
}
