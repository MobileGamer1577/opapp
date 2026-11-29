// ═══════════════════════════════════════════════════════════════
//  achievements_screen.dart – Erfolge-Tracker (Kategorien-Übersicht)
//
//  ✅ HIER ÄNDERN: Kartendesign, Texte
//  ❌ NICHT ÄNDERN: achievementsProvider-/linkStatusProvider-Aufrufe
//
//  AUFBAU:
//    1. Mod-Banner: "Mod verbunden als <Name>" oder "Mod nicht
//       verbunden" (Tipp → Konto-Screen).
//    2. Gesamt-Karte: "X / Y erledigt" + Prozent + Fortschrittsbalken
//       über ALLE Kategorien.
//    3. Kategorien-Liste: je Kategorie Icon, Name, "x / y erledigt",
//       Balken. Tipp → AchievementCategoryScreen (Aufgaben abhaken).
//
//  DATEN: Der Katalog füllt sich selbstständig – jede Aufgabe, die
//  irgendeine Mod aus /erfolge meldet, erscheint hier. Ist er noch
//  leer, erklärt ein Hinweis, wie er sich füllt. Pull-to-Refresh
//  lädt neu.
//
//  ÄNDERUNGEN (Erfolge-Update):
//    - NEU: Datei. Erreichbar über Tools & Hilfe → Erfolge.
// ═══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/app_colors.dart';
import '../core/app_router.dart';
import '../data/models/achievement.dart';
import '../data/repositories/achievement_repository.dart';
import '../data/repositories/link_repository.dart';
import '../widgets/app_background.dart';
import '../widgets/network_icon.dart';

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(achievementsProvider);
    final theme = Theme.of(context);

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Erfolge')),
        body: async.when(
          data: (all) {
            final categories = groupAchievements(all);
            final total = all.length;
            final done = all.where((a) => a.done).length;

            return RefreshIndicator(
              onRefresh: () => ref.read(achievementsProvider.notifier).refresh(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  const _ModBanner(),
                  const SizedBox(height: 12),
                  if (categories.isEmpty)
                    const _EmptyInfo()
                  else ...[
                    _TotalCard(done: done, total: total),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 10),
                      child: Text(
                        '${categories.length} Kategorie'
                        '${categories.length == 1 ? '' : 'n'}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    for (final c in categories)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _CategoryCard(
                          category: c,
                          onTap: () => context.push(
                            AppRoutes.achievementCategoryPath(c.name),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, color: AppColors.error, size: 40),
                const SizedBox(height: 12),
                Text(e.toString(), style: theme.textTheme.bodyMedium),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => ref.invalidate(achievementsProvider),
                  child: const Text('Erneut versuchen'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Mod-Banner (Verbindungsstatus, tippbar zum Konto) ────────

class _ModBanner extends ConsumerWidget {
  const _ModBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(linkStatusProvider).value;
    // Solange der Status noch lädt oder fehlt, kein Banner zeigen.
    if (status == null) return const SizedBox.shrink();

    final linked = status.linked;
    final color = linked ? AppColors.success : AppColors.warning;
    final text = linked
        ? 'Mod verbunden als ${status.mcName ?? 'Spieler'}'
        : 'Mod nicht verbunden – Erfolge manuell abhaken oder verbinden';

    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push(AppRoutes.account),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(
                  linked ? Icons.link_rounded : Icons.link_off_rounded,
                  color: color,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(
                      color: AppColors.darkTextSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded,
                    color: color.withOpacity(0.7), size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Gesamt-Karte ─────────────────────────────────────────────

class _TotalCard extends StatelessWidget {
  final int done, total;
  const _TotalCard({required this.done, required this.total});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pct = total == 0 ? 0.0 : done / total;
    final complete = total > 0 && done == total;
    final barColor = complete ? AppColors.success : AppColors.accent;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$done',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 24,
                ),
              ),
              Text(
                ' / $total',
                style: const TextStyle(
                  color: AppColors.darkTextSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Erfolge erledigt', style: theme.textTheme.bodySmall),
              ),
              Text(
                '${(pct * 100).round()} %',
                style: TextStyle(
                  color: barColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              minHeight: 5,
              color: barColor,
              backgroundColor: Colors.white.withOpacity(0.07),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Kategorie-Karte ──────────────────────────────────────────

class _CategoryCard extends StatelessWidget {
  final AchievementCategory category;
  final VoidCallback onTap;
  const _CategoryCard({required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final complete = category.total > 0 && category.doneCount == category.total;
    final barColor = complete ? AppColors.success : AppColors.accent;
    final icon = category.icon;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: complete
              ? AppColors.success.withOpacity(0.30)
              : Colors.white.withOpacity(0.06),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.accent.withOpacity(0.18)),
                  ),
                  child: Center(
                    child: NetworkIcon(
                      url: null,
                      size: 30,
                      fallback: Icons.emoji_events_outlined,
                      assetFallback:
                          icon != null ? minecraftAssetPath(icon) : null,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              category.name,
                              style: theme.textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${category.doneCount} / ${category.total}',
                            style: TextStyle(
                              color: barColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: category.fraction.clamp(0.0, 1.0),
                          minHeight: 4,
                          color: barColor,
                          backgroundColor: Colors.white.withOpacity(0.07),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.darkTextHint, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Hinweis bei leerem Katalog ───────────────────────────────

class _EmptyInfo extends StatelessWidget {
  const _EmptyInfo();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(Icons.emoji_events_outlined,
              color: AppColors.darkTextHint, size: 36),
          const SizedBox(height: 10),
          Text('Noch keine Erfolge im Katalog',
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Der Katalog füllt sich automatisch: Verbinde die OPAPP-Mod '
            '(Einstellungen → Konto), öffne im Spiel /erfolge und klicke '
            'durch die Kategorien. Danach erscheinen die Erfolge hier.',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
