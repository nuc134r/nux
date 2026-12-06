import 'package:flutter_test/flutter_test.dart';
import 'package:nux/features/settings/data/settings_repository.dart';

import 'helpers.dart';

void main() {
  test('watching settings ignores saved tab sessions and repeats', () async {
    final db = memoryDb();
    addTearDown(db.close);
    final repo = SettingsRepository(db);
    final seen = <Map<String, String>>[];
    final sub = repo.watch().listen((s) => seen.add(s.values));
    addTearDown(sub.cancel);
    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));
    await settle();
    await repo.set(SettingKeys.themeMode, 'dark');
    await settle();
    await repo.set('tabs.session', '{"tabs":[]}');
    await settle();
    await repo.set('tabs.session.abc', '{"tabs":[1]}');
    await settle();
    await repo.set(SettingKeys.themeMode, 'dark');
    await settle();
    expect(seen, [{}, {SettingKeys.themeMode: 'dark'}]);
    expect((await repo.load()).values['tabs.session'], '{"tabs":[]}', reason: 'loading still has them');
  });
}
