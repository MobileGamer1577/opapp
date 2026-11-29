// ═══════════════════════════════════════════════════════════════
//  link_status.dart – Datenmodelle für die Verknüpfung mit der Mod
//
//  ✅ HIER ÄNDERN: Felder ergänzen, falls das Backend erweitert wird
//  ❌ NICHT ÄNDERN: Klassenstruktur
//
//  API-FORMAT:
//    GET  /api/link/status  → { "linked": true, "mc_name": "Spieler",
//                               "linked_at": 1783900800000,
//                               "last_sync_at": 1783900900000 }
//    POST /api/link/create  → { "code": "123456",
//                               "expires_at": 1783901400000 }
//    Zeitstempel sind Unix-Millisekunden. Nicht verbunden:
//    { "linked": false, "mc_name": null, … }
//
//  ÄNDERUNGEN (Erfolge-Update):
//    - NEU: Datei.
// ═══════════════════════════════════════════════════════════════

/// Gültigkeit eines Verknüpfungscodes laut Worker (CODE_TTL_MS).
const Duration kLinkCodeTtl = Duration(minutes: 10);

/// Verbindungsstatus zwischen diesem Gerät und der Minecraft-Mod.
class LinkStatus {
  final bool linked;
  final String? mcName;
  final DateTime? linkedAt;
  final DateTime? lastSyncAt;

  const LinkStatus({
    required this.linked,
    this.mcName,
    this.linkedAt,
    this.lastSyncAt,
  });

  const LinkStatus.unlinked()
      : linked = false,
        mcName = null,
        linkedAt = null,
        lastSyncAt = null;

  factory LinkStatus.fromJson(dynamic json) {
    if (json is! Map) return const LinkStatus.unlinked();
    return LinkStatus(
      linked: json['linked'] == true,
      mcName: _nonEmpty(json['mc_name']?.toString()),
      linkedAt: _fromMs(json['linked_at']),
      lastSyncAt: _fromMs(json['last_sync_at']),
    );
  }

  static String? _nonEmpty(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  static DateTime? _fromMs(dynamic v) =>
      v is num ? DateTime.fromMillisecondsSinceEpoch(v.toInt()) : null;
}

/// Ein frisch erzeugter 6-stelliger Verknüpfungscode.
class LinkCode {
  final String code;
  final DateTime expiresAt;

  const LinkCode({required this.code, required this.expiresAt});

  /// Gibt null zurück, wenn kein gültiger 6-stelliger Code geliefert wurde.
  ///
  /// Das Ablaufdatum kommt vom Server. Geht die Handy-Uhr stark falsch,
  /// würde der Countdown sonst Unsinn anzeigen – dann gilt stattdessen
  /// "jetzt + 10 Minuten".
  static LinkCode? fromJson(dynamic json) {
    if (json is! Map) return null;
    final code = json['code']?.toString().trim() ?? '';
    if (!RegExp(r'^\d{6}$').hasMatch(code)) return null;

    final now = DateTime.now();
    final raw = json['expires_at'];
    var expires = raw is num
        ? DateTime.fromMillisecondsSinceEpoch(raw.toInt())
        : now.add(kLinkCodeTtl);
    if (expires.isBefore(now) ||
        expires.difference(now) > kLinkCodeTtl + const Duration(minutes: 1)) {
      expires = now.add(kLinkCodeTtl);
    }
    return LinkCode(code: code, expiresAt: expires);
  }

  Duration get remaining => expiresAt.difference(DateTime.now());
  bool get expired => remaining.isNegative || remaining == Duration.zero;

  /// "123 456" – besser lesbar als "123456".
  String get display => '${code.substring(0, 3)} ${code.substring(3)}';
}
