import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merkez_fotograf_video_ve_ses/main.dart';
import 'package:studio_core/app/services/ads.dart';
import 'package:studio_core/app/services/purchases.dart';
import 'package:studio_core/apps/apps.dart';
import 'package:studio_core/core/save_store.dart';

void main() {
  test('merkezde 48 araç benzersiz kimlikle, 33 dilde', () {
    expect(hubConfig.tools.length, 48);
    expect(hubConfig.tools.map((t) => t.id).toSet().length, 48);
    for (final t in hubConfig.tools) {
      expect(t.title.length, 33, reason: t.id);
      expect(hubConfig.categories.any((c) => c.id == t.category), isTrue, reason: t.id);
    }
    for (final id in hubConfig.featured) {
      expect(hubConfig.tool(id), isNotNull, reason: id);
    }
  });

  testWidgets('merkez (koşullar ve giriş sonrası) açılır (48 uygulama)', (tester) async {
    final s = AppServices(hubId: hubConfig.hubId, backend: MemoryBackend(), ads: NoAdsService(), purchases: NoPurchaseService());
    await s.load();
    await s.setConsent(false);
    await s.setLanguage('tr');
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AppHubApp(config: hubConfig, services: s));
    await tester.pumpAndSettle();
    // Yeni tasarım: önce Kullanım ve Gizlilik Koşulları, sonra Giriş ekranı, sonra merkez.
    expect(find.byKey(const ValueKey('rd-terms-accept')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rd-terms-accept')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rd-splash')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rd-start')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rd-shell')), findsOneWidget);
    expect(hubConfig.tools.length, 48);
    expect(tester.takeException(), isNull);
  });
}
