// ═══════════════════════════════════════════════════════════════
//  link_repository.dart – Verknüpfung dieses Geräts mit der Mod
//
//  ✅ HIER ÄNDERN: nichts Spezielles nötig, läuft automatisch
//  ❌ NICHT ÄNDERN: Provider-Namen linkStatusProvider /
//                   linkRepositoryProvider
//
//  FUNKTIONEN (alle gegen das eigene opapp-api Backend):
//    - linkStatusProvider   GET  /api/link/status
//    - createCode()         POST /api/link/create  → 6-stelliger Code
//    - unlink()             POST /api/link/unlink  → Token ungültig,
//                           Fortschritt bleibt erhalten
//
//  Das Gerät wird über die device_id (Header X-Device-Id bzw. Body)
//  erkannt – siehe device_id_repository.dart.
//
//  ÄNDERUNGEN (Erfolge-Update):
//    - NEU: Datei.
// ═══════════════════════════════════════════════════════════════

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/link_status.dart';
import '../api_service.dart';
import '../../core/api_constants.dart';
import 'device_id_repository.dart';

final linkRepositoryProvider = Provider<LinkRepository>((ref) {
  return LinkRepository();
});

/// Aktueller Verbindungsstatus. autoDispose → wird beim Öffnen des
/// Screens frisch geladen; mit ref.invalidate() lässt er sich gezielt
/// neu abfragen (z.B. alle paar Sekunden, solange ein Code angezeigt wird).
final linkStatusProvider = FutureProvider.autoDispose<LinkStatus>((ref) async {
  final deviceId = await ref.watch(deviceIdProvider.future);
  return ref.watch(linkRepositoryProvider).fetchStatus(deviceId);
});

class LinkRepository {
  Map<String, String> _headers(String deviceId) =>
      {ApiConstants.deviceIdHeader: deviceId};

  Future<LinkStatus> fetchStatus(String deviceId) async {
    final api = ApiService();
    try {
      final data = await api.get(
        ApiConstants.linkStatus,
        headers: _headers(deviceId),
      );
      return LinkStatus.fromJson(data);
    } finally {
      api.dispose();
    }
  }

  /// Erzeugt einen neuen Code. Ältere, noch offene Codes dieses Geräts
  /// werden vom Backend dabei ungültig.
  Future<LinkCode> createCode(String deviceId) async {
    final api = ApiService();
    try {
      final data = await api.post(
        ApiConstants.linkCreate,
        body: {'device_id': deviceId},
      );
      final code = LinkCode.fromJson(data);
      if (code == null) throw const ParseException();
      return code;
    } finally {
      api.dispose();
    }
  }

  /// Trennt die Mod-Verbindung. Der Mod-Token wird sofort ungültig, der
  /// bisherige Fortschritt bleibt in der App erhalten.
  Future<void> unlink(String deviceId) async {
    final api = ApiService();
    try {
      await api.post(ApiConstants.linkUnlink, headers: _headers(deviceId));
    } finally {
      api.dispose();
    }
  }
}
