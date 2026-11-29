// ═══════════════════════════════════════════════════════════════
//  account_screen.dart – "Minecraft verbinden (OPAPP Mod)"
//
//  ✅ HIER ÄNDERN: Texte, Kartendesign
//  ❌ NICHT ÄNDERN: linkStatusProvider-/linkRepositoryProvider-/
//                   deviceIdProvider-Aufrufe
//
//  AUFBAU:
//    1. Status-Karte: "Verbunden als <Name>" + letzter Sync, oder
//       "Nicht verbunden". Verbunden → Button "Verbindung trennen".
//    2. Code-Karte: Button erzeugt einen 6-stelligen Code für die
//       Geräte-ID dieser App (10 Minuten gültig, Countdown). Anzeige
//       mit Kopier-Buttons für Code und fertigen Befehl
//       "/opapp link 123456". Ist die App schon verbunden, heißt der
//       Button "Neu verbinden" (ein neuer Code ersetzt die alte
//       Verknüpfung, sobald er im Spiel eingelöst wurde).
//    3. Anleitung in 4 Schritten.
//
//  WÄHREND EIN CODE ANGEZEIGT WIRD:
//    - Sekunden-Timer für den Countdown
//    - alle 3 Sekunden wird der Verbindungsstatus neu abgefragt. Sobald
//      sich "linked_at" ändert (Code wurde im Spiel eingelöst), zeigt
//      der Screen "Verbunden" und blendet den Code aus. Verglichen wird
//      bewusst linked_at VORHER/NACHHER statt mit der Handy-Uhr – so
//      stört eine falsch gehende Uhr nicht.
//    Beide Timer laufen nur, solange ein gültiger Code sichtbar ist, und
//    werden in dispose() gestoppt.
//
//  Trennen löscht nur die Mod-Verbindung (der Mod-Token wird ungültig).
//  Der Erfolge-Fortschritt bleibt in der App erhalten.
//
//  ÄNDERUNGEN (Erfolge-Update):
//    - NEU: Datei. Ersetzt den Platzhalter "Diese Funktion ist noch
//      nicht verfügbar" hinter Einstellungen → Konto.
// ═══════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/app_colors.dart';
import '../core/app_format.dart';
import '../data/models/link_status.dart';
import '../data/repositories/device_id_repository.dart';
import '../data/repositories/link_repository.dart';
import '../widgets/app_background.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  LinkCode? _code;

  /// linked_at beim Erzeugen des Codes – ändert sich der Wert, wurde der
  /// Code im Spiel eingelöst.
  DateTime? _linkedAtBefore;

  bool _busy = false;
  Timer? _tick;
  Timer? _poll;

  @override
  void dispose() {
    _stopTimers();
    super.dispose();
  }

  void _startTimers() {
    _stopTimers();
    // Countdown aktualisieren; läuft der Code ab, Timer beenden.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final code = _code;
      if (code == null) return;
      if (code.expired) _stopTimers();
      setState(() {});
    });
    // Status regelmäßig neu abfragen, um das Einlösen im Spiel zu erkennen.
    _poll = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) ref.invalidate(linkStatusProvider);
    });
  }

  void _stopTimers() {
    _tick?.cancel();
    _poll?.cancel();
    _tick = null;
    _poll = null;
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.darkCardElevated,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _createCode() async {
    setState(() => _busy = true);
    try {
      final deviceId = await ref.read(deviceIdProvider.future);
      final code = await ref.read(linkRepositoryProvider).createCode(deviceId);
      if (!mounted) return;
      setState(() {
        _code = code;
        _linkedAtBefore = ref.read(linkStatusProvider).value?.linkedAt;
      });
      _startTimers();
    } catch (e) {
      _snack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlink() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verbindung trennen?'),
        content: const Text(
          'Die Mod synchronisiert danach nicht mehr mit dieser App. '
          'Dein bisheriger Fortschritt bleibt erhalten. Du kannst jederzeit '
          'neu verbinden.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Trennen',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final deviceId = await ref.read(deviceIdProvider.future);
      await ref.read(linkRepositoryProvider).unlink(deviceId);
      ref.invalidate(linkStatusProvider);
      _snack('Verbindung getrennt.');
    } catch (e) {
      _snack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    _snack('$label kopiert');
  }

  @override
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(linkStatusProvider);
    final theme = Theme.of(context);
    final linked = statusAsync.value?.linked == true;

    // Code wurde im Spiel eingelöst → Anzeige beenden.
    ref.listen<AsyncValue<LinkStatus>>(linkStatusProvider, (prev, next) {
      final s = next.value;
      if (_code != null &&
          s != null &&
          s.linked &&
          s.linkedAt != _linkedAtBefore) {
        _stopTimers();
        setState(() => _code = null);
        _snack('Verbunden als ${s.mcName ?? 'Spieler'}!');
      }
    });

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Minecraft verbinden')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ─── Status ───────────────────────────────────────
            _StatusCard(
              statusAsync: statusAsync,
              onRetry: () => ref.invalidate(linkStatusProvider),
            ),
            if (linked) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _unlink,
                  icon: const Icon(Icons.link_off_rounded, size: 18),
                  label: const Text('Verbindung trennen'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(color: AppColors.error.withOpacity(0.45)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),

            // ─── Code ─────────────────────────────────────────
            const _SectionLabel('VERKNÜPFUNGSCODE'),
            const SizedBox(height: 4),
            Text(
              linked
                  ? 'Neuen Code erzeugen, um die Mod neu zu verbinden '
                      '(z.B. nach einem PC-Wechsel).'
                  : 'Erzeuge einen Code und gib ihn im Spiel ein.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            _CodeCard(
              code: _code,
              busy: _busy,
              linked: linked,
              onCreate: _createCode,
              onCopyCode: (code) => _copy(code, 'Code'),
              onCopyCommand: (cmd) => _copy(cmd, 'Befehl'),
            ),
            const SizedBox(height: 24),

            // ─── Anleitung ────────────────────────────────────
            const _SectionLabel('SO GEHT\'S'),
            const SizedBox(height: 10),
            const _StepsCard(),
            const SizedBox(height: 16),
            _DeviceIdHint(),
          ],
        ),
      ),
    );
  }
}

