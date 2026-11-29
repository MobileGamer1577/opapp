// ═══════════════════════════════════════════════════════════════
//  app_router.dart – Navigation der App
//
//  ✅ HIER ÄNDERN: Neue Routen registrieren
//  ✅ HIER ÄNDERN: Route-Namen (AppRoutes Klasse)
//  ❌ NICHT ÄNDERN: routerProvider Struktur
//
//  NEUE ROUTE HINZUFÜGEN:
//    1. String-Konstante in AppRoutes ergänzen
//    2. GoRoute in der routes: [...] Liste ergänzen
//
//  NAVIGATION IM CODE:
//    context.push(AppRoutes.market)   → mit Back-Button
//    context.go(AppRoutes.dashboard)  → ohne Back-Button
//    context.pop()                    → zurück
//
//  ÄNDERUNGEN (Einstellungen-Update):
//    - Neue Route AppRoutes.about → AboutScreen
//      (erreichbar über die "Über"-Karte im Einstellungen-Screen)
//
//  ÄNDERUNGEN (Screen-Update):
//    - Neue Route AppRoutes.appearance → AppearanceScreen
//      (ersetzt das bisherige Erscheinungsbild-Bottom-Sheet)
//    - Neue Route AppRoutes.serviceStatus → ServiceStatusScreen
//      (erreichbar über die "Dienstverfügbarkeit"-Karte, vormals
//      "Speicher", im Einstellungen-Screen)
//
//  ÄNDERUNGEN (Server-Status-Update):
//    - Neue Route AppRoutes.serverInfo → ServerInfoScreen (Live-
//      Status, Geburtstags-Countdown, Spieler-Rekord – erreichbar
//      über die Server-Status-Zeile auf dem Dashboard)
//    - Neue Route AppRoutes.calculator → ShardCalculatorScreen
//      (erreichbar über den Rechner-Button im Wertstoffhändler-
//      Screen UND als erste Karte im "Tools & Hilfe"-Screen)
//
//  ÄNDERUNGEN (Markt-Update):
//    - Neue Route AppRoutes.marketList → MarketListScreen
//      (Item-Liste mit Suche, Kategorie-Filter und Sortierung).
//      Optionale Query-Parameter: ?category=<Name> (Vorauswahl),
//      ?focus=1 (Suchfeld direkt fokussieren). Pfad bitte immer
//      über AppRoutes.marketListPath() bauen.
//    - Neue Route AppRoutes.marketItem/:material → MarketItemScreen
//      (Item-Detail als Vollbild-Seite mit Preisverlauf). Pfad bitte
//      über AppRoutes.marketItemPath(material) bauen.
//
//  ÄNDERUNGEN (Mobdex-Update):
//    - Neue Route AppRoutes.mobdex → MobdexScreen (Mobdex-Tracker für
//      den Jägerjob, erreichbar über "Tools & Hilfe")
//
//  ÄNDERUNGEN (Fischerei-Logbuch-Update):
//    - Neue Route AppRoutes.fishLog → FishLogScreen (Fischerei-Logbuch
//      für den Fischerjob, erreichbar über "Tools & Hilfe", direkt
//      unter dem Mobdex)
//
//  ÄNDERUNGEN (Item-Datenbank-Update):
//    - Neue Route AppRoutes.itemDatabase → ItemDatabaseScreen
//      (Item-Datenbank mit BETA-Badge, erreichbar über "Tools & Hilfe",
//      direkt unter dem Fischerei-Logbuch)
//
//  ÄNDERUNGEN (Erfolge-Update):
//    - NEU: AppRoutes.account → AccountScreen ("Minecraft verbinden",
//      erreichbar über Einstellungen → Konto)
//    - NEU: AppRoutes.achievements → AchievementsScreen (Erfolge-
//      Tracker, erreichbar über "Tools & Hilfe")
//    - NEU: AppRoutes.achievementCategory/:name →
//      AchievementCategoryScreen (Erfolge einer Kategorie). Pfad bitte
//      über AppRoutes.achievementCategoryPath(name) bauen.
//    - ENTFERNT: AppRoutes.commands + Import/Route von CommandsScreen.
//      "Server Commands" und "Restriktionen" gibt es unter "Tools &
//      Hilfe" nicht mehr (die Infos übernimmt künftig eine integrierte
//      KI). Die Dateien lib/screens/commands_screen.dart,
//      lib/help/command_model.dart und lib/help/commands_data.dart
//      werden nicht mehr gebraucht und können gelöscht werden.
// ═══════════════════════════════════════════════════════════════

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../screens/dashboard_screen.dart';
import '../screens/market_screen.dart';
import '../screens/market_list_screen.dart';
import '../screens/market_item_screen.dart';
import '../screens/auctions_screen.dart';
import '../screens/shards_screen.dart';
import '../screens/help_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/about_screen.dart';
import '../screens/appearance_screen.dart';
import '../screens/service_status_screen.dart';
import '../screens/server_info_screen.dart';
import '../screens/shard_calculator_screen.dart';
import '../screens/mobdex_screen.dart';
import '../screens/fish_log_screen.dart';
import '../screens/item_database_screen.dart';
import '../screens/account_screen.dart';
import '../screens/achievements_screen.dart';
import '../screens/achievement_category_screen.dart';
// ← Neue Screen-Imports hier hinzufügen

