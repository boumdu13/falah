#!/bin/bash
set -e

# 1. Créer le service Sunnah & Thème Sombre (lib/sunnah_and_theme.dart)
cat << 'DART' > lib/sunnah_and_theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hijri/hijri_calendar.dart';

class SunnahFastingService {
  static String? getBannerMessage(DateTime now, String lang) {
    final tomorrow = now.add(const Duration(days: 1));
    final hToday = HijriCalendar.fromDate(now);
    final hTomorrow = HijriCalendar.fromDate(tomorrow);

    final isTodayWhite = hToday.hDay == 13 || hToday.hDay == 14 || hToday.hDay == 15;
    final isTodayMonThu = now.weekday == DateTime.monday || now.weekday == DateTime.thursday;

    final isTomWhite = hTomorrow.hDay == 13 || hTomorrow.hDay == 14 || hTomorrow.hDay == 15;
    final isTomMonThu = tomorrow.weekday == DateTime.monday || tomorrow.weekday == DateTime.thursday;

    if (isTodayWhite) {
      return _tr(lang,
          '🌙 اليوم من الأيام البيض (${hToday.hDay} ${hToday.longMonthName}) • يُستحب صيامه',
          '🌙 Aujourd’hui : Jour Blanc (${hToday.hDay} Hijri) • Jeûne Sunnah recommandé',
          '🌙 Today: White Day (${hToday.hDay} Hijri) • Sunnah fasting recommended');
    }
    if (isTodayMonThu) {
      final dayName = now.weekday == DateTime.monday
          ? _tr(lang, 'الإثنين', 'Lundi', 'Monday')
          : _tr(lang, 'الخميس', 'Jeudi', 'Thursday');
      return _tr(lang,
          '🌙 اليوم $dayName • صيام السنة (تُعرض فيه الأعمال)',
          '🌙 Aujourd’hui ($dayName) • Jour de jeûne Sunnah',
          '🌙 Today ($dayName) • Sunnah fasting day');
    }
    if (isTomWhite && now.hour >= 17) {
      return _tr(lang,
          '✨ غداً من الأيام البيض (${hTomorrow.hDay} ${hTomorrow.longMonthName}) • انوِ الصيام',
          '✨ Demain : Jour Blanc (${hTomorrow.hDay} Hijri) • Préparez votre intention de jeûne',
          '✨ Tomorrow: White Day (${hTomorrow.hDay} Hijri) • Prepare your fasting intention');
    }
    if (isTomMonThu && now.hour >= 17) {
      final dayName = tomorrow.weekday == DateTime.monday
          ? _tr(lang, 'الإثنين', 'Lundi', 'Monday')
          : _tr(lang, 'الخميس', 'Jeudi', 'Thursday');
      return _tr(lang,
          '✨ غداً يوم $dayName • يُستحب صيامه سنةً عن النبي ﷺ',
          '✨ Demain ($dayName) • Jeûne Sunnah recommandé',
          '✨ Tomorrow ($dayName) • Sunnah fasting recommended');
    }
    return null;
  }

  static List<Map<String, dynamic>> upcomingReminders(DateTime now, String lang) {
    final results = <Map<String, dynamic>>[];
    for (int d = 0; d < 14; d++) {
      final targetDay = DateTime(now.year, now.month, now.day).add(Duration(days: d));
      final remindAt = targetDay.subtract(const Duration(hours: 3, minutes: 30)); // 20:30 la veille
      if (!remindAt.isAfter(now)) continue;

      final h = HijriCalendar.fromDate(targetDay);
      final isWhite = h.hDay == 13 || h.hDay == 14 || h.hDay == 15;
      final isMonThu = targetDay.weekday == DateTime.monday || targetDay.weekday == DateTime.thursday;

      if (isWhite || isMonThu) {
        final title = _tr(lang, 'فلاح • تذكير صيام السنة', 'Falah • Rappel Jeûne Sunnah', 'Falah • Sunnah Fasting');
        final body = isWhite
            ? _tr(lang, 'غداً من الأيام البيض (${h.hDay} ${h.longMonthName}) • لا تنسَ نية الصيام',
                  'Demain est un Jour Blanc (${h.hDay} Hijri) • N’oubliez pas l’intention de jeûne',
                  'Tomorrow is a White Day (${h.hDay} Hijri) • Remember your fasting intention')
            : _tr(lang,
                  targetDay.weekday == DateTime.monday
                      ? 'غداً الإثنين • صيام السنة المستحب'
                      : 'غداً الخميس • صيام السنة المستحب',
                  targetDay.weekday == DateTime.monday
                      ? 'Demain Lundi • Jeûne Sunnah recommandé'
                      : 'Demain Jeudi • Jeûne Sunnah recommandé',
                  targetDay.weekday == DateTime.monday
                      ? 'Tomorrow is Monday • Sunnah fasting recommended'
                      : 'Tomorrow is Thursday • Sunnah fasting recommended');
        results.add({
          'id': 800 + d,
          'when': remindAt,
          'title': title,
          'body': body,
        });
      }
    }
    return results;
  }

