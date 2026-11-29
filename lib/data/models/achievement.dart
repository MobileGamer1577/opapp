// ═══════════════════════════════════════════════════════════════
//  achievement.dart – Datenmodell für einen Erfolg (Katalog + Fortschritt)
//
//  ✅ HIER ÄNDERN: Felder ergänzen, falls das Backend erweitert wird
//  ❌ NICHT ÄNDERN: Klassenstruktur
//
//  API-FORMAT (GET /api/achievements?menu=erfolge):
//    { "menu": "erfolge",
//      "achievements": [
//        { "id": "erfolge:miner:kohlenoob", "category": "Miner",
//          "name": "Kohlenoob", "goal": 100, "icon": "coal_ore",
//          "sort": 10, "progress": 42, "done": false,
//          "done_at": null, "source": "mod" }, ... ] }
//
//  Der Katalog füllt sich selbstständig: Jede Aufgabe, die irgendeine
//  Mod aus /erfolge meldet, taucht hier auf (Auto-Discovery). Der
//  Fortschritt (progress/done) gehört dem eigenen Gerät.
//    source = "mod"    → aus /erfolge gelesen (Server-Wahrheit)
//    source = "manual" → in der App abgehakt
//    source = null     → noch kein Fortschritt gespeichert
//
//  ÄNDERUNGEN (Erfolge-Update):
//    - NEU: Datei.
// ═══════════════════════════════════════════════════════════════

class Achievement {
  final String id;
  final String category;
  final String name;
  final int goal;

  /// Item-ID ohne Namespace (z.B. "coal_ore") für das lokale Minecraft-Icon.
  final String? icon;

  /// Reihenfolge im Spiel (Seite × 60 + Slot), null = unbekannt.
  final int? sort;

  final int progress;
  final bool done;
  final DateTime? doneAt;
  final String? source;

  const Achievement({
    required this.id,
    required this.category,
    required this.name,
    required this.goal,
    this.icon,
    this.sort,
    this.progress = 0,
    this.done = false,
    this.doneAt,
    this.source,
  });

  factory Achievement.fromJson(Map<String, dynamic> json) {
    final doneAtMs = json['done_at'];
    return Achievement(
      id: json['id']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Sonstiges',
      name: json['name']?.toString() ?? 'Unbekannt',
      goal: (json['goal'] as num?)?.toInt() ?? 0,
      icon: _nonEmpty(json['icon']?.toString()),
      sort: (json['sort'] as num?)?.toInt(),
      progress: (json['progress'] as num?)?.toInt() ?? 0,
      done: json['done'] == true,
      doneAt: doneAtMs is num
          ? DateTime.fromMillisecondsSinceEpoch(doneAtMs.toInt())
          : null,
      source: _nonEmpty(json['source']?.toString()),
    );
  }

  static String? _nonEmpty(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  Achievement copyWith({int? progress, bool? done, String? source}) {
    return Achievement(
      id: id,
      category: category,
      name: name,
      goal: goal,
      icon: icon,
      sort: sort,
      progress: progress ?? this.progress,
      done: done ?? this.done,
      doneAt: doneAt,
      source: source ?? this.source,
    );
  }

  /// 0.0 – 1.0 für den Fortschrittsbalken. Erledigt = immer voll,
  /// auch wenn nur manuell abgehakt (progress dann noch 0).
  double get fraction {
    if (done) return 1.0;
    if (goal <= 0) return 0.0;
    return (progress / goal).clamp(0.0, 1.0);
  }
}

/// Alle Erfolge einer Kategorie (z.B. "Miner").
class AchievementCategory {
  final String name;
  final List<Achievement> items;

  const AchievementCategory({required this.name, required this.items});

  int get total => items.length;
  int get doneCount => items.where((a) => a.done).length;
  double get fraction => total == 0 ? 0.0 : doneCount / total;

  /// Icon der Kategorie = Icon der ersten Aufgabe, die eines hat.
  String? get icon {
    for (final a in items) {
      if (a.icon != null) return a.icon;
    }
    return null;
  }
}

/// Gruppiert die flache Liste nach Kategorie. Kategorien alphabetisch,
/// Aufgaben in Spiel-Reihenfolge (sort), ersatzweise nach Name.
List<AchievementCategory> groupAchievements(List<Achievement> all) {
  final map = <String, List<Achievement>>{};
  for (final a in all) {
    map.putIfAbsent(a.category, () => []).add(a);
  }

  final result = [
    for (final e in map.entries)
      AchievementCategory(
        name: e.key,
        items: [...e.value]..sort(_compareAchievements),
      ),
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  return result;
}

int _compareAchievements(Achievement a, Achievement b) {
  final sa = a.sort;
  final sb = b.sort;
  if (sa != null && sb != null && sa != sb) return sa.compareTo(sb);
  if (sa != null && sb == null) return -1;
  if (sa == null && sb != null) return 1;
  return a.name.toLowerCase().compareTo(b.name.toLowerCase());
}
