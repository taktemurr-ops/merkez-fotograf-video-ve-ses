// Yeni tasarım: merkezin 10 ekranının görüntüsü (Giriş, Ana Sayfa, Keşfet,
// Detay, Seçim, Araç, Sonuç, merkeze özel ekran, Koleksiyon, Profil)
// shots/redesign/ altına yazılır; tasarım PNG'leriyle yan yana karşılaştırılır.
// CI'da ayrı işte çalışır (redesign-shots.yml; etiket: boyut).
@Tags(['boyut'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merkez_fotograf_video_ve_ses/main.dart' as hub;
import 'package:studio_core/app/services/ads.dart';
import 'package:studio_core/app/services/purchases.dart';
import 'package:studio_core/app/studio_look.dart';
import 'package:studio_core/app/approved_hub.dart' show ApprovedLook, rdLookStyle, RdSplashPage;
import 'package:studio_core/apps/apps.dart';
import 'package:studio_core/core/save_store.dart';
import 'package:studio_core/redesign/rd_design.dart';
import 'package:studio_core/redesign/rd_ui.dart';

import 'layout_check.dart';

final _key = GlobalKey();

Future<void> _shot(WidgetTester tester, String name) async {
  // Varlık çizimleri (assets/rd) gerçek zamanda çözülsün.
  for (var k = 0; k < 3; k++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
    await tester.pump();
  }
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
  await tester.runAsync(() async {
    final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('shots/redesign/$name.png');
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRealFonts();
    final fira = FontLoader('RdFira');
    for (final f in Directory('assets/fonts').listSync().whereType<File>().where((f) => f.path.contains('FiraSans-') && f.path.endsWith('.ttf'))) {
      fira.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await fira.load();
    for (final ch in ['xyz.luan/audioplayers', 'xyz.luan/audioplayers.global']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(ch), (call) async => null);
    }
  });

  testWidgets('tasarım ekranları', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final cfg = hub.hubConfig;
    final s = AppServices(hubId: cfg.hubId, backend: MemoryBackend(), ads: NoAdsService(), purchases: NoPurchaseService());
    await s.load();
    await s.setConsent(false);
    await s.setLanguage('tr');
    // Örnek kullanım (tasarımdaki gibi kayıtlı araçlar, son açılanlar, bu haftaki kullanım).
    final seed = [...?rdDesignFor(hub.hubConfig.hubId)?.appArt?.home, ...hub.hubConfig.featured]
        .where((id) => hub.hubConfig.tool(id) != null)
        .toSet()
        .take(5)
        .toList();
    for (final id in seed.take(4)) {
      await s.toggleFavorite(id);
    }
    for (final id in seed.reversed) {
      await s.touchRecent(id);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await s.backend.write('${hub.hubConfig.hubId}.rd.log', jsonEncode([
      for (var i = 0; i < 9; i++) {'id': seed[i % seed.length], 't': now - i * 9 * 3600 * 1000, 'sec': 120 + 40 * i},
    ]));
    final design = rdDesignFor(cfg.hubId)!;
    final style = rdLookStyle(design, cfg.style);
    // Test ortamında tema yazıları da gerçek yazı tipiyle çizilsin.
    final base = buildStudioTheme(style.look);
    final theme = base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: design.appArt?.font ?? 'Roboto'),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: design.appArt?.font ?? 'Roboto'),
    );
    final tools = <AppTool>[
      for (final id in cfg.featured)
        if (cfg.tool(id) != null) cfg.tool(id)!,
    ];
    Widget app(Widget home) => RepaintBoundary(
          key: _key,
          child: StudioLookScope(
            look: style.look,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              darkTheme: theme,
              themeMode: ThemeMode.dark,
              locale: const Locale('tr'),
              builder: (c, child) => AppLook(style: style, child: child ?? const SizedBox()),
              home: home,
            ),
          ),
        );
    await tester.pumpWidget(app(RdScope(
      design: design,
      lang: 'tr',
      child: RdSplashPage(
        title: cfg.localized(cfg.title, 'tr'),
        arts: [for (final t in tools.take(3)) (double sz) => RdArt(color: t.color, icon: t.icon, size: sz, radius: sz * 0.22)],
        onStart: () {},
      ),
    )));
    await _shot(tester, '01_Giris');
    await tester.pumpWidget(app(AppHubShell(config: cfg, services: s, lang: 'tr')));
    await _shot(tester, '02_Ana_Sayfa');
    final ctx = tester.element(find.byKey(const ValueKey('rd-shell')));
    const screens = [
      ('explore', '03_Kesfet'),
      ('detail', '04_Icerik_Detayi'),
      ('select', '05_Secim'),
      ('tool', '06_Oyun_veya_Arac'),
      ('result', '07_Sonuc'),
      ('special', '08_Merkeze_Ozel_Ekran'),
      ('collection', '09_Koleksiyon'),
      ('profile', '10_Profil'),
    ];
    for (final sc in screens) {
      await rdAppDebugOpen(ctx, 'home');
      await tester.pump();
      await rdAppDebugOpen(ctx, sc.$1);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await _shot(tester, sc.$2);
      tester.takeException();
    }
    // Tasarım PDF'inde karşılığı olmayan ekranlar (aynı tasarım diliyle).
    for (final x in const ['terms','termstext','kvkk','legalinfo','moreapps','settings','history','language','delete','feedback','consent']) {
      await rdAppDebugOpen(ctx, 'home');
      await tester.pump();
      try {
        await tester.runAsync(() => rdAppDebugOpen(ctx, x));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
        await _shot(tester, 'x_$x');
      } catch (e) {
        // ignore: avoid_print
        print('ek ekran $x: $e');
      }
      tester.takeException();
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
}