  static String _tr(String lang, String ar, String fr, String en) {
    if (lang == 'ar') return ar;
    if (lang == 'en') return en;
    return fr;
  }
}

class SunnahFastingPill extends StatelessWidget {
  final DateTime now;
  final String lang;
  final bool isDark;

  const SunnahFastingPill({
    super.key,
    required this.now,
    required this.lang,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final msg = SunnahFastingService.getBannerMessage(now, lang);
    if (msg == null) return const SizedBox.shrink();

    final isAr = lang == 'ar';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(18, 2, 18, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF162E29).withValues(alpha: 0.92)
            : const Color(0xFF1F5C4D).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFC99B3B).withValues(alpha: 0.55),
          width: 1,
        ),
      ),
      child: Text(
        msg,
        textAlign: TextAlign.center,
        style: isAr
            ? GoogleFonts.reemKufi(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: isDark ? const Color(0xFFF3D58D) : const Color(0xFF1F4E42),
              )
            : TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isDark ? const Color(0xFFF3D58D) : const Color(0xFF1F4E42),
              ),
      ),
    );
  }
}
DART

# 2. Mettre à jour lib/main.dart (Mode Sombre + Rappels Jeûne Sunnah + Export Widget)
python3 - << 'PY'
with open("lib/main.dart", "r") as f:
    code = f.read()

if "import 'sunnah_and_theme.dart';" not in code:
    code = "import 'sunnah_and_theme.dart';\n" + code

# Ajouter _isDark et _sunnahFasting dans _FalahAppState ou FalahHomeScreen
if "bool _isDark = false;" not in code:
    code = code.replace(
        "bool _iqamaEnabled = true;",
        "bool _iqamaEnabled = true;\nbool _isDark = false;\nbool _sunnahFasting = true;",
        1
    )

# Charger/sauvegarder dark_mode et sunnah_fasting
if "p.getBool('dark_mode')" not in code:
    code = code.replace(
        "_loadPrayerMuezzins();",
        "_loadPrayerMuezzins();\n_loadThemeAndSunnah();",
        1
    )

    helper_block = """Future<void> _loadThemeAndSunnah() async {
  final p = await SharedPreferences.getInstance();
  if (!mounted) return;
  setState(() {
    _isDark = p.getBool('dark_mode') ?? false;
    _sunnahFasting = p.getBool('sunnah_fasting') ?? true;
  });
}

Future<void> _toggleDarkMode() async {
  HapticFeedback.selectionClick();
  final next = !_isDark;
  setState(() => _isDark = next);
  final p = await SharedPreferences.getInstance();
  await p.setBool('dark_mode', next);
}

"""
    code = code.replace("void _recalc() {", helper_block + "void _recalc() {", 1)

# Programmer les notifications de jeûne Sunnah dans _scheduleAll()
sunnah_sched = """if (_sunnahFasting) {
  for (final r in SunnahFastingService.upcomingReminders(now, widget.lang)) {
    await NotificationService.schedule(
      id: r['id'] as int,
      title: r['title'] as String,
      body: r['body'] as String,
      when: r['when'] as DateTime,
      mode: PrayerAlertMode.beep,
      muezzinId: _muezzin,
    );
  }
}
"""
if "SunnahFastingService.upcomingReminders" not in code:
    code = code.replace(
        "Future<void> _test5s() async {",
        "}\n" + sunnah_sched + "\nvoid _noopSunnahAnchor() {\n}\nFuture<void> _test5s() async {",
        1
    )
    # Nettoyer l'accolade si nécessaire : insérer proprement avant la fermeture de _scheduleAll
    code = code.replace(
        "}\n" + sunnah_sched + "\nvoid _noopSunnahAnchor() {\n}",
        sunnah_sched + "}"
    )

# Adapter la couleur de fond du Scaffold principal au mode sombre
code = code.replace(
    "return Scaffold(\nfloatingActionButton:",
    "return Scaffold(\nbackgroundColor: _isDark ? const Color(0xFF0B1614) : const Color(0xFFF6F1E7),\nfloatingActionButton:",
    1
)

