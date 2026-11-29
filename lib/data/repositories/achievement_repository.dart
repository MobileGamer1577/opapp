// ═══════════════════════════════════════════════════════════════
//  achievement_repository.dart – Erfolge laden + manuell abhaken
//
//  ✅ HIER ÄNDERN: nichts Spezielles nötig, läuft automatisch
//  ❌ NICHT ÄNDERN: Provider-Name achievementsProvider
//
//  ABLAUF:
//    1. build(): holt die device_id und lädt Katalog + eigenen
//       Fortschritt in EINEM Request (GET /api/achievements).
//    2. setDone(): hakt eine Aufgabe manuell ab/zurück. Die UI
//       reagiert SOFORT (optimistisch), danach geht der Request an
//       den Worker. Schlägt er fehl, wird der alte Stand wiederher-
//       gestellt und der Fehler weitergegeben (Screen zeigt SnackBar).
//    3. refresh(): lädt neu, ohne dass die Liste kurz verschwindet
//       (Pull-to-Refresh).
//
//  WICHTIG: Manuelles Abhaken ändert nur den Status. Meldet die Mod
//  später einen anderen Stand aus /erfolge, überschreibt der die
//  manuelle Eingabe (Server-Wahrheit).
//
//  Die Liste ist nur so vollständig wie der Katalog: Aufgaben, die noch
//  keine Mod gemeldet hat, gibt es hier (noch) nicht.
//
//  VERWENDUNG:
//    final async = ref.watch(achievementsProvider);
//    await ref.read(achievementsProvider.notifier).setDone(a, true);
//
//  ÄNDERUNGEN (Erfolge-Update):
//    - NEU: Datei.
// ═══════════════════════════════════════════════════════════════

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/achievement.dart';
import '../api_service.dart';
import '../../core/api_constants.dart';
import 'device_id_repository.dart';

final achievementsProvider =
    AsyncNotifierProvider.autoDispose<AchievementsNotifier, List<Achievement>>(
  AchievementsNotifier.new,
);

class AchievementsNotifier extends AutoDisposeAsyncNotifier<List<Achievement>> {
  @override
  Future<List<Achievement>> build() async {
    final deviceId = await ref.watch(deviceIdProvider.future);
    return _fetch(deviceId);
  }

  Future<List<Achievement>> _fetch(String deviceId) async {
    final api = ApiService();
    try {
      final data = await api.get(
        ApiConstants.achievementsUrl(),
        headers: {ApiConstants.deviceIdHeader: deviceId},
      );
      return _parse(data);
    } finally {
      api.dispose();
    }
  }

  /// Liest die Antwort defensiv: direkte Liste ODER Objekt mit
  /// "achievements"-Liste; kaputte Einträge werden übersprungen.
  List<Achievement> _parse(dynamic data) {
    final raw = data is Map ? data['achievements'] : data;
    if (raw is! List) return [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(Achievement.fromJson)
        .where((a) => a.id.isNotEmpty && a.goal > 0)
        .toList();
  }

  /// Lädt neu, ohne die aktuelle Liste auszublenden (kein Ladekreis).
  Future<void> refresh() async {
    final deviceId = await ref.read(deviceIdProvider.future);
    state = await AsyncValue.guard(() => _fetch(deviceId));
  }

  /// Hakt [achievement] manuell ab ([done] = true) oder wieder ab.
  /// Wirft bei Fehlern (der alte Stand ist dann wiederhergestellt).
  Future<void> setDone(Achievement achievement, bool done) async {
    final previous = state.value;
    if (previous == null) return;

    // Sofortiges UI-Update, noch bevor der Server geantwortet hat.
    state = AsyncData([
      for (final a in previous)
        a.id == achievement.id ? a.copyWith(done: done, source: 'manual') : a,
    ]);

    final api = ApiService();
    try {
      final deviceId = await ref.read(deviceIdProvider.future);
      await api.post(
        ApiConstants.achievementsManual,
        headers: {ApiConstants.deviceIdHeader: deviceId},
        body: {'id': achievement.id, 'done': done},
      );
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    } finally {
      api.dispose();
    }
  }
}
