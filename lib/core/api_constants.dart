// ═══════════════════════════════════════════════════════════════
//  api_constants.dart – Alle API-URLs und Timeouts
//
//  ✅ HIER ÄNDERN: Neue Endpunkte hinzufügen
//  ✅ HIER ÄNDERN: Refresh-Intervalle anpassen
//  ❌ NICHT ÄNDERN: Klassen-Struktur / Konstruktor
//
//  API-DOKUMENTATION:
//    /market/items        → alle Materialien mit Icon-URL (kein Preis!)
//    /market/categories   → alle Kategorien mit Name + Icon
//    /market/prices       → Kategorie → Material → [BUY, SELL] Preise
//    /market/history/{m}  → Preisverlauf (HOURLY/DAILY/WEEKLY/MONTHLY)
//    /auctions/active     → alle aktiven Auktionen (mit Enchants & Lore)
//    /auctions/categories → Auktions-Kategorien
//    /merchant/rates      → OPShard Wechselkurse
//
//  ÄNDERUNGEN (Allzeithoch-Update):
//    - NEU: eigenes Backend "opapp-shards-api" (Cloudflare Worker + D1,
//      separates Repo) – trackt Allzeithoch & Kursverlauf der OPShards-
//      Wechselkurse, da die offizielle OPSUCHT-API selbst keine
//      Historie liefert. Läuft komplett unabhängig im Hintergrund
//      (Cron-Job alle 15 Min.), die App liest hier NUR (GET).
//
//  ÄNDERUNGEN (Server-Status-Update):
//    - Eigenes Backend umbenannt: "opapp-shards-api" → "opapp-api"
//      (deckt jetzt neben den OPShard-Kursen auch den Server-
//      Spieler-Rekord ab, der alte Name war nicht mehr treffend).
//      ⚠️ Auf Backend-Seite unbedingt die Deploy-Reihenfolge aus dem
//      Kommentar in wrangler.toml (opapp-api-Repo) beachten, bevor
//      diese URL live geht!
//    - NEU: serverStatusUrl – Live-Serverstatus direkt von mc-api.io
//      (Online-Status + aktuelle Spielerzahl). Bewusst NICHT
//      "opsucht.net" sondern "bc4.opsucht.iwmedia.ovh" (auf Wunsch).
//    - NEU: serverPeak – Spieler-Rekord (höchste je gemessene
//      Online-Spielerzahl + Datum) aus dem eigenen opapp-api Backend.
//
//  ÄNDERUNGEN (Server-Info-Update):
//    - NEU: serverPeakToday – wie serverPeak, aber nur die höchste
//      Online-Spielerzahl HEUTE (Kalendertag Europe/Berlin, siehe
//      berlinDateString() im Worker). Gleiches JSON-Format wie
//      serverPeak → ServerPeak.fromJson deckt beide ab.
//
//  ÄNDERUNGEN (Markt-Update):
//    - NEU: marketHistory(material) – Preisverlauf eines Items aus
//      der OPSUCHT-API. Eine Antwort enthält alle Zeitreihen
//      (HOURLY, DAILY, WEEKLY, MONTHLY), siehe market_history.dart.
//
//  ÄNDERUNGEN (Item-Datenbank-Update):
//    - NEU: supabaseUrl / supabaseAnonKey / supabaseItemsEndpoint /
//      supabaseHeaders – Anbindung der Item-Datenbank (BETA, Tabellen
//      items / categories / collections), siehe
//      catalog_repository.dart.
//    - Der "Publishable"-Key (sb_publishable_…) ist von Supabase
//      ausdrücklich für den Einsatz im Client vorgesehen und darf im
//      Repo stehen. Den Schutz der Daten übernimmt Row Level Security
//      in Supabase (für "anon" nur SELECT erlauben!). Niemals einen
//      "secret"-/service_role-Key hier eintragen.
//    - Es wird nur der apikey-Header gesendet (kein Authorization:
//      Bearer) – bei den neuen Publishable-Keys ist das der
//      vorgesehene Weg, der Key ist kein JWT.
//
//  ÄNDERUNGEN (Erfolge-Update):
//    - NEU: linkCreate / linkStatus / linkUnlink / achievementsUrl() /
//      achievementsManual – Erfolge-Tracking im eigenen opapp-api
//      Backend (siehe src/achievements.js im Worker-Repo). Alle diese
//      Aufrufe identifizieren das Gerät über den Header
//      deviceIdHeader (X-Device-Id), NICHT über einen Login.
//    - Die App spricht nie direkt mit den Supabase-Tabellen der
//      Erfolge, sondern immer über den Worker.
// ═══════════════════════════════════════════════════════════════