# Ajouter SunnahFastingPill juste au-dessus de AfterAdhanDouaaBanner
if "SunnahFastingPill(" not in code:
    code = code.replace(
        "AfterAdhanDouaaBanner(",
        "SunnahFastingPill(now: now, lang: lang, isDark: _isDark),\nAfterAdhanDouaaBanner(",
        1
    )

# Ajouter un bouton lune/soleil dans la barre supérieure (à côté du bouton settings)
if "Icons.dark_mode_rounded" not in code:
    code = code.replace(
        "Icon(Icons.settings_rounded",
        "Icon(_isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded",
        1
    )
    # Si on préfère garder settings ET ajouter le bouton lune/soleil juste avant :
    code = code.replace(
        "Icon(_isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded",
        "Icon(Icons.settings_rounded",
        1
    )
    code = code.replace(
        "icon: const Icon(Icons.settings_rounded",
        "icon: Icon(_isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, color: const Color(0xFFC99B3B)),\nonPressed: _toggleDarkMode,\n),\nIconButton(\nicon: const Icon(Icons.settings_rounded",
        1
    )

# Adapter les cartes de prière au mode sombre
code = code.replace(
    "color: isNext\n? Colors.white\n: Colors.white.withValues(alpha: 0.55),",
    "color: _isDark\n? (isNext ? const Color(0xFF152925) : const Color(0xFF10201D))\n: (isNext ? Colors.white : Colors.white.withValues(alpha: 0.55)),",
    1
)
code = code.replace(

"style: const TextStyle(\nfontSize: 17,\nfontWeight: FontWeight.w600)),",
"style: TextStyle(\nfontSize: 17,\nfontWeight: FontWeight.w600,\ncolor: _isDark ? Colors.white : const Color(0xFF1E1B16))),",
1
)
code = code.replace(
"Text(_fmt(e.value),\nstyle: const TextStyle(\nfontSize: 17,\nfontWeight: FontWeight.w700)),",
"Text(_fmt(e.value),\nstyle: TextStyle(\nfontSize: 17,\nfontWeight: FontWeight.w700,\ncolor: _isDark ? const Color(0xFFF3D58D) : const Color(0xFF1E1B16))),",
1
)

Ajouter le switch Jeûne Sunnah dans les réglages juste avant Iqama

sunnah_switch = """Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Expanded(
child: Text(
lang == 'ar'
? 'صيام السنة (الإثنين والخميس والأيام البيض)'
: (lang == 'en'
? 'Sunnah Fasting (Mon, Thu & White Days)'
: 'Jeûne Sunnah (Lundi, Jeudi & Jours blancs)'),
style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
),
),
Switch(
value: _sunnahFasting,
activeTrackColor: const Color(0xFFC99B3B),
onChanged: (v) async {
setState(() => _sunnahFasting = v);
setModal(() {});
final p = await SharedPreferences.getInstance();
await p.setBool('sunnah_fasting', v);
await _scheduleAll();
},
),
],
),
const SizedBox(height: 8),
"""
if "_sunnahFasting," not in code:
code = code.replace(
"activeTrackColor: const Color(0xFFC99B3B),\nonChanged: (v) async {\nsetState(() => _iqamaEnabled = v);",
"activeTrackColor: const Color(0xFFC99B3B),\nonChanged: (v) async {\nsetState(() => _iqamaEnabled = v);",
1
)
# Insérer le switch juste avant le Row contenant _iqamaEnabled
idx_iq = code.find("value: _iqamaEnabled,")
if idx_iq != -1:
row_start = code.rfind("Row(", 0, idx_iq)
if row_start != -1:
code = code[:row_start] + sunnah_switch + code[row_start:]
with open("lib/main.dart", "w") as f:
f.write(code)
print("✅ Mode Sombre + Rappels Jeûne Sunnah intégrés dans lib/main.dart")
PY

3. Créer le Widget iOS écran d'accueil & écran verrouillé (ios/FalahHomeWidget)

