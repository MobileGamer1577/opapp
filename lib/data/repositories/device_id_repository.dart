// ═══════════════════════════════════════════════════════════════
//  device_id_repository.dart – anonyme Geräte-ID für das Erfolge-
//  Tracking (kein Login nötig)
//
//  ✅ HIER ÄNDERN: Persistenz-Key (nur mit Migration – sonst "verliert"
//                  das Gerät seinen Erfolge-Fortschritt!)
//  ❌ NICHT ÄNDERN: Provider-Name deviceIdProvider, UUID-Format
//                   (kleingeschrieben, mit Bindestrichen – genau das
//                   erwartet der Worker, siehe UUID_RE in
//                   src/achievements.js)
//
//  ABLAUF:
//    1. Beim ersten Aufruf wird eine zufällige UUID v4 erzeugt
//       (Random.secure) und in SharedPreferences gespeichert.
//    2. Danach liefert der Provider immer dieselbe ID.
//
//  Die ID ist das "Geheimnis" des Geräts: Wer sie kennt, kann den
//  Erfolge-Fortschritt lesen/ändern. Sie verlässt das Gerät nur als
//  Header X-Device-Id Richtung eigenem Backend. Wird die App-Daten
//  gelöscht oder neu installiert, entsteht eine neue ID (und damit
//  ein leerer Fortschritt + neue Mod-Verknüpfung).
//
//  VERWENDUNG:
//    final deviceId = await ref.watch(deviceIdProvider.future);
//
//  SETUP:
//    flutter pub add shared_preferences   (bereits vorhanden)
//
//  ÄNDERUNGEN (Erfolge-Update):
//    - NEU: Datei.
// ═══════════════════════════════════════════════════════════════

import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Interner Persistenz-Key in SharedPreferences ──────────────
const _prefsKey = 'device_id_v1';

final _uuidRegex = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);

/// Bewusst NICHT autoDispose: Die ID ändert sich nie und wird überall
/// gebraucht – einmal laden reicht.
final deviceIdProvider = FutureProvider<String>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getString(_prefsKey);
  if (saved != null && _uuidRegex.hasMatch(saved)) return saved;

  final fresh = generateUuidV4();
  await prefs.setString(_prefsKey, fresh);
  return fresh;
});

/// Zufällige UUID v4, z.B. "3f2b8c1e-5a4d-4c7e-9b2a-1d6e8f0a7c33".
String generateUuidV4() {
  final rnd = Random.secure();
  final b = List<int>.generate(16, (_) => rnd.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40; // Version 4
  b[8] = (b[8] & 0x3f) | 0x80; // Variante 10xx

  String hex(int i) => b[i].toRadixString(16).padLeft(2, '0');
  final h = List<String>.generate(16, hex);
  return '${h[0]}${h[1]}${h[2]}${h[3]}-'
      '${h[4]}${h[5]}-'
      '${h[6]}${h[7]}-'
      '${h[8]}${h[9]}-'
      '${h[10]}${h[11]}${h[12]}${h[13]}${h[14]}${h[15]}';
}