class ApiConstants {
  ApiConstants._();

  // ── Base URL ──────────────────────────────────────────────
  static const String baseUrl = 'https://api.opsucht.net';

  // ── Markt ─────────────────────────────────────────────────
  // /market/items      → nur Material + Icon (keine Preise!)
  // /market/categories → Kategorie-Namen + repräsentatives Icon
  // /market/prices     → die eigentlichen Kauf-/Verkaufspreise,
  //                      verschachtelt nach Kategorie → Material
  static const String marketItems      = '$baseUrl/market/items';
  static const String marketCategories = '$baseUrl/market/categories';
  static const String marketPrices     = '$baseUrl/market/prices';

  /// GET → Preisverlauf eines Items (alle Zeitreihen in EINER Antwort),
  /// siehe MarketHistory.fromJson. [material] ist die Material-ID
  /// wie in MarketItem.material (z.B. "DIAMOND_BLOCK").
  static String marketHistory(String material) =>
      '$baseUrl/market/history/${Uri.encodeComponent(material)}';

  // ── Auktionshaus ──────────────────────────────────────────
  // /auctions         → gibt nur API-Dokumentation zurück (nicht verwenden)
  // /auctions/active  → alle aktiven Auktionen inkl. Enchants & Lore
  static const String auctionsActive     = '$baseUrl/auctions/active';
  static const String auctionsCategories = '$baseUrl/auctions/categories';

  // ── Merchant / OPShards ───────────────────────────────────
  static const String merchantRates = '$baseUrl/merchant/rates';

  // ── OPAPP-Backend (eigenes Repo, Cloudflare Worker + D1) ──
  // ✅ Umbenannt von "opapp-shards-api" zu "opapp-api" (Server-
  // Status-Update) – deckt inzwischen mehr als nur Shard-Kurse ab.
  // Pollt selbstständig per Cron die OPSUCHT-API + mc-api.io und
  // speichert Allzeithoch, Kursverlauf, Tages-Peak und den Spieler-
  // Rekord – die App ruft hier NUR lesend ab, schreibt niemals selbst
  // (Ausnahme: die Erfolge-Routen weiter unten, die brauchen POST).
  static const String _backendBaseUrl = 'https://opapp-api.px32.workers.dev';

  /// GET → Liste aller Allzeithochs, siehe ShardAllTimeHigh.fromJson
  static const String shardsAth = '$_backendBaseUrl/shards/ath';

  /// GET → Kursverlauf für ein einzelnes Item (für den künftigen Graphen).
  /// [itemKey] muss mit ShardItem.athKey (shard_rate.dart) übereinstimmen.
  static String shardsHistory(String itemKey, {int days = 30}) =>
      '$_backendBaseUrl/shards/history/${Uri.encodeComponent(itemKey)}?days=$days';

  /// GET → Spieler-Rekord (höchste je gemessene Online-Spielerzahl +
  /// Datum), siehe ServerPeak.fromJson.
  static const String serverPeak = '$_backendBaseUrl/server/peak';

  /// GET → Höchste Online-Spielerzahl HEUTE (Kalendertag Europe/Berlin,
  /// siehe berlinDateString() im Worker) + Zeitpunkt. Gleiches JSON-
  /// Format wie serverPeak – ServerPeak.fromJson passt für beide.
  static const String serverPeakToday = '$_backendBaseUrl/server/peak/today';

  // ── Erfolge-Tracking (eigenes Backend, Supabase dahinter) ──
  // ✅ NEU (Erfolge-Update): Das Gerät wird über den Header
  // X-Device-Id erkannt (zufällige UUID, lokal gespeichert, siehe
  // device_id_repository.dart) – kein Login nötig.