// ── Route-Namen als Konstanten ────────────────────────────────
abstract class AppRoutes {
  static const dashboard = '/';
  static const market = '/market';
  static const marketList = '/market/list';
  static const marketItem = '/market/item';
  static const auctions = '/auctions';
  static const shards = '/shards';
  static const help = '/help';
  static const settings = '/settings';
  static const about = '/about';
  static const appearance = '/appearance';
  static const serviceStatus = '/service-status';
  static const serverInfo = '/server-info';
  static const calculator = '/calculator';
  static const mobdex = '/mobdex';
  static const fishLog = '/fish-log';
  static const itemDatabase = '/item-database';
  static const account = '/account';
  static const achievements = '/achievements';
  static const achievementCategory = '/achievements/category';
  // ← Neue Route hier ergänzen

  /// Pfad zur Markt-Liste, optional mit vorausgewählter Kategorie
  /// und/oder fokussiertem Suchfeld.
  static String marketListPath({String? category, bool focusSearch = false}) {
    final params = <String, String>{};
    if (category != null && category.isNotEmpty) params['category'] = category;
    if (focusSearch) params['focus'] = '1';
    if (params.isEmpty) return marketList;
    return Uri(path: marketList, queryParameters: params).toString();
  }

  /// Pfad zum Detail-Screen eines Markt-Items (Material-ID, z.B.
  /// "DIAMOND_BLOCK").
  static String marketItemPath(String material) =>
      '$marketItem/${Uri.encodeComponent(material)}';

  /// Pfad zu den Erfolgen einer Kategorie (Name, z.B. "Miner").
  static String achievementCategoryPath(String name) =>
      '$achievementCategory/${Uri.encodeComponent(name)}';
}

// ── Router Provider ───────────────────────────────────────────
// routerProvider wird in lib/app.dart verwendet.
// Kein ShellRoute – Gradient-Hintergrund kommt vom AppBackground Widget.
// context.push() sorgt dafür dass der Back-Button automatisch erscheint.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.dashboard,
    routes: [
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (_, __) => const DashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.market,
        builder: (_, __) => const MarketScreen(),
      ),
      GoRoute(
        path: AppRoutes.marketList,
        builder: (_, state) => MarketListScreen(
          initialCategory: state.uri.queryParameters['category'],
          autofocusSearch: state.uri.queryParameters['focus'] == '1',
        ),
      ),
      GoRoute(
        path: '${AppRoutes.marketItem}/:material',
        builder: (_, state) => MarketItemScreen(
          material: state.pathParameters['material'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.auctions,
        builder: (_, __) => const AuctionsScreen(),
      ),
      GoRoute(
        path: AppRoutes.shards,
        builder: (_, __) => const ShardsScreen(),
      ),
      GoRoute(
        path: AppRoutes.help,
        builder: (_, __) => const HelpScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.about,
        builder: (_, __) => const AboutScreen(),
      ),
      GoRoute(
        path: AppRoutes.appearance,
        builder: (_, __) => const AppearanceScreen(),
      ),
      GoRoute(
        path: AppRoutes.serviceStatus,
        builder: (_, __) => const ServiceStatusScreen(),
      ),
      GoRoute(
        path: AppRoutes.serverInfo,
        builder: (_, __) => const ServerInfoScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculator,
        builder: (_, __) => const ShardCalculatorScreen(),
      ),
      GoRoute(
        path: AppRoutes.mobdex,
        builder: (_, __) => const MobdexScreen(),
      ),
      GoRoute(
        path: AppRoutes.fishLog,
        builder: (_, __) => const FishLogScreen(),
      ),
      GoRoute(
        path: AppRoutes.itemDatabase,
        builder: (_, __) => const ItemDatabaseScreen(),
      ),
      GoRoute(
        path: AppRoutes.account,
        builder: (_, __) => const AccountScreen(),
      ),
      GoRoute(
        path: AppRoutes.achievements,
        builder: (_, __) => const AchievementsScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.achievementCategory}/:name',
        builder: (_, state) => AchievementCategoryScreen(
          categoryName: state.pathParameters['name'] ?? '',
        ),
      ),
      // ← Neue GoRoute hier ergänzen, z.B.:
      // GoRoute(
      //   path:    AppRoutes.stats,
      //   builder: (_, __) => const StatsScreen(),
      // ),
    ],
  );
});
