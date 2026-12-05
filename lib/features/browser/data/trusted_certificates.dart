import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pointycastle/digests/sha256.dart';

import '../../settings/data/settings_repository.dart';

/// The SHA-256 fingerprint of a DER certificate, as `AB:CD:…`.
String certificateFingerprint(Uint8List der) =>
    SHA256Digest().process(der).map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(':');

/// Certificates the browser was told to trust although nothing vouches for them (self-signed ones, on
/// your own servers): fingerprints per site (`scheme://host:port`), kept in the settings. A site's
/// new certificate is asked about again.
class TrustedCertificates {
  TrustedCertificates(this._settings);

  final SettingsRepository _settings;

  static const settingKey = 'browser.trustedCertificates';

  Future<Map<String, List<String>>> all() async {
    final raw = (await _settings.load()).values[settingKey];
    if (raw == null) return {};
    try {
      return {
        for (final MapEntry(:key, :value) in (jsonDecode(raw) as Map<String, dynamic>).entries)
          key: [for (final f in value as List) f as String],
      };
    } catch (_) {
      return {};
    }
  }

  Future<bool> isTrusted(String origin, String fingerprint) async =>
      (await all())[origin]?.contains(fingerprint) ?? false;

  Future<void> trust(String origin, String fingerprint) async {
    final all = await this.all();
    final list = all.putIfAbsent(origin, () => []);
    if (!list.contains(fingerprint)) list.add(fingerprint);
    await _settings.set(settingKey, jsonEncode(all));
  }

  /// Forgets [origin]'s certificates.
  Future<void> forget(String origin) async {
    final all = await this.all()
      ..remove(origin);
    await _settings.set(settingKey, all.isEmpty ? null : jsonEncode(all));
  }
}

final trustedCertificatesProvider = Provider((ref) => TrustedCertificates(ref.watch(settingsRepositoryProvider)));

/// Sites with trusted certificates (follows the settings).
final trustedSitesProvider = Provider<List<String>>((ref) {
  final raw = ref.watch(appSettingsProvider).value?.values[TrustedCertificates.settingKey];
  if (raw == null) return const [];
  try {
    return (jsonDecode(raw) as Map<String, dynamic>).keys.toList()..sort();
  } catch (_) {
    return const [];
  }
});
