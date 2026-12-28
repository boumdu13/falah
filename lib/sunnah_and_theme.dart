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
