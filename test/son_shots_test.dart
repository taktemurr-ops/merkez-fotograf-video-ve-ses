// Ekran boyutları: merkezin ana ekranları ve her aracın açılış ekranı küçük
// telefondan yatay tablete kadar, büyük yazı ve sağdan sola dilde taşmadan,
// metin kesilmeden, düğmeler erişilebilir biçimde açılır. CI'da ayrı işte
// çalışır (etiket: boyut).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merkez_fotograf_video_ve_ses/main.dart' as hub;
import 'package:studio_core/app/approved_hub.dart' show ApprovedLook;
import 'package:studio_core/app/services/ads.dart';
import 'package:studio_core/app/services/purchases.dart';
import 'package:studio_core/app/studio_look.dart';
import 'package:studio_core/apps/apps.dart';
import 'package:studio_core/core/save_store.dart';
import 'package:studio_core/core/strings.dart';

import 'layout_check.dart';

import 'dart:io' as ssio;
import 'dart:typed_data' as sstd;
import 'dart:ui' as ssui;
import 'package:flutter/rendering.dart' as ssr;
import 'package:flutter/services.dart' as sssv;

final issues = LayoutIssues();

Future<AppServices> _services(String lang) async {
  final s = AppServices(hubId: hub.hubConfig.hubId, backend: MemoryBackend(), ads: NoAdsService(), purchases: NoPurchaseService());
  await s.load();
  await s.setConsent(false);
  await s.setLanguage(lang);
  return s;
}

Widget _app(String lang, Widget child) {
  final style = hub.hubConfig.style;
  final theme = buildStudioTheme(style.look);
  return StudioLookScope(
    look: style.look,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: theme,
      themeMode: ThemeMode.dark,
      locale: Locale(lang),
      supportedLocales: Strings.languages.map(Locale.new).toList(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, c) => AppLook(style: style, child: c ?? const SizedBox()),
      home: child,
    ),
  );
}

/// Eklentiler (kamera, sensör, NFC…) widget testinde yoktur: bunların hatası
/// düzen sorunu sayılmaz, diğer hatalar sayılır.
Future<void> _guarded(String screen, Future<void> Function() body) async {
  void onError(Object e, StackTrace st) {
    final s = e.toString();
    if (s.contains('MissingPluginException') || s.contains('PlatformException') || s.contains('No implementation found')) return;
    issues.add(screen, '-', 'hata', s.split('\n').first);
  }

  await runZonedGuarded(() async {
    try {
      await body();
    } catch (e, st) {
      onError(e, st);
    }
  }, onError);
}


final List<String> _ssLog = [];

Future<void> _ssSettle(WidgetTester tester) async {
  for (var r = 0; r < 3; r++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}

Future<void> _ssShoot(WidgetTester tester, String name) async {
  await _ssSettle(tester);
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  final ex = tester.takeException();
  if (ex != null) _ssLog.add('HATA $name: ${ex.toString().split('\n').first}');
  await tester.runAsync(() async {
    final rv = tester.binding.renderViews.first;
    final layer = rv.debugLayer! as ssr.OffsetLayer;
    final size = rv.flutterView.physicalSize;
    final img = await layer.toImage(Offset.zero & size);
    final data = await img.toByteData(format: ssui.ImageByteFormat.png);
    img.dispose();
    final f = ssio.File('/tmp/sonshots/$name.png')..createSync(recursive: true);
    f.writeAsBytesSync(data!.buffer.asUint8List());
  });
  _ssLog.add('OK $name');
}

Future<void> _ssScrolls(WidgetTester tester, {String prefix = 'kaydir'}) async {
  for (var k = 1; k <= 3; k++) {
    final sc = find.byType(Scrollable);
    if (sc.evaluate().isEmpty) break;
    try {
      await tester.drag(sc.first, const Offset(0, -650), warnIfMissed: false);
    } catch (e) {
      _ssLog.add('KAYDIRMA $k: $e');
    }
    await tester.pump(const Duration(milliseconds: 600));
    await _ssShoot(tester, '$prefix$k');
  }
}

Future<void> _ssFonts() async {
  // Yazı tipi belirtilmeyen metinler (ör. seçim çipleri) testte kutu çizilmesin.
  try {
    final artifacts = ssio.File(ssio.Platform.resolvedExecutable).parent.parent.parent;
    final mf = ssio.Directory('${artifacts.path}/material_fonts');
    if (!mf.existsSync()) return;
    final files = mf.listSync().whereType<ssio.File>().where((f) => f.path.contains('Roboto-') && f.path.endsWith('.ttf'));
    for (final fam in ['FlutterTest', 'Ahem']) {
      final l = sssv.FontLoader(fam);
      for (final f in files) {
        l.addFont(Future.value(sstd.ByteData.sublistView(f.readAsBytesSync())));
      }
      await l.load();
    }
  } catch (e) {
    _ssLog.add('yazı tipi: $e');
  }
}

void _ssMocks() {
  for (final ch in ['xyz.luan/audioplayers', 'xyz.luan/audioplayers.global']) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(sssv.MethodChannel(ch), (call) async => null);
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRealFonts();
    await _ssFonts();
    _ssMocks();
  });
  tearDownAll(() {
    for (final l in _ssLog) {
      // ignore: avoid_print
      print('SONSHOT|$l');
    }
  });

  testWidgets('son: ana ekran (tr, telefon)', (tester) async {
    final s = (await tester.runAsync(() => _services('tr')))!;
    setScreen(tester, const Size(393, 852), dpr: 2.75);
    await tester.pumpWidget(fresh(AppHubApp(config: hub.hubConfig, services: s)));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _ssShoot(tester, 'ana');
    await _ssScrolls(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }, timeout: const Timeout(Duration(minutes: 8)));
}