  /// Header-Name für die Geräte-ID.
  static const String deviceIdHeader = 'X-Device-Id';

  /// POST {device_id} → { code, expires_at } – 6-stelliger Code für /opapp link.
  static const String linkCreate = '$_backendBaseUrl/api/link/create';

  /// GET → { linked, mc_name, linked_at, last_sync_at }
  static const String linkStatus = '$_backendBaseUrl/api/link/status';

  /// POST → { ok } – Verbindung zur Mod trennen (Fortschritt bleibt erhalten).
  static const String linkUnlink = '$_backendBaseUrl/api/link/unlink';

  /// GET → Katalog + eigener Fortschritt, siehe Achievement.fromJson.
  /// [menu] ist die Menü-Kennung ("erfolge", später "jobs" …).
  static String achievementsUrl({String menu = 'erfolge'}) =>
      '$_backendBaseUrl/api/achievements?menu=${Uri.encodeQueryComponent(menu)}';

  /// POST {id, done} → { ok } – manuelles Abhaken (für Nutzer ohne Mod).
  static const String achievementsManual = '$_backendBaseUrl/api/achievements/manual';

  // ── Item-Datenbank (Supabase, BETA) ────────────────────────
  // ✅ HIER ÄNDERN: Project URL / Publishable Key, falls sich das
  // Supabase-Projekt ändert. Nur lesend (GET) – die App schreibt
  // niemals in die Datenbank.
  static const String supabaseUrl = 'https://svstoiqsvnsxajajstfo.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_qwikdmKWjrSr8cXloKWUZA_MIiseRXB';

  /// GET → Items (mit Embed von categories/collections),
  /// siehe catalog_repository.dart.
  static const String supabaseItemsEndpoint = '$supabaseUrl/rest/v1/items';

  /// Pflicht-Header für jede Supabase-REST-Anfrage.
  static const Map<String, String> supabaseHeaders = {
    'apikey': supabaseAnonKey,
  };

  // ── Live-Serverstatus (mc-api.io) ──────────────────────────
  // ✅ HIER ÄNDERN: Server-Adresse. Bewusst "bc4.opsucht.iwmedia.ovh"
  // statt "opsucht.net" (auf Wunsch) – dieselbe Adresse verwendet
  // auch der Worker (PLAYER_STATUS_URL in worker.js, opapp-api Repo)
  // für die Rekord-Erfassung.
  static const String serverStatusUrl =
      'https://mc-api.io/server/java/bc4.opsucht.iwmedia.ovh';

  // ── Externe Spieler-Namen-API (mc-api.io) ──────────────────
  // Löst eine Verkäufer-UUID in den aktuellen Spielernamen auf.
  // Limit: 500 Requests/Tag → IMMER über PlayerNameRepository
  // (mit 7-Tage-Cache) aufrufen, NIEMALS direkt!
  static const String _mcApiBaseUrl = 'https://mc-api.io';
  static String nameByUuid(String uuid) => '$_mcApiBaseUrl/name/$uuid';

  // ── Externe Links ─────────────────────────────────────────
  static const String websiteUrl = 'https://opsucht.net';
  static const String rulesUrl   = 'https://wiki.opsucht.net/regelwerk/';

  // ── Über-Screen: Entwickler-Links ──────────────────────────
  static const String bioUrl     = 'https://guns.lol/mobilegamer1577';
  static const String discordUrl = 'https://discord.gg/6zaJXKDqN4';
  static const String githubUrl  = 'https://github.com/MobileGamer1577/opapp';

  // ── Über-Screen: Credits (Datenquellen) ────────────────────
  // baseUrl, websiteUrl & rulesUrl sind oben bereits definiert
  // und werden im Credits-Bereich des Über-Screens wiederverwendet.
  static const String mcApiCreditUrl = 'https://mc-api.io';

  // ── Auto-Refresh Intervalle ───────────────────────────────
  static const Duration auctionRefreshInterval = Duration(seconds: 30);
  static const Duration ratesRefreshInterval   = Duration(minutes: 5);
  static const Duration serverStatusRefreshInterval = Duration(seconds: 30);

  // ── HTTP Timeouts ─────────────────────────────────────────
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
