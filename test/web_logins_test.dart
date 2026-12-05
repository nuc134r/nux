import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nux/app/app.dart';
import 'package:nux/app/router.dart';
import 'package:nux/core/secure/secret_store.dart';
import 'package:nux/features/browser/data/browser_repository.dart';
import 'package:nux/features/browser/data/trusted_certificates.dart';
import 'package:nux/features/settings/data/settings_repository.dart';
import 'package:nux/features/browser/domain/address.dart';
import 'package:nux/features/browser/domain/login_script.dart';
import 'package:nux/features/browser/presentation/browser_dialogs.dart';
import 'package:nux/features/browser/presentation/browser_tab.dart';
import 'package:nux/features/workspace/data/tab_factory.dart';
import 'package:nux/features/workspace/data/workspace.dart';

import 'helpers.dart';

void main() {
  certificateTests();

  test('origins keep the port; labels drop default ones', () {
    expect(webOrigin('http://localhost:8080/admin?x=1'), 'http://localhost:8080');
    expect(webOrigin('https://example.com/a'), 'https://example.com:443');
    expect(webOrigin('about:blank'), isNull);
    expect(originLabel('https://example.com:443'), 'example.com');
    expect(originLabel('http://localhost:8080'), 'localhost:8080');
    expect(isForwardedPortUrl('http://localhost:8080/admin/', 8080), isTrue);
    expect(isForwardedPortUrl('http://127.0.0.1:8080/', 8080), isTrue);
    expect(isForwardedPortUrl('http://localhost:8081/', 8080), isFalse);
    expect(isForwardedPortUrl('http://example.com:8080/', 8080), isFalse);
  });

  test('login messages and the script', () {
    expect(parseLoginMessage('{"url":"http://localhost:1/","username":"u","password":"p"}'),
        (url: 'http://localhost:1/', username: 'u', password: 'p'));
    expect(parseLoginMessage('{"url":"http://localhost:1/","username":"u","password":""}'), isNull);
    expect(parseLoginMessage('nonsense'), isNull);
    expect(loginScript(), contains('})(null);'));
    final s = loginScript(origin: 'http://localhost:8080', username: 'u', password: "p'\"</script>");
    expect(s, contains(r'"password":"p'), reason: 'the login is passed as JSON');
    expect(s, contains('"force":false'));
  });

  test('logins: passwords in the secret store, one per user, most recent first', () async {
    final db = memoryDb();
    addTearDown(db.close);
    final secrets = MemorySecretStore();
    final repo = WebLoginRepository(db, secrets);
    const site = 'http://localhost:8080';
    await repo.save(site, 'alice', 'one');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await repo.save(site, 'bob', 'two');
    await repo.save(site, 'realm-user', 'three', httpAuth: true, realm: 'Admin');
    var found = await repo.find(site);
    expect(found.map((l) => l.username), ['bob', 'alice']);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await repo.save(site, 'alice', 'changed');
    found = await repo.find(site);
    expect(found.map((l) => l.username), ['alice', 'bob']);
    expect(await repo.credential(found.first), (username: 'alice', password: 'changed'));
    expect((await repo.find(site, httpAuth: true, realm: 'Admin')).single.username, 'realm-user');
    expect(await repo.find(site, httpAuth: true, realm: 'Other'), isEmpty);
    expect(await repo.find('http://localhost:8081'), isEmpty, reason: 'each port is its own site');
    expect(secrets.values.values, isNot(contains('one')));
    expect(secrets.values.values, containsAll(['changed', 'two', 'three']));

    await repo.delete(found.first.id);
    expect(secrets.values, hasLength(2));
  });

  testWidgets('the address dialog is wide and offers bookmarks; the tab bookmarks its page', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = memoryDb();
    final secrets = MemorySecretStore();
    await tester.runAsync(() => insertSamples(db, secrets));
    final c = ProviderContainer(overrides: testOverrides(db: db, secrets: secrets));
    addTearDown(c.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const NuxApp()));
    await settle(tester);

    final tab = c.read(tabFactoryProvider).browser('http://localhost:8080/');
    c.read(workspaceProvider).open(tab);
    await settle(tester);
    await tester.tap(find.text('localhost').first);
    await settle(tester);
    final dialog = tester.getSize(find.byType(AlertDialog));
    expect(dialog.width, greaterThan(360 - 2 * 12 - 1), reason: 'as wide as the screen allows');
    expect(find.text('Grafana'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'graf');
    await settle(tester);
    expect(find.text('Grafana'), findsOneWidget, reason: 'typing narrows the bookmarks down');
    await tester.enterText(find.byType(TextField), 'nothing like it');
    await settle(tester);
    expect(find.text('Grafana'), findsNothing);
    await tester.enterText(find.byType(TextField), '');
    await settle(tester);
    await tester.tap(find.text('Grafana'));
    await settle(tester);
    expect(tab.url, 'http://localhost:3000/d/home');

    // ⋮ → Bookmark this page (the dialog asks for the name).
    await tester.tap(find.byTooltip('More').first);
    await settle(tester);
    expect(find.text('Edit bookmark'), findsOneWidget, reason: 'the page is bookmarked already');
    await tester.tapAt(const Offset(5, 5));
    await settle(tester);
    tab.go('localhost:8080/admin');
    await settle(tester);
    await tester.tap(find.byTooltip('More').first);
    await settle(tester);
    await tester.tap(find.text('Bookmark this page'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Admin');
    await tester.tap(find.text('Save'));
    await settle(tester);
    final all = await tester.runAsync(() => c.read(webBookmarkRepositoryProvider).all());
    expect(all!.map((b) => (b.name, b.url)), [('Admin', 'http://localhost:8080/admin'), ('Grafana', 'http://localhost:3000/d/home'), ('Router admin', 'http://localhost:8080/admin/')]);
  });

  testWidgets('bookmarks and saved logins can be managed', (tester) async {
    final db = memoryDb();
    final secrets = MemorySecretStore();
    await tester.runAsync(() => insertSamples(db, secrets));
    final c = ProviderContainer(overrides: testOverrides(db: db, secrets: secrets));
    addTearDown(c.dispose);
    await tester.runAsync(() async {
      await c.read(webLoginRepositoryProvider).save('http://localhost:8080', 'alice', 'secret');
      await c.read(webLoginRepositoryProvider).save('https://example.com:443', 'bob', 'x', httpAuth: true, realm: 'Admin');
    });
    await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const NuxApp()));
    await settle(tester);
    GoRouter.of(tester.element(find.byType(Navigator).first)).push(Routes.browserData);
    await settle(tester);
    expect(find.text('alice'), findsOneWidget);
    expect(find.text('localhost:8080'), findsNWidgets(2), reason: 'alice and the sample login');
    expect(find.text('example.com · HTTP authentication: Admin'), findsOneWidget);
    await tester.tap(find.text('alice'));
    await settle(tester);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    expect(find.text('Delete the login of alice for localhost:8080?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settle(tester);
    expect(find.text('alice'), findsNothing);
    expect(secrets.values.containsValue('secret'), isFalse);
  });

  testWidgets('HTTP authentication asks for a username and password', (tester) async {
    final c = ProviderContainer(overrides: testOverrides());
    addTearDown(c.dispose);
    HttpLoginAnswer? answer;
    await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const NuxApp()));
    await settle(tester);
    final context = tester.element(find.byType(Navigator).first);
    showDialog<HttpLoginAnswer>(
      context: context,
      builder: (_) => const HttpLoginDialog(site: 'localhost:9090', realm: 'Prometheus', username: 'admin', wrong: true),
    ).then((a) => answer = a);
    await settle(tester);
    expect(find.text('Sign in to localhost:9090'), findsOneWidget);
    expect(find.text('Wrong username or password'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'pw');
    await tester.tap(find.text('Sign in'));
    await settle(tester);
    expect(answer, (username: 'admin', password: 'pw', remember: true));
  });

  test('restored browser tabs keep their page', () {
    final c = ProviderContainer(overrides: testOverrides());
    addTearDown(c.dispose);
    final tab = c.read(tabFactoryProvider).browser('http://localhost:8080/x');
    final restored = c.read(tabFactoryProvider).restore(tab.toJson());
    expect((restored! as BrowserTab).url, 'http://localhost:8080/x');
  });
}