// ─── Sektions-Label ───────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.accentLight,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

// ─── Status-Karte ─────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  final AsyncValue<LinkStatus> statusAsync;
  final VoidCallback onRetry;
  const _StatusCard({required this.statusAsync, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget content;
    Color color = AppColors.darkTextSecondary;
    IconData icon = Icons.link_off_rounded;

    final status = statusAsync.value;
    if (status != null) {
      if (status.linked) {
        color = AppColors.success;
        icon = Icons.link_rounded;
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Verbunden als ${status.mcName ?? 'Spieler'}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 2),
            Text(
              status.lastSyncAt != null
                  ? 'Zuletzt synchronisiert: '
                      '${AppFormat.dateTime(status.lastSyncAt!)}'
                  : 'Noch nichts synchronisiert – öffne im Spiel /erfolge.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: AppColors.darkTextHint),
            ),
          ],
        );
      } else {
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nicht verbunden', style: theme.textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(
              'Verbinde die OPAPP-Mod, damit deine Erfolge automatisch '
              'abgehakt werden.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: AppColors.darkTextHint),
            ),
          ],
        );
      }
    } else if (statusAsync.hasError) {
      icon = Icons.cloud_off_rounded;
      content = Row(
        children: [
          Expanded(
            child: Text(
              'Status nicht verfügbar\n${statusAsync.error}',
              style: theme.textTheme.bodyMedium,
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Erneut')),
        ],
      );
    } else {
      content = Text('Wird geladen …', style: theme.textTheme.bodyMedium);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.30)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(child: content),
        ],
      ),
    );
  }
}

// ─── Code-Karte ───────────────────────────────────────────────

class _CodeCard extends StatelessWidget {
  final LinkCode? code;
  final bool busy;
  final bool linked;
  final VoidCallback onCreate;
  final ValueChanged<String> onCopyCode;
  final ValueChanged<String> onCopyCommand;

  const _CodeCard({
    required this.code,
    required this.busy,
    required this.linked,
    required this.onCreate,
    required this.onCopyCode,
    required this.onCopyCommand,
  });

  String _mmss(Duration d) {
    final total = d.inSeconds < 0 ? 0 : d.inSeconds;
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = code;
    final active = c != null && !c.expired;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: active
              ? AppColors.accent.withOpacity(0.40)
              : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (c == null) ...[
            Text(
              'Noch kein Code erzeugt.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ] else if (active) ...[
            Center(
              child: Text(
                c.display,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'monospace',
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                'Gültig noch ${_mmss(c.remaining)}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: AppColors.warning),
              ),
            ),
            const SizedBox(height: 14),
            // Fertiger Befehl zum Kopieren
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onCopyCommand('/opapp link ${c.code}'),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.darkBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.07)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '/opapp link ${c.code}',
                        style: const TextStyle(
                          color: AppColors.accentLight,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const Icon(Icons.copy_rounded,
                        color: AppColors.darkTextSecondary, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () => onCopyCode(c.code),
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Nur den Code kopieren'),
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.timer_off_outlined,
                    color: AppColors.error, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Der Code ist abgelaufen.',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: AppColors.error),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: busy ? null : onCreate,
            icon: busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    linked ? Icons.sync_rounded : Icons.vpn_key_rounded,
                    size: 18,
                  ),
            label: Text(
              active
                  ? 'Neuen Code erzeugen'
                  : linked
                      ? 'Neu verbinden'
                      : 'Code erzeugen',
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Anleitung ────────────────────────────────────────────────

class _StepsCard extends StatelessWidget {
  const _StepsCard();

  @override
  Widget build(BuildContext context) {
    const steps = <String>[
      'Installiere die OPAPP-Mod (Fabric, Minecraft 1.21.11).',
      'Erzeuge oben einen Code.',
      'Tippe im Spiel /opapp link <Code> (oder kopiere den fertigen Befehl).',
      'Öffne /erfolge und klicke durch die Kategorien – die App füllt sich '
          'von selbst.',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          for (int i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        color: AppColors.accentLight,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      steps[i],
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Hinweis zur Geräte-ID ────────────────────────────────────

class _DeviceIdHint extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(deviceIdProvider).value;
    final short = id == null ? '…' : '${id.substring(0, 8)}…';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        'Dein Fortschritt hängt an einer anonymen Geräte-ID ($short), '
        'nicht an einem Konto. Wird die App-Datenbank gelöscht oder die App '
        'neu installiert, beginnt ein neuer Fortschritt.',
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: AppColors.darkTextHint),
      ),
    );
  }
}
