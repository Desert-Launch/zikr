import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:quran/core/data/models/m_app_settings.dart';
import 'package:quran/core/data/sources/local/box_app_settings.dart';
import 'package:quran/modules/tasbih/data/datasources/local/ds_hourly_tasbih.dart';
import 'package:quran/modules/tasbih/data/models/m_tasbih_counter.dart';
import 'package:quran/modules/tasbih/data/models/m_tasbih_history.dart';
import 'package:quran/modules/tasbih/data/sources/local/box_tasbih_counter.dart';
import 'package:quran/modules/tasbih/data/sources/local/box_tasbih_history.dart';
import 'package:quran/modules/tasbih/presentation/cubits/cb_tasbih.dart';

/// The cubit only asks the hourly feed how many azkar it rotates through.
class _FakeHourly extends Fake implements DSHourlyTasbih {
  @override
  Future<int> zikrCount() async => 0;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  final counterBox = BoxTasbihCounter();
  final historyBox = BoxTasbihHistory();
  final settingsBox = BoxAppSettings();
  const subhan = 'سُبْحَانَ اللَّهِ';
  const hamd = 'الْحَمْدُ لِلَّهِ';

  setUpAll(() async {
    tempDir = Directory.systemTemp.createTempSync('cb_tasbih_test');
    Hive.init(tempDir.path);
    Hive
      ..registerAdapter(MTasbihCounterAdapter())
      ..registerAdapter(MTasbihHistoryAdapter())
      ..registerAdapter(MAppSettingsAdapter());
    await Hive.openBox<MTasbihCounter>(counterBox.boxName);
    await Hive.openBox<MTasbihHistory>(historyBox.boxName);
    await Hive.openBox<MAppSettings>(settingsBox.boxName);
  });

  tearDownAll(() async {
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  late CBTasbih cubit;

  /// A cubit over today's record, with [seed] applied to it first. Haptics
  /// stay off: they'd only reach for a platform channel.
  CBTasbih build([void Function(MTasbihCounter c)? seed]) {
    final c = counterBox.today()
      ..zekrAr = subhan
      ..vibrate = false;
    seed?.call(c);
    return cubit = CBTasbih(
      counterBox: counterBox,
      historyBox: historyBox,
      hourly: _FakeHourly(),
      appSettings: settingsBox,
    );
  }

  setUp(() async {
    await counterBox.box.clear();
    await historyBox.box.clear();
    await settingsBox.box.clear();
  });

  tearDown(() => cubit.close());

  test('a tap counts on both the ring and the day total', () async {
    build();
    await cubit.tap();
    await cubit.tap();

    expect(cubit.state.count, 2);
    expect(cubit.state.totalToday, 2);
  });

  test('reset zeroes the ring and keeps the day total counting', () async {
    build();
    for (var i = 0; i < 5; i++) {
      await cubit.tap();
    }

    await cubit.reset();
    expect(cubit.state.count, 0);
    expect(cubit.state.totalToday, 5);

    await cubit.tap();
    expect(cubit.state.count, 1);
    expect(cubit.state.totalToday, 6);
  });

  test('each phrase keeps its own ring and day total', () async {
    build();
    for (var i = 0; i < 3; i++) {
      await cubit.tap();
    }
    await cubit.reset();

    await cubit.setZekr(hamd);
    expect(cubit.state.count, 0);
    expect(cubit.state.totalToday, 0);
    await cubit.tap();
    await cubit.tap();

    await cubit.setZekr(subhan);
    expect(cubit.state.count, 0);
    expect(cubit.state.totalToday, 3);

    await cubit.setZekr(hamd);
    expect(cubit.state.count, 2);
    expect(cubit.state.totalToday, 2);
  });

  test('a completed round stops the ring, and reset starts the next', () async {
    build((c) => c.target = 3);
    for (var i = 0; i < 4; i++) {
      await cubit.tap();
    }
    // The fourth tap lands on a complete ring and is ignored by both.
    expect(cubit.state.count, 3);
    expect(cubit.state.totalToday, 3);

    await cubit.reset();
    await cubit.tap();
    expect(cubit.state.count, 1);
    expect(cubit.state.totalToday, 4);
  });

  test('the day totals survive a restart', () async {
    build();
    await cubit.tap();
    await cubit.reset();
    await cubit.tap();
    await cubit.close();

    build();
    expect(cubit.state.count, 1);
    expect(cubit.state.totalToday, 2);
  });

  test('a phrase counted before the split takes its ring count as total',
      () async {
    build((c) => c.phraseCounts = {subhan: 7, hamd: 4});
    expect(cubit.state.totalToday, 7);

    await cubit.reset();
    expect(cubit.state.count, 0);
    expect(cubit.state.totalToday, 7);
    // Reset wrote the derived total down, so it outlives the ring count.
    expect(counterBox.today().phraseTotals[subhan], 7);

    await cubit.setZekr(hamd);
    expect(cubit.state.count, 4);
    expect(cubit.state.totalToday, 4);
  });
}
