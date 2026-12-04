import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/secure/secret_store.dart';

/// The in-app browser's bookmarks.
class WebBookmarkRepository {
  WebBookmarkRepository(this._db);

  final AppDatabase _db;

  Stream<List<WebBookmark>> watchAll() =>
      (_db.select(_db.webBookmarks)..orderBy([(b) => OrderingTerm(expression: b.name.lower())])).watch();

  Future<List<WebBookmark>> all() =>
      (_db.select(_db.webBookmarks)..orderBy([(b) => OrderingTerm(expression: b.name.lower())])).get();

  Future<WebBookmark?> byUrl(String url) =>
      (_db.select(_db.webBookmarks)
            ..where((b) => b.url.equals(url))
            ..limit(1))
          .getSingleOrNull();

  Future<void> add(String name, String url) {
    final now = clock.now();
    return _db
        .into(_db.webBookmarks)
        .insert(WebBookmarksCompanion.insert(name: name, url: url, createdAt: now, updatedAt: now));
  }

  Future<void> update(String id, {required String name, required String url}) =>
      (_db.update(_db.webBookmarks)..where((b) => b.id.equals(id))).write(
        WebBookmarksCompanion(name: Value(name), url: Value(url), updatedAt: Value(clock.now())),
      );

  Future<void> delete(String id) => (_db.delete(_db.webBookmarks)..where((b) => b.id.equals(id))).go();
}

/// A saved login with its password.
typedef WebCredential = ({String username, String password});

/// Logins the in-app browser saved; passwords in [SecretStore] as `web:<id>`.
class WebLoginRepository {
  WebLoginRepository(this._db, this._secrets);

  final AppDatabase _db;
  final SecretStore _secrets;

  static String passwordSecretId(String id) => 'web:$id';

  Stream<List<WebLogin>> watchAll() => (_db.select(
    _db.webLogins,
  )..orderBy([(l) => OrderingTerm(expression: l.origin), (l) => OrderingTerm(expression: l.username)])).watch();

  /// Logins for [origin], the most recently used first. Form logins, or HTTP authentication's for [realm].
  Future<List<WebLogin>> find(String origin, {bool httpAuth = false, String realm = ''}) {
    final q = _db.select(_db.webLogins)
      ..where((l) => l.origin.equals(origin) & l.httpAuth.equals(httpAuth))
      ..orderBy([(l) => OrderingTerm.desc(l.updatedAt)]);
    if (httpAuth) q.where((l) => l.realm.equals(realm));
    return q.get();
  }

  Future<String?> password(String id) => _secrets.read(passwordSecretId(id));

  /// [login] with its password; null when the password is gone.
  Future<WebCredential?> credential(WebLogin login) async {
    final p = await password(login.id);
    return p == null ? null : (username: login.username, password: p);
  }

  /// Saves (or updates) the login for [username]; it becomes the most recently used one.
  Future<void> save(String origin, String username, String password, {bool httpAuth = false, String realm = ''}) async {
    final now = clock.now();
    final existing =
        await (_db.select(_db.webLogins)
              ..where(
                (l) =>
                    l.origin.equals(origin) &
                    l.httpAuth.equals(httpAuth) &
                    l.realm.equals(realm) &
                    l.username.equals(username),
              )
              ..limit(1))
            .getSingleOrNull();
    final String id;
    if (existing != null) {
      id = existing.id;
      await (_db.update(_db.webLogins)..where((l) => l.id.equals(id))).write(WebLoginsCompanion(updatedAt: Value(now)));
    } else {
      id = newId();
      await _db
          .into(_db.webLogins)
          .insert(
            WebLoginsCompanion.insert(
              id: Value(id),
              origin: origin,
              httpAuth: Value(httpAuth),
              realm: Value(realm),
              username: username,
              createdAt: now,
              updatedAt: now,
            ),
          );
    }
    await _secrets.write(passwordSecretId(id), password);
  }

  /// Marks [login] as just used (it is offered first next time).
  Future<void> touch(String id) => (_db.update(
    _db.webLogins,
  )..where((l) => l.id.equals(id))).write(WebLoginsCompanion(updatedAt: Value(clock.now())));

  Future<void> delete(String id) async {
    await (_db.delete(_db.webLogins)..where((l) => l.id.equals(id))).go();
    await _secrets.delete(passwordSecretId(id));
  }
}

final webBookmarkRepositoryProvider = Provider((ref) => WebBookmarkRepository(ref.watch(appDatabaseProvider)));

final webBookmarksProvider = StreamProvider<List<WebBookmark>>(
  (ref) => ref.watch(webBookmarkRepositoryProvider).watchAll(),
);

final webLoginRepositoryProvider = Provider(
  (ref) => WebLoginRepository(ref.watch(appDatabaseProvider), ref.watch(secretStoreProvider)),
);

final webLoginsProvider = StreamProvider<List<WebLogin>>((ref) => ref.watch(webLoginRepositoryProvider).watchAll());