mkdir -p ios/FalahHomeWidget
cat << 'SWIFT' > ios/FalahHomeWidget/FalahHomeWidget.swift
import WidgetKit
import SwiftUI
struct FalahPrayerEntry: TimelineEntry {
let date: Date
let nextName: String
let nextTime: String
let city: String
let hijri: String
let fajr: String
let dhuhr: String
let asr: String
let maghrib: String
let isha: String
}
struct FalahProvider: TimelineProvider {
private let suite = UserDefaults(suiteName: "group.com.falah.shared") ?? .standard
func placeholder(in context: Context) -> FalahPrayerEntry {
FalahPrayerEntry(
date: Date(),
nextName: "العشاء",
nextTime: "19:27",
city: "تلمسان",
hijri: "١٩ رجب ١٤٤٨",
fajr: "06:41",
dhuhr: "13:09",
asr: "15:44",
maghrib: "18:05",
isha: "19:27"
)
}
func getSnapshot(in context: Context, completion: @escaping (FalahPrayerEntry) -> Void) {
completion(loadEntry())
}
func getTimeline(in context: Context, completion: @escaping (Timeline) -> Void) {
let entry = loadEntry()
let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
}
private func loadEntry() -> FalahPrayerEntry {
FalahPrayerEntry(
date: Date(),
nextName: suite.string(forKey: "next_prayer_name") ?? "العشاء",
nextTime: suite.string(forKey: "next_prayer_time") ?? "19:27",
city: suite.string(forKey: "city_name") ?? "تلمسان",
hijri: suite.string(forKey: "hijri_date") ?? "١٩ رجب ١٤٤٨",
fajr: suite.string(forKey: "fajr_time") ?? "06:41",
dhuhr: suite.string(forKey: "dhuhr_time") ?? "13:09",
asr: suite.string(forKey: "asr_time") ?? "15:44",
maghrib: suite.string(forKey: "maghrib_time") ?? "18:05",
isha: suite.string(forKey: "isha_time") ?? "19:27"
)
}
}
struct FalahHomeWidgetEntryView: View {
@Environment(.widgetFamily) var family
var entry: FalahProvider.Entry
var body: some View {
switch family {
case .accessoryRectangular:
VStack(alignment: .leading, spacing: 2) {
Text("فلاح • (entry.city)")
.font(.caption2)
.bold()
Text("(entry.nextName)  (entry.nextTime)")
.font(.headline)
Text(entry.hijri)
.font(.caption2)
.foregroundStyle(.secondary)
}
case .accessoryInline:
Text("🕌 (entry.nextName) (entry.nextTime)")
default:
VStack(spacing: 8) {
HStack {
Text(entry.city)
.font(.caption.bold())
.foregroundColor(Color(red: 0.79, green: 0.61, blue: 0.23))
Spacer()
Text(entry.hijri)
.font(.caption2)
.foregroundColor(.white.opacity(0.75))
}
HStack {
VStack(alignment: .leading) {
Text(entry.nextName)
.font(.title3.bold())
.foregroundColor(.white)
Text(entry.nextTime)
.font(.title2.bold())
.foregroundColor(Color(red: 0.95, green: 0.84, blue: 0.55))
}
Spacer()
Image(systemName: "moon.stars.fill")
.font(.title2)
.foregroundColor(Color(red: 0.79, green: 0.61, blue: 0.23))
}
if family != .systemSmall {
Divider().background(Color.white.opacity(0.2))
HStack {
prayerCol("الفجر", entry.fajr)
Spacer()
prayerCol("الظهر", entry.dhuhr)
Spacer()
prayerCol("العصر", entry.asr)
Spacer()
prayerCol("المغرب", entry.maghrib)
Spacer()
prayerCol("العشاء", entry.isha)
}
}
}
.padding(12)
.containerBackground(Color(red: 0.05, green: 0.11, blue: 0.10), for: .widget)
}
}
private func prayerCol(_ name: String, _ time: String) -> some View {
VStack(spacing: 2) {
Text(name).font(.caption2).foregroundColor(.white.opacity(0.75))
Text(time).font(.caption2.bold()).foregroundColor(.white)
}
}
}
@main
struct FalahHomeWidget: Widget {
let kind: String = "FalahHomeWidget"
var body: some WidgetConfiguration {
StaticConfiguration(kind: kind, provider: FalahProvider()) { entry in
FalahHomeWidgetEntryView(entry: entry)
}
.configurationDisplayName("فلاح • مواقيت الصلاة")
.description("عرض الصلاة القادمة ومواقيت اليوم على الشاشة الرئيسية وشاشة القفل.")
.supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
}
}
SWIFT
rm -f install_dark_sunnah_widget.sh
git add -A && git commit -m "feat: add Dark Mode toggle, Sunnah fasting reminders (Mon/Thu & White Days), and iOS WidgetKit extension" && git push
flutter run --release -d 00008110-001628981A88201E
