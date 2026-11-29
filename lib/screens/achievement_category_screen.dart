// ═══════════════════════════════════════════════════════════════
//  achievement_category_screen.dart – Erfolge einer Kategorie
//
//  ✅ HIER ÄNDERN: Zeilendesign, Texte (_AchievementRow)
//  ❌ NICHT ÄNDERN: achievementsProvider-Aufrufe (Logik liegt in
//                   achievement_repository.dart)
//
//  AUFBAU (bewusst ähnlich zu Mobdex/Fischerei-Logbuch):
//    1. Kompakter Kopf: "X / Y" + Prozent + Fortschrittsbalken
//    2. Status-Umschalter (Alle / Offen / Erledigt)
//    3. Liste: Abhak-Symbol, Name, Fortschritt "3.308 / 25.000" und
//       dünner Balken bei offenen Aufgaben. Tippen = manuell abhaken
//       bzw. wieder abhaken.
//
//  MANUELL VS. MOD:
//    - Ein Tipp setzt den Status sofort (optimistisch) und speichert ihn
//      im Backend. Schlägt das fehl, springt die Zeile zurück und eine
//      SnackBar nennt den Fehler.
//    - Ist die Mod verbunden, überschreibt sie den Stand beim nächsten
//      Sync wieder (Server-Wahrheit). Ein Hinweis unter dem Kopf sagt das.
//    - Ein kleines "MOD"-Label zeigt, dass der Stand aus /erfolge kommt.
//
//  ÄNDERUNGEN (Erfolge-Update):
//    - NEU: Datei.
// ═══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/app_colors.dart';
import '../core/app_format.dart';
import '../data/models/achievement.dart';
import '../data/repositories/achievement_repository.dart';
import '../widgets/app_background.dart';
import '../widgets/network_icon.dart';

enum _Status { all, open, done }

class AchievementCategoryScreen extends ConsumerStatefulWidget {
  /// Name der Kategorie, z.B. "Miner".
  final String categoryName;
  const AchievementCategoryScreen({super.key, required this.categoryName});

  @override
  ConsumerState<AchievementCategoryScreen> createState() =>
      _AchievementCategoryScreenState();
}

class _AchievementCategoryScreenState
    extends ConsumerState<AchievementCategoryScreen> {
  _Status _status = _Status.all;

  Future<void> _toggle(Achievement a) async {
    try {
      await ref.read(achievementsProvider.notifier).setDone(a, !a.done);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Speichern fehlgeschlagen: $e'),
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.darkCardElevated,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(achievementsProvider);
    final theme = Theme.of(context);

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(widget.categoryName)),
        body: async.when(
          data: (all) {
            final items = groupAchievements(all)
                .where((c) => c.name == widget.categoryName)
                .expand((c) => c.items)
                .toList();

            if (items.isEmpty) {
              return Center(
                child: Text('Keine Erfolge in dieser Kategorie',
                    style: theme.textTheme.bodyMedium),
              );
            }

            final total = items.length;
            final doneCount = items.where((a) => a.done).length;
            final filtered = items.where((a) {
              switch (_status) {
                case _Status.open:
                  return !a.done;
                case _Status.done:
                  return a.done;
                case _Status.all:
                  return true;
              }
            }).toList();

            return RefreshIndicator(
              onRefresh: () => ref.read(achievementsProvider.notifier).refresh(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  _HeaderCard(done: doneCount, total: total),
                  const SizedBox(height: 12),
                  _SegmentBar(
                    labels: [
                      'Alle ($total)',
                      'Offen (${total - doneCount})',
                      'Erledigt ($doneCount)',
                    ],
                    selected: _status.index,
                    onSelect: (i) => setState(() => _status = _Status.values[i]),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      '${filtered.length} Erfolg'
                      '${filtered.length == 1 ? '' : 'e'}'
                      ' \u00b7 Tippen = abhaken \u00b7 die Mod überschreibt '
                      'beim nächsten Sync',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.darkTextHint),
                    ),
                  ),
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text('Nichts in dieser Ansicht',
                            style: theme.textTheme.bodyMedium),
                      ),
                    )
                  else
                    for (final a in filtered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _AchievementRow(
                          achievement: a,
                          onTap: () => _toggle(a),
                        ),
                      ),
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

// ─── Kompakter Kopf: Fortschritt der Kategorie ────────────────

class _HeaderCard extends StatelessWidget {
  final int done, total;
  const _HeaderCard({required this.done, required this.total});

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
                child: Text('erledigt', style: theme.textTheme.bodySmall),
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

// ─── Status-Umschalter (Segment-Leiste) ───────────────────────

class _SegmentBar extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;
  const _SegmentBar({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected
                        ? AppColors.accent.withOpacity(0.20)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: i == selected
                          ? AppColors.accentLight
                          : AppColors.darkTextSecondary,
                      fontSize: 12,
                      fontWeight:
                          i == selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Erfolg-Zeile (abhakbar) ──────────────────────────────────

class _AchievementRow extends StatelessWidget {
  final Achievement achievement;
  final VoidCallback onTap;
  const _AchievementRow({required this.achievement, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final a = achievement;
    final theme = Theme.of(context);
    final showProgress = !a.done && a.goal > 1;
    final icon = a.icon;

    return Container(
      decoration: BoxDecoration(
        color: a.done
            ? Color.alphaBlend(
                AppColors.accent.withOpacity(0.08), AppColors.darkCard)
            : AppColors.darkCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: a.done
              ? AppColors.accent.withOpacity(0.35)
              : Colors.white.withOpacity(0.05),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                _CheckDot(checked: a.done),
                const SizedBox(width: 12),
                if (icon != null) ...[
                  NetworkIcon(
                    url: null,
                    size: 24,
                    fallback: Icons.emoji_events_outlined,
                    assetFallback: minecraftAssetPath(icon),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      if (showProgress) ...[
                        const SizedBox(height: 2),
                        Text(
                          '${AppFormat.number(a.progress.toDouble(), decimals: 0)}'
                          ' / ${AppFormat.number(a.goal.toDouble(), decimals: 0)}',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: AppColors.darkTextSecondary),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: a.fraction,
                            minHeight: 3,
                            color: AppColors.accent,
                            backgroundColor: Colors.white.withOpacity(0.07),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (a.source == 'mod') ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.accent.withOpacity(0.35),
                      ),
                    ),
                    child: const Text(
                      'MOD',
                      style: TextStyle(
                        color: AppColors.accentLight,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rundes Abhak-Symbol: leerer Ring → gefüllter Kreis mit Haken.
class _CheckDot extends StatelessWidget {
  final bool checked;
  const _CheckDot({required this.checked});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: checked ? AppColors.accent : Colors.transparent,
        border: Border.all(
          color: checked ? AppColors.accent : Colors.white.withOpacity(0.20),
          width: 1.5,
        ),
      ),
      child: checked
          ? const Icon(Icons.check_rounded, color: Colors.white, size: 15)
          : null,
    );
  }
}