void certificateTests() {
  test('trusted certificates: per site and fingerprint', () async {
    final db = memoryDb();
    addTearDown(db.close);
    final trusted = TrustedCertificates(SettingsRepository(db));
    final fp = certificateFingerprint(Uint8List.fromList([1, 2, 3]));
    expect(fp, matches(RegExp(r'^([0-9A-F]{2}:){31}[0-9A-F]{2}$')));
    expect(await trusted.isTrusted('https://localhost:8443', fp), isFalse);
    await trusted.trust('https://localhost:8443', fp);
    expect(await trusted.isTrusted('https://localhost:8443', fp), isTrue);
    expect(await trusted.isTrusted('https://localhost:9443', fp), isFalse, reason: 'another site');
    expect(await trusted.isTrusted('https://localhost:8443', 'AA'), isFalse, reason: 'a new certificate is asked about');
    await trusted.forget('https://localhost:8443');
    expect(await trusted.all(), isEmpty);
  });

  testWidgets('an untrusted certificate is asked about, with its fingerprint', (tester) async {
    final c = ProviderContainer(overrides: testOverrides());
    addTearDown(c.dispose);
    await tester.runAsync(() => c.read(trustedCertificatesProvider).trust('https://localhost:8443', 'AB:CD'));
    await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const NuxApp()));
    await settle(tester);
    bool? answer;
    showDialog<bool>(
      context: tester.element(find.byType(Navigator).first),
      builder: (_) => const CertificateDialog(site: 'localhost:8443', problem: 'The certificate is not trusted.', fingerprint: 'AB:CD'),
    ).then((a) => answer = a);
    await settle(tester);
    expect(find.text('Untrusted certificate: localhost:8443'), findsOneWidget);
    expect(find.text('AB:CD'), findsOneWidget);
    await tester.tap(find.text('Trust'));
    await settle(tester);
    expect(answer, isTrue);

    GoRouter.of(tester.element(find.byType(Navigator).first)).push(Routes.browserData);
    await settle(tester);
    await tester.scrollUntilVisible(find.text('localhost:8443'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('localhost:8443'));
    await settle(tester);
    await tester.tap(find.text('Forget'));
    await settle(tester);
    expect(find.text('localhost:8443'), findsNothing);
  });
}
