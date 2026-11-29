// ═══════════════════════════════════════════════════════════════
//  help_screen.dart – "Tools & Hilfe"-Screen
//
//  ✅ HIER ÄNDERN: Karten ergänzen/anpassen
//  ❌ NICHT ÄNDERN: Klassenname HelpScreen / Dateiname (bewusst
//                   unverändert gelassen – nur Anzeigetexte ändern
//                   sich, siehe Minimal-Diff-Prinzip)
//
//  ÄNDERUNGEN (Server-Status-Update / Tools-Umbau):
//    - Screen-Titel "Hilfe & Support" → "Tools & Hilfe"
//    - NEU: Karte "Wertstoff-Rechner" an ERSTER Stelle, öffnet den
//      neuen Rechner (AppRoutes.calculator, siehe
//      shard_calculator_screen.dart). Die vier bisherigen Karten
//      (Commands, Regelwerk, Restriktionen, Website) bleiben in
//      ihrer bisherigen Reihenfolge darunter bestehen.
//    - NEU: Regelwerk- und Website-Karte (externe Links) zeigen jetzt
//      ein kleines "öffnet extern"-Icon (Icons.open_in_new) neben dem
//      Titel – Commands/Restriktionen bleiben ohne, da reine In-App-
//      Navigation.
//
//  ÄNDERUNGEN (Mobdex-Update):
//    - NEU: Karte "Mobdex" an ZWEITER Stelle (direkt unter dem
//      Wertstoff-Rechner), öffnet den Mobdex-Tracker für den
//      Jägerjob (AppRoutes.mobdex, siehe mobdex_screen.dart).
//
//  ÄNDERUNGEN (Fischerei-Logbuch-Update):
//    - NEU: Karte "Fischerei-Logbuch" an DRITTER Stelle (direkt unter
//      dem Mobdex), öffnet das Logbuch für den Fischerjob
//      (AppRoutes.fishLog, siehe fish_log_screen.dart).
//
//  ÄNDERUNGEN (Item-Datenbank-Update):
//    - NEU: Karte "Item-Datenbank" an VIERTER Stelle (direkt unter dem
//      Fischerei-Logbuch), öffnet die Item-Datenbank
//      (AppRoutes.itemDatabase, siehe item_database_screen.dart).
//    - NEU: _HelpCard hat den Parameter isBeta. Ist er gesetzt, steht
//      neben dem Titel das auffällige BETA-Badge (widgets/
//      beta_badge.dart) – die Datenbank ist noch im Aufbau, Daten
//      können sich ändern oder wieder entfernt werden.
//
//  ÄNDERUNGEN (Erfolge-Update):
//    - ENTFERNT: Karten "Server Commands" und "Restriktionen" samt
//      Restriktionen-Bottom-Sheet (_RestrictionsSheet/_RestrictionTile).
//      Diese Infos soll künftig eine integrierte KI abdecken, das Menü
//      bleibt dadurch schlank. Die Route AppRoutes.commands ist
//      ebenfalls entfernt (siehe app_router.dart).
//    - NEU: Karte "Erfolge" an VIERTER Stelle (direkt unter dem
//      Fischerei-Logbuch, über der Item-Datenbank) – öffnet den
//      Erfolge-Tracker (AppRoutes.achievements, siehe
//      achievements_screen.dart).
// ═══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_colors.dart';
import '../core/api_constants.dart';
import '../core/app_router.dart';
import '../widgets/app_background.dart';
import '../widgets/beta_badge.dart';

class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Tools & Hilfe')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ─── Wertstoff-Rechner (an erster Stelle) ──────────
            _HelpCard(
              icon: Icons.calculate_outlined,
              title: 'Wertstoff-Rechner',
              description: 'Preise, Umrechnung & Ertrag berechnen.',
              color: AppColors.accent,
              onTap: () => context.push(AppRoutes.calculator),
            ),
            const SizedBox(height: 12),

            // ─── Mobdex (an zweiter Stelle) ────────────────────
            _HelpCard(
              icon: Icons.pets_rounded,
              title: 'Mobdex',
              description: 'Jägerjob: Mobs abhaken & Cooldown im Blick.',
              color: AppColors.sectionAuction,
              onTap: () => context.push(AppRoutes.mobdex),
            ),
            const SizedBox(height: 12),

            // ─── Fischerei-Logbuch (an dritter Stelle) ─────────
            _HelpCard(
              icon: Icons.set_meal_rounded,
              title: 'Fischerei-Logbuch',
              description: 'Fischerjob: Fänge abhaken & Seltenheiten im Blick.',
              color: AppColors.sectionMarket,
              onTap: () => context.push(AppRoutes.fishLog),
            ),
            const SizedBox(height: 12),

            // ─── Erfolge (NEU, direkt unter dem Logbuch) ───────
            _HelpCard(
              icon: Icons.emoji_events_outlined,
              title: 'Erfolge',
              description: 'Erfolge abhaken & mit der OPAPP-Mod synchronisieren.',
              color: AppColors.gold,
              onTap: () => context.push(AppRoutes.achievements),
            ),
            const SizedBox(height: 12),

            // ─── Item-Datenbank (BETA) ─────────────────────────
            _HelpCard(
              icon: Icons.inventory_2_rounded,
              title: 'Item-Datenbank',
              description: 'Neue Items & Katalog mit Suche und Details.',
              color: AppColors.sectionHelp,
              isBeta: true,
              onTap: () => context.push(AppRoutes.itemDatabase),
            ),
            const SizedBox(height: 12),

            // ─── Externe Links ─────────────────────────────────
            _HelpCard(
              icon: Icons.menu_book_outlined,
              title: 'Regelwerk',
              description: 'Alle Server-Regeln auf einen Blick.',
              color: AppColors.info,
              isExternal: true,
              onTap: () => _openUrl(context, ApiConstants.rulesUrl),
            ),
            const SizedBox(height: 12),
            _HelpCard(
              icon: Icons.language_outlined,
              title: 'Zur OPSUCHT Website',
              description: 'Offizielle Website, Neuigkeiten & mehr.',
              color: AppColors.darkTextSecondary,
              isExternal: true,
              onTap: () => _openUrl(context, ApiConstants.websiteUrl),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Link konnte nicht geöffnet werden.')),
        );
      }
    }
  }
}

// ─── Hilfe-Karte ─────────────────────────────────────────────

class _HelpCard extends StatelessWidget {
  final IconData icon;
  final String title, description;
  final Color color;
  final VoidCallback onTap;

  /// ✅ NEU (Server-Status-Update): zeigt ein kleines "öffnet extern"-
  /// Icon neben dem Titel, für Karten die einen externen Link öffnen
  /// (Regelwerk, Website) statt in der App zu navigieren.
  final bool isExternal;

  /// ✅ NEU (Item-Datenbank-Update): zeigt das BETA-Badge neben dem
  /// Titel, für Features, die noch im Aufbau sind.
  final bool isBeta;

  const _HelpCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.onTap,
    this.isExternal = false,
    this.isBeta = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(title, style: theme.textTheme.titleMedium),
                        ),
                        if (isBeta) ...[
                          const SizedBox(width: 8),
                          const BetaBadge(),
                        ],
                        if (isExternal) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.open_in_new,
                            size: 14,
                            color: AppColors.darkTextHint,
                          ),
                        ],
                      ],
                    ),
                    Text(description, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              Icon(Icons.chevron_right,
                  color: theme.textTheme.bodySmall?.color),
            ],
          ),
        ),
      ),
    );
  }
}
