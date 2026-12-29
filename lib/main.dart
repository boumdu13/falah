import 'adhkar_view.dart';
import 'sunnah_and_theme.dart';
import 'after_adhan_douaa.dart';
import 'tasbih_view.dart';
import 'qibla_haptic_service.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_qiblah/flutter_qiblah.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class LandmarkInfo {
  final String title;
  final String imageUrl;
  const LandmarkInfo({required this.title, required this.imageUrl});
}

class CityLandmarkService {
  static final Map<String, List<LandmarkInfo>> _cache = {};

  static const List<String> _mosqueKeywords = [
    'mosquée',
    'mosque',
    'masjid',
    'جامع',
    'مسجد',
  ];

  static bool _isMosqueTitle(String title) {
    final lower = title.toLowerCase();
    return _mosqueKeywords.any((kw) => lower.contains(kw));
  }

  static Future<List<LandmarkInfo>> fetchMosquesForLocation({
    required double lat,
    required double lon,
    required String city,
    required String lang,
  }) async {
    final key = '${lat.toStringAsFixed(2)}_${lon.toStringAsFixed(2)}_$lang';
    if (_cache.containsKey(key)) return _cache[key]!;

    final wikiLangs = <String>[
      if (lang == 'ar') 'ar' else if (lang == 'en') 'en' else 'fr',
      if (lang != 'fr') 'fr',
      if (lang != 'en') 'en',
    ];

    final results = <LandmarkInfo>[];
    final seenUrls = <String>{};
    final seenTitles = <String>{};

    void addUnique(LandmarkInfo item) {
      if (results.length >= 10) return;
      final normTitle = item.title.toLowerCase().trim();
      if (seenUrls.contains(item.imageUrl) || seenTitles.contains(normTitle)) {
        return;
      }
      seenUrls.add(item.imageUrl);
      seenTitles.add(normTitle);
      results.add(item);
    }

    for (final wLang in wikiLangs) {
      if (results.length >= 10) break;
      final found = await _geoSearchMosques(
        lat: lat,
        lon: lon,
        radiusMeters: 10000,
        wikiLang: wLang,
      );
      for (final item in found) {
        addUnique(item);
      }
    }

    final cleanCity = city.trim();
    if (cleanCity.isNotEmpty && results.length < 10) {
      for (final wLang in wikiLangs) {
        if (results.length >= 10) break;
        final query = wLang == 'ar'
            ? 'جامع $cleanCity'
            : (wLang == 'en' ? 'Mosque $cleanCity' : 'Mosquée $cleanCity');
        final found = await _queryMosquesWiki(query, cleanCity, wLang);
        for (final item in found) {
          addUnique(item);
        }
      }
    }

    _cache[key] = results;
    return results;
  }

  static Future<List<LandmarkInfo>> _geoSearchMosques({
    required double lat,
    required double lon,
    required int radiusMeters,
    required String wikiLang,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final uri = Uri.https('$wikiLang.wikipedia.org', '/w/api.php', {
        'action': 'query',
        'generator': 'geosearch',
        'ggscoord': '$lat|$lon',
        'ggsradius': '$radiusMeters',
        'ggslimit': '50',
        'prop': 'pageimages',
        'piprop': 'thumbnail',
        'pithumbsize': '400',
        'format': 'json',
      });
      final req = await client.getUrl(uri);
      req.headers.set('User-Agent', 'FalahPrayerApp/1.0');
      final resp = await req.close().timeout(const Duration(seconds: 5));
      if (resp.statusCode != 200) return const [];
      final body = await resp.transform(utf8.decoder).join();
      final jsonMap = jsonDecode(body) as Map<String, dynamic>;
      final pages = (jsonMap['query'] as Map<String, dynamic>?)?['pages']
          as Map<String, dynamic>?;
      if (pages == null || pages.isEmpty) return const [];

      final items = pages.values.cast<Map<String, dynamic>>().toList()
        ..sort((a, b) =>
            ((a['index'] as int?) ?? 99).compareTo((b['index'] as int?) ?? 99));

      final list = <LandmarkInfo>[];
      for (final page in items) {
        final title = (page['title'] as String?) ?? '';
        final thumb =
            (page['thumbnail'] as Map<String, dynamic>?)?['source'] as String?;
        if (thumb == null || !thumb.startsWith('http')) continue;
        final tLower = thumb.toLowerCase();
        if (tLower.endsWith('.svg') || tLower.contains('.svg/') || tLower.contains('map') || tLower.contains('flag') || tLower.contains('logo') || tLower.contains('blason')) continue;
        if (_isMosqueTitle(title)) {
          list.add(LandmarkInfo(title: title, imageUrl: thumb));
        }
      }
      return list;
    } catch (_) {
      return const [];
    } finally {
      client.close(force: true);
    }
  }

  static Future<List<LandmarkInfo>> _queryMosquesWiki(
    String query,
    String city,
    String wikiLang,
  ) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final uri = Uri.https('$wikiLang.wikipedia.org', '/w/api.php', {
        'gsrsearch': query,
        'gsrlimit': '15',
      });
      final req = await client.getUrl(uri);
      req.headers.set('User-Agent', 'FalahPrayerApp/1.0');
      final resp = await req.close().timeout(const Duration(seconds: 5));
      if (resp.statusCode != 200) return const [];
      final body = await resp.transform(utf8.decoder).join();
      final jsonMap = jsonDecode(body) as Map<String, dynamic>;
      final pages = (jsonMap['query'] as Map<String, dynamic>?)?['pages']
          as Map<String, dynamic>?;
      if (pages == null || pages.isEmpty) return const [];

      final cityLower = city.toLowerCase();
      final list = <LandmarkInfo>[];
      for (final raw in pages.values) {
        final page = raw as Map<String, dynamic>;
        final title = (page['title'] as String?) ?? '';
        final thumb =
            (page['thumbnail'] as Map<String, dynamic>?)?['source'] as String?;
        if (thumb == null || !thumb.startsWith('http')) continue;
        final tLower = thumb.toLowerCase();
        if (tLower.endsWith('.svg') || tLower.contains('.svg/') || tLower.contains('map') || tLower.contains('flag') || tLower.contains('logo') || tLower.contains('blason')) continue;
        if (_isMosqueTitle(title) && title.toLowerCase().contains(cityLower)) {
          list.add(LandmarkInfo(title: title, imageUrl: thumb));
        }
      }
      return list;
    } catch (_) {
      return const [];
    } finally {
      client.close(force: true);
    }
  }
}

class QuranEntry {
  final String ar;
  final String fr;
  final String en;
  final String refAr;
  final String refFr;
  final String refEn;

  const QuranEntry({
    required this.ar,
    required this.fr,
    required this.en,
    required this.refAr,
    required this.refFr,
    required this.refEn,
  });
}

class QuranContextService {
  static const List<QuranEntry> prayerAndShortSurahs = [
    QuranEntry(
      ar: '﴿ إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا ﴾',
      fr: '« La Salat demeure, pour les croyants, une prescription à des temps déterminés. »',
      en: '“Indeed, prayer has been decreed upon the believers a decree of specified times.”',
      refAr: 'سورة النساء • الآية ١٠٣',
      refFr: 'Sourate An-Nisa • 4:103',
      refEn: 'Surah An-Nisa • 4:103',
    ),
    QuranEntry(
      ar: '﴿ حَافِظُوا عَلَى الصَّلَوَاتِ وَالصَّلَاةِ الْوُسْطَىٰ وَقُومُوا لِلَّهِ قَانِتِينَ ﴾',
      fr: '« Soyez assidus aux Salats et surtout la Salat médiane ; et tenez-vous debout devant Allah, avec humilité. »',
      en: '“Maintain with care the obligatory prayers and the middle prayer, and stand before Allah devoutly obedient.”',
      refAr: 'سورة البقرة • الآية ٢٣٨',
      refFr: 'Sourate Al-Baqarah • 2:238',
      refEn: 'Surah Al-Baqarah • 2:238',
    ),
    QuranEntry(
      ar: '﴿ وَأَقِمِ الصَّلَاةَ لِذِكْرِي ﴾',
      fr: '« Et accomplis la Salat pour te souvenir de Moi. »',
      en: '“And establish prayer for My remembrance.”',
      refAr: 'سورة طه • الآية ١٤',
      refFr: 'Sourate Ta-Ha • 20:14',
      refEn: 'Surah Ta-Ha • 20:14',
    ),
    QuranEntry(
      ar: '﴿ قَدْ أَفْلَحَ الْمُؤْمِنُونَ ۝ الَّذِينَ هُمْ فِي صَلَاتِهِمْ خَاشِعُونَ ﴾',
      fr: '« Bienheureux sont certes les croyants, ceux qui sont humbles dans leur Salat. »',
      en: '“Certainly will the believers have succeeded: they who are during their prayer humbly submissive.”',
      refAr: 'سورة المؤمنون • ١-٢',
      refFr: 'Sourate Al-Mu’minun • 23:1-2',
      refEn: 'Surah Al-Mu’minun • 23:1-2',
    ),
    QuranEntry(
      ar: '﴿ وَاسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ ۚ وَإِنَّهَا لَكَبِيرَةٌ إِلَّا عَلَى الْخَاشِعِينَ ﴾',
      fr: '« Et cherchez secours dans l’endurance et la Salat : certes, la Salat est une lourde obligation, sauf pour les humbles. »',
      en: '“And seek help through patience and prayer, and indeed, it is difficult except for the humbly submissive.”',
      refAr: 'سورة البقرة • الآية ٤٥',
      refFr: 'Sourate Al-Baqarah • 2:45',
      refEn: 'Surah Al-Baqarah • 2:45',
    ),
    QuranEntry(
      ar: '﴿ وَالْعَصْرِ ۝ إِنَّ الْإِنسَانَ لَفِي خُسْرٍ ۝ إِلَّا الَّذِينَ آمَنُوا وَعَمِلُوا الصَّالِحَاتِ وَتَوَاصَوْا بِالْحَقِّ وَتَوَاصَوْا بِالصَّبْرِ ﴾',
      fr: '« Par le Temps ! L’homme est certes en perdition, sauf ceux qui croient et accomplissent les bonnes œuvres, s’enjoignent mutuellement la vérité et s’enjoignent mutuellement l’endurance. »',
      en: '“By time, indeed mankind is in loss, except for those who have believed and done righteous deeds and advised each other to truth and patience.”',
      refAr: 'سورة العصر • كاملة',
      refFr: 'Sourate Al-‘Asr • 103:1-3',
      refEn: 'Surah Al-‘Asr • 103:1-3',

),
QuranEntry(
ar: '﴿ قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ ﴾',
fr: '« Dis : Il est Allah, Unique. Allah, Le Seul à être imploré pour ce que nous désirons. Il n’a jamais engendré, n’a pas été engendré non plus. Et nul n’est égal à Lui. »',
en: '“Say, He is Allah, Who is One, Allah, the Eternal Refuge. He neither begets nor is born, nor is there to Him any equivalent.”',
refAr: 'سورة الإخلاص • كاملة',
refFr: 'Sourate Al-Ikhlas • 112:1-4',
refEn: 'Surah Al-Ikhlas • 112:1-4',
),
QuranEntry(
ar: '﴿ فَسَبِّحْ بِحَمْدِ رَبِّكَ قَبْلَ طُلُوعِ الشَّمْسِ وَقَبْلَ غُرُوبِهَا ۖ وَمِنْ آنَاءِ اللَّيْلِ فَسَبِّحْ وَأَطْرَافَ النَّهَارِ لَعَلَّكَ تَرْضَىٰ ﴾',
fr: '« Célèbre donc la louange de ton Seigneur avant le lever du soleil, avant son coucher, et durant la nuit et aux extrémités du jour, afin d’être satisfait. »',
en: '“Exalt Allah with praise of your Lord before the rising of the sun and before its setting; and during periods of the night and ends of the day, that you may be satisfied.”',
refAr: 'سورة طه • الآية ١٣٠',
refFr: 'Sourate Ta-Ha • 20:130',
refEn: 'Surah Ta-Ha • 20:130',
),
];
static QuranEntry select({
required HijriCalendar hijri,
required DateTime now,
required Prayer nextPrayer,
required int manualOffset,
}) {
if (manualOffset % 3 == 0) {
if (hijri.hMonth == 9) {
if (hijri.hDay >= 21) {
return const QuranEntry(
ar: '﴿ إِنَّا أَنزَلْنَاهُ فِي لَيْلَةِ الْقَدْرِ ۝ وَمَا أَدْرَاكَ مَا لَيْلَةُ الْقَدْرِ ۝ لَيْلَةُ الْقَدْرِ خَيْرٌ مِّنْ أَلْفِ شَهْرٍ ﴾',
fr: '« Nous l’avons certes fait descendre pendant la Nuit d’Al-Qadr. La Nuit d’Al-Qadr est meilleure que mille mois. »',
en: '“Indeed, We sent the Qur’an down during the Night of Decree. The Night of Decree is better than a thousand months.”',
refAr: 'سورة القدر • ليالي العشر الأواخر من رمضان',
refFr: 'Sourate Al-Qadr • Dernières nuits de Ramadan',
refEn: 'Surah Al-Qadr • Last 10 nights of Ramadan',
);
}
return const QuranEntry(
ar: '﴿ شَهْرُ رَمَضَانَ الَّذِي أُنزِلَ فِيهِ الْقُرْآنُ هُدًى لِّلنَّاسِ وَبَيِّنَاتٍ مِّنَ الْهُدَىٰ وَالْفُرْقَانِ ﴾',
fr: '« Le mois de Ramadan au cours duquel le Coran a été descendu comme guide pour les gens. »',
en: '“The month of Ramadan in which was revealed the Qur’an, a guidance for the people.”',
refAr: 'سورة البقرة • ١٨٥ (شهر رمضان)',
refFr: 'Sourate Al-Baqarah • 2:185 (Ramadan)',
refEn: 'Surah Al-Baqarah • 2:185 (Ramadan)',
);
}
if (hijri.hMonth == 12 && hijri.hDay <= 10) {
return const QuranEntry(
ar: '﴿ إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ ۝ فَصَلِّ لِرَبِّكَ وَانْحَرْ ۝ إِنَّ شَانِئَكَ هُوَ الْأَبْتَرُ ﴾',
fr: '« Nous t’avons certes accordé l’Abondance. Accomplis la Salat pour ton Seigneur et sacrifie. »',
en: '“Indeed, We have granted you Al-Kawthar. So pray to your Lord and sacrifice.”',
refAr: 'سورة الكوثر • عشر ذي الحجة',
refFr: 'Sourate Al-Kawthar • 10 jours de Dhul Hijjah',
refEn: 'Surah Al-Kawthar • 10 days of Dhul Hijjah',
);
}
if (hijri.hMonth == 1 && (hijri.hDay == 9 || hijri.hDay == 10)) {
return const QuranEntry(
ar: '﴿ قَالَ كَلَّا ۖ إِنَّ مَعِيَ رَبِّي سَيَهْدِينِ ﴾',
fr: '« Moïse dit : Jamais ! Car j’ai avec moi mon Seigneur qui va me guider. »',
en: '“Moses said: No! Indeed, with me is my Lord; He will guide me.”',
refAr: 'سورة الشعراء • ٦٢ (يوم عاشوراء)',
refFr: 'Sourate Ash-Shu‘ara • 26:62 (Achoura)',
refEn: 'Surah Ash-Shu‘ara • 26:62 (Ashura)',
);
}
if (now.weekday == DateTime.friday && now.hour >= 6 && now.hour <= 15) {
return const QuranEntry(
ar: '﴿ يَا أَيُّهَا الَّذِينَ آمَنُوا إِذَا نُودِيَ لِلصَّلَاةِ مِن يَوْمِ الْجُمُعَةِ فَاسْعَوْا إِلَىٰ ذِكْرِ اللَّهِ وَذَرُوا الْبَيْعَ ﴾',
fr: '« Ô vous qui avez cru ! Quand on appelle à la Salat du jour du Vendredi, accourez à l’invocation d’Allah et laissez tout négoce. »',
en: '“O you who have believed, when the adhan is called for the prayer on the day of Jumu‘ah, then proceed to the remembrance of Allah.”',
refAr: 'سورة الجمعة • الآية ٩ (يوم الجمعة)',
refFr: 'Sourate Al-Jumu‘ah • 62:9 (Vendredi)',
refEn: 'Surah Al-Jumu‘ah • 62:9 (Friday)',
);
}
if (nextPrayer == Prayer.fajr || nextPrayer == Prayer.sunrise) {
return const QuranEntry(
ar: '﴿ أَقِمِ الصَّلَاةَ لِدُلُوكِ الشَّمْسِ إِلَىٰ غَسَقِ اللَّيْلِ وَقُرْآنَ الْفَجْرِ ۖ إِنَّ قُرْآنَ الْفَجْرِ كَانَ مَشْهُودًا ﴾',
fr: '« Accomplis la Salat au déclin du soleil jusqu’à l’obscurité de la nuit, et aussi la Lecture de l’aube, car la Lecture de l’aube a des témoins. »',
en: '“Establish prayer at the decline of the sun until the darkness of the night and the Qur’an of dawn. Indeed, the recitation of dawn is ever witnessed.”',
refAr: 'سورة الإسراء • الآية ٧٨ (صلاة الفجر)',
refFr: 'Sourate Al-Isra • 17:78 (Fajr)',
refEn: 'Surah Al-Isra • 17:78 (Fajr)',
);
}
}
final idx =
(now.hour + now.day + manualOffset) % prayerAndShortSurahs.length;
return prayerAndShortSurahs[idx];
}
}
enum PrayerAlertMode { adhan, beep, mute }
void main() async {
WidgetsFlutterBinding.ensureInitialized();
tz.initializeTimeZones(); try { final h = DateTime.now().timeZoneOffset.inHours; tz.setLocalLocation(tz.getLocation(h == 1 ? "Africa/Algiers" : h == 2 ? "Africa/Cairo" : h == 3 ? "Asia/Riyadh" : "UTC")); } catch (_) {}
await NotificationService.init();
final prefs = await SharedPreferences.getInstance();
runApp(FalahApp(
initialLang: prefs.getString('app_lang') ?? 'ar',
initialScale: prefs.getDouble('text_scale') ?? 1.0,
));
}
class NotificationService {
static final FlutterLocalNotificationsPlugin _plugin =
FlutterLocalNotificationsPlugin();
static Future<void> init() async {
const ios = DarwinInitializationSettings(
requestAlertPermission: true,
requestBadgePermission: true,
requestSoundPermission: true,
defaultPresentAlert: true,
defaultPresentSound: true,
defaultPresentBanner: true,
);
await _plugin.initialize(
settings: const InitializationSettings(
iOS: ios,
android: AndroidInitializationSettings('@mipmap/ic_launcher'),
),
);
await _plugin
.resolvePlatformSpecificImplementation<
IOSFlutterLocalNotificationsPlugin>()
?.requestPermissions(alert: true, badge: true, sound: true);
}
static Future<void> schedule({
required int id,
required String title,
required String body,
required DateTime when,
required PrayerAlertMode mode,
required String muezzinId,
}) async {
if (mode == PrayerAlertMode.mute || when.isBefore(DateTime.now())) return;
final soundFile =
mode == PrayerAlertMode.adhan ? 'falah_$muezzinId.caf' : null;
await _plugin.zonedSchedule(
id: id,
title: title,
body: body,
scheduledDate: tz.TZDateTime.from(when, tz.local),
notificationDetails: NotificationDetails(
iOS: DarwinNotificationDetails(
presentAlert: true,
presentBanner: true,
presentSound: mode != PrayerAlertMode.mute,
interruptionLevel: InterruptionLevel.timeSensitive,
sound: soundFile,
),
android: AndroidNotificationDetails(
'falah$muezzinId',
'Falah Adhan',
importance: Importance.max,
priority: Priority.high,
playSound: true,
enableVibration: true,
),
),
androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
);
}
static Future<void> cancelAll() => _plugin.cancelAll();
}
class AppStrings {
static const Map<String, Map<String, String>> values = {
'ar': {
'appName': 'فلاح',
'calcMethod': 'وزارة الشؤون الدينية والأوقاف، الجزائر',
'toKaaba': 'كم إلى الكعبة',
'aboveSea': 'م فوق سطح البحر',
'turnLeft': 'استدر قليلاً إلى اليسار',
'turnRight': 'استدر قليلاً إلى اليمين',
'facingQibla': 'مواجه للقبلة',
'fajr': 'الفجر',
'sunrise': 'الشروق',
'dhuhr': 'الظهر',
'asr': 'العصر',
'maghrib': 'المغرب',
'isha': 'العشاء',
'defaultCity': 'تلمسان',
'settings': 'الإعدادات',
'calcSection': 'طريقة حساب المواقيت',
'methodAuto': 'تلقائي حسب الموقع (GPS)',
'methodAlgeria': 'وزارة الشؤون الدينية والأوقاف (الجزائر)',
'methodMwl': 'رابطة العالم الإسلامي (MWL)',
'modeAdhan': 'الأذان',
'makkah': 'مكة المكرمة',
'madinah': 'المدينة المنورة',
'aqsa': 'المسجد الأقصى',
'algeria': 'الجزائر (الجزائر العاصمة)',
'mezghena': 'أذان مزغنة (الجزائر)',
'boulaidi': 'الشيخ البولعيدي (1966)',
'algerie2': 'الجزائر 2',
'algerie3': 'الجزائر 3',
'reunion': 'جزيرة لا ريونيون',
'omarhisham': 'عمر هشام العربي',
'alimala': 'علي ملا (الحرم المكي)',
'alimala': 'علي ملا (الحرم المكي)',
'alimala': 'علي ملا (الحرم المكي)',
'alimala': 'علي ملا (الحرم المكي)',
'iqama': 'الإقامة',
'testLock': 'اختبار الأذان (5 ثوانٍ)',
'testLockHint': 'اقفل شاشة الآيفون الآن: سيؤذن بعد 5 ثوانٍ',
'now': 'الوقت الحالي',
'nextIn': 'المتبقي للصلاة القادمة',
'extraTimes': 'أوقات إضافية',
'duha': 'الضحى',
'midnight': 'منتصف الليل',
'lastThird': 'الثلث الأخير من الليل',
},
'fr': {
'appName': 'Falah',
'calcMethod': 'Ministère des Affaires religieuses et des Wakfs, Algérie',
'toKaaba': 'km vers la Kaaba',
'aboveSea': 'm au-dessus de la mer',
'turnLeft': 'Tournez légèrement à gauche',
'turnRight': 'Tournez légèrement à droite',
'facingQibla': 'Face à la Qibla',
'fajr': 'Fajr',
'sunrise': 'Lever du soleil',
'dhuhr': 'Dhuhr',
'asr': 'Asr',
'maghrib': 'Maghrib',
'isha': 'Isha',
'defaultCity': 'Tlemcen',
'settings': 'Réglages',
'calcSection': 'Calcul des horaires',
'methodAuto': 'Automatique selon la position GPS',
'methodAlgeria': 'Ministère des Affaires religieuses (Algérie)',
'methodMwl': 'Ligue Islamique Mondiale (MWL)',
'modeAdhan': 'Muezzin & Adhan',
'makkah': 'La Mecque',
'madinah': 'Médine',
'aqsa': 'Al-Aqsa',
'algeria': 'Algeria (Algiers)',
'mezghena': 'Mezghena Adhan (Algiers)',
'boulaidi': 'Sheikh El Boulaidi (1966)',
'algerie2': 'Algeria 2',
'algerie3': 'Algeria 3',
'reunion': 'La Réunion',
'omarhisham': 'Omar Hisham Al Arabi',
'alimala': 'Ali Mulla (Makkah)',
'alimala': 'Ali Mulla (Makkah)',
'alimala': 'Ali Mulla (Makkah)',
'alimala': 'Ali Mulla (Makkah)',
'iqama': 'Iqama',
'testLock': 'Tester Adhan (5s)',
'testLockHint': 'Verrouillez l’iPhone maintenant : Adhan dans 5s',
'now': 'Heure actuelle',
'nextIn': 'Prochaine prière dans',
'extraTimes': 'Horaires supplémentaires',
'duha': 'Duha',
'midnight': 'Minuit',
'lastThird': 'Dernier tiers de la nuit',
},
'en': {
'appName': 'Falah',
'calcMethod': 'Ministry of Religious Affairs and Wakfs, Algeria',
'toKaaba': 'km to Kaaba',
'aboveSea': 'm above sea level',
'turnLeft': 'Turn slightly left',
'turnRight': 'Turn slightly right',
'facingQibla': 'Facing Qibla',
'fajr': 'Fajr',
'sunrise': 'Sunrise',
'dhuhr': 'Dhuhr',
'asr': 'Asr',
'maghrib': 'Maghrib',
'isha': 'Isha',
'defaultCity': 'Tlemcen',
'settings': 'Settings',
'calcSection': 'Prayer Calculation Method',
'methodAuto': 'Automatic by GPS location',
'methodAlgeria': 'Ministry of Religious Affairs (Algeria)',
'methodMwl': 'Muslim World League (MWL)',
'modeAdhan': 'Muezzin & Adhan',
'makkah': 'Makkah',
'madinah': 'Madinah',
'aqsa': 'Al-Aqsa',
'iqama': 'Iqama',
'testLock': 'Test Adhan (5s)',
'testLockHint': 'Lock your iPhone now: Adhan in 5s',
'now': 'Current time',
'nextIn': 'Next prayer in',
'extraTimes': 'Additional times',
'duha': 'Duha',
'midnight': 'Midnight',
'lastThird': 'Last third of the night',
},
};
static String t(String lang, String key) => (values[lang] ?? values['ar'])?[key] ?? values['en']?[key] ?? key;
}
class FalahApp extends StatefulWidget {
final String initialLang;
final double initialScale;
const FalahApp({
super.key,
required this.initialLang,
required this.initialScale,
});
@override
State<FalahApp> createState() => _FalahAppState();
}
class _FalahAppState extends State<FalahApp> {
late String _lang;
late double _scale;
bool _showSplash = true;
@override
void initState() {
super.initState();
_lang = widget.initialLang;
_scale = widget.initialScale;
Timer(const Duration(seconds: 3), () {
if (mounted) setState(() => _showSplash = false);
});
}
Future<void> _setLang(String v) async {
setState(() => _lang = v);
final p = await SharedPreferences.getInstance();
if (!(p.getBool('prefs_v12_aqsa_default') ?? false)) {
  for (final pr in Prayer.values) {
    await p.setString('prayer_muezzin_\${pr.name}', 'aqsa');
  }
  await p.setString('selected_muezzin', 'aqsa');
  await p.setBool('prefs_v12_aqsa_default', true);
}
if (!(p.getBool('prefs_v12_aqsa_default') ?? false)) {
  for (final pr in Prayer.values) {
    await p.setString('prayer_muezzin_\${pr.name}', 'aqsa');
  }
  await p.setString('selected_muezzin', 'aqsa');
  await p.setBool('prefs_v12_aqsa_default', true);
}
if (!(p.getBool('prefs_v12_aqsa_default') ?? false)) {
  for (final pr in Prayer.values) {
    await p.setString('prayer_muezzin_\${pr.name}', 'aqsa');
  }
  await p.setString('selected_muezzin', 'aqsa');
  await p.setBool('prefs_v12_aqsa_default', true);
}
await p.setString('app_lang', v);
}
Future<void> _addScale(double delta) async {
final next = (_scale + delta).clamp(0.85, 1.30);
setState(() => _scale = next);
final p = await SharedPreferences.getInstance();
await p.setDouble('text_scale', next);
}
@override
Widget build(BuildContext context) {
final isAr = _lang == 'ar';
return MaterialApp(
debugShowCheckedModeBanner: false,
locale: Locale(_lang),
supportedLocales: const [Locale('ar'), Locale('fr'), Locale('en')],
localizationsDelegates: const [
GlobalMaterialLocalizations.delegate,
GlobalWidgetsLocalizations.delegate,
GlobalCupertinoLocalizations.delegate,
],
builder: (context, child) {
return Directionality(
textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
child: MediaQuery(
data: MediaQuery.of(context)
.copyWith(textScaler: TextScaler.linear(_scale)),
child: child!,
),
);
},
theme: ThemeData(
useMaterial3: true,
scaffoldBackgroundColor: const Color(0xFFF3F2EE),
fontFamily: isAr
? GoogleFonts.reemKufi().fontFamily
: GoogleFonts.plusJakartaSans().fontFamily,
),
home: _showSplash
? const FalahSplashScreen()
: FalahHomeScreen(
key: ValueKey('home$_lang'),
lang: _lang,
onLangChanged: _setLang,
onScaleDelta: _addScale,
),
);
}
}
class FalahSplashScreen extends StatelessWidget {
const FalahSplashScreen({super.key});
@override
Widget build(BuildContext context) {
return Scaffold(
backgroundColor: Colors.white,
body: SafeArea(
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
child: Column(
children: [
const SizedBox(height: 16),
Center(
child: Image.asset(
'assets/icon/falah_simple.png',
width: 72,
fit: BoxFit.contain,
),
),
const Spacer(),
Column(
mainAxisSize: MainAxisSize.min,
children: [
ClipRRect(
borderRadius: BorderRadius.circular(18),
child: Image.asset(
'assets/icon/zellige_tlemcen.jpg',
width: 145,
height: 145,
fit: BoxFit.cover,
),
),
const SizedBox(height: 14),
Text(
'حيّاكم اللّه',
textDirection: TextDirection.rtl,
textAlign: TextAlign.center,
style: GoogleFonts.reemKufi(
fontSize: 22.0,
fontWeight: FontWeight.w700,
color: const Color(0xFF9E7B2F),
),
),
],
),
const Spacer(),
Directionality(
textDirection: TextDirection.ltr,
child: Text(
'© Copyright 2026 : Hadj Boumediene Meziane',
textAlign: TextAlign.center,
style: GoogleFonts.plusJakartaSans(
fontSize: 13.0,
fontWeight: FontWeight.w700,
color: const Color(0xFF6E6556),
),
),
),
const SizedBox(height: 12),
Text(
'هذا التطبيق صدقة جارية على روح والدي المرحوم سني مزيان رحمه الله. يُرجى التحقق من مواقيت الصلاة بأنفسكم عملاً بحديث النبي ﷺ، ولا يتحمل المطور أي مسؤولية عن أي فرق في المواقيت.',
textDirection: TextDirection.rtl,
textAlign: TextAlign.center,
style: GoogleFonts.reemKufi(
fontSize: 13.5,
height: 1.55,
fontWeight: FontWeight.w600,
color: const Color(0xFF4A4338),
),
),
const SizedBox(height: 10),
],
),
),
),
);
}
}
class FalahHomeScreen extends StatefulWidget {
final String lang;
final ValueChanged<String> onLangChanged;
final ValueChanged<double> onScaleDelta;
const FalahHomeScreen({
super.key,
required this.lang,
required this.onLangChanged,
required this.onScaleDelta,
});
@override
State<FalahHomeScreen> createState() => _FalahHomeScreenState();
}
class _FalahHomeScreenState extends State<FalahHomeScreen> with WidgetsBindingObserver {
static const _geoChannel = MethodChannel('com.falah/geocoder');
  static const _audioChannel = MethodChannel('com.falah/audio');
  static const _watchChannel = MethodChannel('com.falah/watch');
final AudioPlayer _justPlayer = AudioPlayer();
Coordinates _coords = Coordinates(34.8828, -1.3167);
double _altitude = 773.0;
String _city = '';
List<LandmarkInfo> _mosques = const [];
int _mosqueIdx = 0;
Timer? _mosqueTimer;
String _muezzin = 'aqsa';
String _calcPref = 'auto';
String _calcMethod = 'algeria';
bool _iqamaEnabled = true;
bool _isDark = false;
bool _sunnahFasting = true;
bool _showExtraTimes = true;
bool _isPlaying = false;
bool _isLocating = false;
int _ayahOffset = math.Random().nextInt(10000);
PrayerTimes? _prayers;
Timer? _timer;
Timer? _previewDebounce;
Timer? _previewStopTimer;
StreamSubscription? _posSub;
final Map<Prayer, PrayerAlertMode> _modes = {
Prayer.fajr: PrayerAlertMode.adhan,
Prayer.sunrise: PrayerAlertMode.mute,
Prayer.dhuhr: PrayerAlertMode.adhan,
Prayer.asr: PrayerAlertMode.adhan,
Prayer.maghrib: PrayerAlertMode.adhan,
Prayer.isha: PrayerAlertMode.adhan,
};
final Map<Prayer, String> _prayerMuezzins = {
Prayer.fajr: 'aqsa',
Prayer.dhuhr: 'aqsa',
Prayer.asr: 'aqsa',
Prayer.maghrib: 'aqsa',
Prayer.isha: 'aqsa',
};
static const List<String> _allMuezzinIds = [
  'aqsa', 'makkah', 'madinah', 'algeria', 'algerie2', 'algerie3', 'mezghena', 'boulaidi', 'reunion', 'omarhisham', 'alimala', 'alimala', 'alimala', 'alimala'
];
final Map<Prayer, int> _iqamaMins = {
Prayer.fajr: 20,
Prayer.dhuhr: 15,
Prayer.asr: 15,
Prayer.maghrib: 10,
Prayer.isha: 15,
};
@override
void initState() {
super.initState();
WidgetsBinding.instance.addObserver(this);
    _audioChannel.setMethodCallHandler((call) async {
      if (call.method == 'onAdhanFinished' && mounted) {
        setState(() => _isPlaying = false);
      }
    });
_city = AppStrings.t(widget.lang, 'defaultCity');
_loadLandmark();
_mosqueTimer = Timer.periodic(const Duration(seconds: 5), (_) {
if (!mounted || _mosques.length <= 1) return;
setState(() => _mosqueIdx = (_mosqueIdx + 1) % _mosques.length);
});
_loadPrefs();
_loadPrayerMuezzins();
_loadThemeAndSunnah();
_recalc();
_initLocation();
_justPlayer.playerStateStream.listen((state) {
if (state.processingState == ProcessingState.completed && mounted) {
setState(() => _isPlaying = false);
}
});
_timer = Timer.periodic(const Duration(seconds: 1), (t) {
if (!mounted) return;
final nxt = _nextTarget();
final diff = nxt.value.difference(DateTime.now()).inSeconds;
if (diff == 0 &&
!_isPlaying &&
(_modes[nxt.key] == PrayerAlertMode.adhan)) {
_muezzin = _prayerMuezzins[nxt.key] ?? _muezzin;
_toggleAudio();
}
setState(() {});
});
}
@override
void didChangeAppLifecycleState(AppLifecycleState state) {
if (state == AppLifecycleState.resumed) _refreshPos();
}
@override
void didUpdateWidget(covariant FalahHomeScreen oldWidget) {
super.didUpdateWidget(oldWidget);
if (oldWidget.lang != widget.lang) {
_resolveCity(_coords.latitude, _coords.longitude);
_scheduleAll();
_syncWatch();
}
}
@override
void dispose() {
WidgetsBinding.instance.removeObserver(this);
_timer?.cancel();
_previewDebounce?.cancel();
_previewStopTimer?.cancel();
_mosqueTimer?.cancel();
_posSub?.cancel();
_justPlayer.dispose();
super.dispose();
}
Future<void> _loadLandmark() async {
final list = await CityLandmarkService.fetchMosquesForLocation(
lat: _coords.latitude,
lon: _coords.longitude,
city: _city,
lang: widget.lang,
);
if (!mounted) return;
setState(() {
_mosques = list;
_mosqueIdx = 0;
});
}
Future<void> _loadPrefs() async {
final p = await SharedPreferences.getInstance();
if (!mounted) return;
setState(() {
_muezzin = p.getString('selected_muezzin') ?? 'aqsa';
_calcPref = p.getString('calc_pref') ?? 'auto';
_applyAutoMethodIfNeeded();
_iqamaEnabled = p.getBool('iqama_enabled') ?? true;
final lat = p.getDouble('last_lat');
final lon = p.getDouble('last_lon');
final c = p.getString('last_city');
if (lat != null && lon != null) _coords = Coordinates(lat, lon);
if (c != null && c.isNotEmpty) _city = c;
for (final pr in _iqamaMins.keys.toList()) {
final v = p.getInt('iqama${pr.name}');
if (v != null) _iqamaMins[pr] = v;
}
_applyAutoMethodIfNeeded();
_recalc();
});
_loadLandmark();
}
Future<void> _initLocation() async {
try {
if (!await Geolocator.isLocationServiceEnabled()) return;
var perm = await Geolocator.checkPermission();
if (perm == LocationPermission.denied) {
perm = await Geolocator.requestPermission();
}
if (perm == LocationPermission.denied ||
perm == LocationPermission.deniedForever) {
return;
}
final last = await Geolocator.getLastKnownPosition();
if (last != null) await _applyPos(last);
await _refreshPos();
await _posSub?.cancel();
_posSub = Geolocator.getPositionStream(
locationSettings: const LocationSettings(
accuracy: LocationAccuracy.best,
distanceFilter: 100,
),
).listen(_applyPos);
} catch (_) {}
}
Future<void> _refreshPos() async {
if (_isLocating) return;
if (mounted) setState(() => _isLocating = true);
try {
final pos = await Geolocator.getCurrentPosition(
locationSettings: const LocationSettings(
accuracy: LocationAccuracy.high,
timeLimit: Duration(seconds: 6),
),
);
await _applyPos(pos);
} catch (_) {
} finally {
if (mounted) setState(() => _isLocating = false);
}
}
Future<void> _applyPos(Position pos) async {
final p = await SharedPreferences.getInstance();
await p.setDouble('last_lat', pos.latitude);
await p.setDouble('last_lon', pos.longitude);
if (!mounted) return;
setState(() {
_coords = Coordinates(pos.latitude, pos.longitude);
if (pos.altitude != 0) _altitude = pos.altitude;
_applyAutoMethodIfNeeded();
_recalc();
});
await _resolveCity(pos.latitude, pos.longitude);
}
Future<void> _resolveCity(double lat, double lon) async {
try {
final res = await _geoChannel.invokeMethod('reverseGeocode', {
'lat': lat,
'lon': lon,
'lang': widget.lang,
});
if (!mounted) return;
final raw = (res ?? '').toString();
final parts = raw.split('|');
final cityPart = parts.isNotEmpty ? parts[0].split(',').first.trim() : '';
final isoPart = parts.length > 1 ? parts[1].trim() : '';
final clean = cityPart.isNotEmpty
? cityPart
: AppStrings.t(widget.lang, 'defaultCity');
setState(() {
_city = clean;
_applyAutoMethodIfNeeded(isoCountry: isoPart);
_recalc();
});
_loadLandmark();
final p = await SharedPreferences.getInstance();
await p.setString('last_city', clean);
} catch (_) {}
}
bool _isCoordinatesInAlgeria(double lat, double lon) {
return lat >= 18.9 && lat <= 37.2 && lon >= -8.7 && lon <= 12.0;
}
void _applyAutoMethodIfNeeded({String? isoCountry}) {
if (_calcPref != 'auto') {
_calcMethod = _calcPref;
return;
}
final inDz = (isoCountry != null && isoCountry.isNotEmpty)
? isoCountry.toUpperCase() == 'DZ'
: _isCoordinatesInAlgeria(_coords.latitude, _coords.longitude);
_calcMethod = inDz ? 'algeria' : 'mwl';
}
CalculationParameters _buildParams() {
if (_calcMethod == 'algeria') {
final params = CalculationParameters(fajrAngle: 18.0, ishaAngle: 17.0);
params.madhab = Madhab.shafi;
params.adjustments.fajr = 0;
params.adjustments.sunrise = 0;
params.adjustments.dhuhr = 2;
params.adjustments.asr = 0;
params.adjustments.maghrib = 3;
params.adjustments.isha = 0;
return params;
}
final params = CalculationMethod.muslim_world_league.getParameters();
params.madhab = Madhab.shafi;
return params;
}
  Future<void> _syncWatch() async {
    if (_prayers == null) return;
    try {
      await _watchChannel.invokeMethod('syncPrayers', {
        'city': _city, 'lang': widget.lang,
        'fajr': _fmt(_prayers!.fajr), 'sunrise': _fmt(_prayers!.sunrise),
        'dhuhr': _fmt(_prayers!.dhuhr), 'asr': _fmt(_prayers!.asr),
        'maghrib': _fmt(_prayers!.maghrib), 'isha': _fmt(_prayers!.isha),
      });
    } catch (_) {}
  }
Future<void> _loadPrayerMuezzins() async {
  final p = await SharedPreferences.getInstance();
  if (!mounted) return;
  setState(() {
    for (final pr in [Prayer.fajr, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha]) {
      final saved = p.getString('muezzin_${pr.name}');
      if (saved != null && _allMuezzinIds.contains(saved)) {
        _prayerMuezzins[pr] = saved;
      }
    }
  });
  _scheduleAll();
}

Future<void> _cyclePrayerMuezzin(Prayer pr) async {
  HapticFeedback.selectionClick();
  final cur = _prayerMuezzins[pr] ?? _muezzin;
  final idx = _allMuezzinIds.indexOf(cur);
  final next = _allMuezzinIds[(idx + 1) % _allMuezzinIds.length];
  setState(() {
    _prayerMuezzins[pr] = next;
    _muezzin = next;
  });
  _previewMuezzin10s(next);
  final p = await SharedPreferences.getInstance();
  await p.setString('muezzin_${pr.name}', next);
  await _scheduleAll();
}

Future<void> _previewMuezzin10s(String muezzinId) async {
  _previewDebounce?.cancel();
  _previewStopTimer?.cancel();
  _previewDebounce = Timer(const Duration(milliseconds: 250), () async {
    try {
      await _audioChannel.invokeMethod('stopMuezzin');
      final res = await _audioChannel.invokeMethod('playMuezzin', {'muezzin': muezzinId});
      if (res == 'OK' && mounted) {
        setState(() => _isPlaying = true);
        _previewStopTimer = Timer(const Duration(seconds: 10), () async {
          try {
            await _audioChannel.invokeMethod('stopMuezzin');
          } catch (_) {}
          if (mounted) setState(() => _isPlaying = false);
        });
      }
    } catch (_) {}
  });
}

Future<void> _loadThemeAndSunnah() async {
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

void _recalc() {
final params = _buildParams();
_prayers = PrayerTimes(_coords, DateComponents.from(DateTime.now()), params);
_scheduleAll();
}
Future<void> _scheduleAll() async {
await NotificationService.cancelAll();
final params = _buildParams();
final now = DateTime.now();
for (int d = 0; d < 5; d++) {
final pt = PrayerTimes(
_coords, DateComponents.from(now.add(Duration(days: d))), params);
final list = [
MapEntry(1, MapEntry(Prayer.fajr, pt.fajr)),
MapEntry(2, MapEntry(Prayer.sunrise, pt.sunrise)),
MapEntry(3, MapEntry(Prayer.dhuhr, pt.dhuhr)),
MapEntry(4, MapEntry(Prayer.asr, pt.asr)),
MapEntry(5, MapEntry(Prayer.maghrib, pt.maghrib)),
MapEntry(6, MapEntry(Prayer.isha, pt.isha)),
];
for (final item in list) {
final pr = item.value.key;
final dt = item.value.value;
final mode = _modes[pr] ?? PrayerAlertMode.mute;
final label = AppStrings.t(widget.lang, pr.name);
if (mode != PrayerAlertMode.mute && dt.isAfter(now)) {
await NotificationService.schedule(
id: d * 20 + item.key,
title: '${AppStrings.t(widget.lang, 'appName')} • $label',
body: label,
when: dt,
mode: mode,
muezzinId: _prayerMuezzins[pr] ?? _muezzin,
);
}
final iq = _iqamaMins[pr] ?? 0;
if (_iqamaEnabled && iq > 0 && mode != PrayerAlertMode.mute) {
final iqTime = dt.add(Duration(minutes: iq));
if (iqTime.isAfter(now)) {
await NotificationService.schedule(
id: d * 20 + item.key + 10,
              title: '${AppStrings.t(widget.lang, 'iqama')} • $label',
              body: '${AppStrings.t(widget.lang, 'iqama')} $label (${_fmt(iqTime)})',
              when: iqTime,
              mode: PrayerAlertMode.beep,
              muezzinId: _muezzin,
            );
}
}
}
}
if (_sunnahFasting) {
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
}
Future<void> _test5s() async {
HapticFeedback.mediumImpact();
await NotificationService.schedule(
id: 999,
title:
'${AppStrings.t(widget.lang, 'appName')} • ${AppStrings.t(widget.lang, _muezzin)}',
body: AppStrings.t(widget.lang, 'dhuhr'),
when: DateTime.now().add(const Duration(seconds: 5)),
mode: PrayerAlertMode.adhan,
muezzinId: _muezzin,
);
if (!mounted) return;
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text(AppStrings.t(widget.lang, 'testLockHint'))),
);
}
  Future<void> _toggleAudio() async {
    HapticFeedback.mediumImpact();
    try {
      if (_isPlaying) {
        await _audioChannel.invokeMethod('stopMuezzin');
        if (mounted) setState(() { _isPlaying = false; });
      } else {
        final res = await _audioChannel.invokeMethod('playMuezzin', {'muezzin': _muezzin});
        if (res == 'OK') {
          if (mounted) setState(() { _isPlaying = true; });
        } else {
          if (mounted) {
            setState(() { _isPlaying = false; });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Audio: $res')),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) setState(() { _isPlaying = false; });
    }
  }

MapEntry<Prayer, DateTime> _nextTarget() {
final now = DateTime.now();
if (_prayers == null) return MapEntry(Prayer.fajr, now);
final items = [
MapEntry(Prayer.fajr, _prayers!.fajr),
MapEntry(Prayer.sunrise, _prayers!.sunrise),
MapEntry(Prayer.dhuhr, _prayers!.dhuhr),
MapEntry(Prayer.asr, _prayers!.asr),
MapEntry(Prayer.maghrib, _prayers!.maghrib),
MapEntry(Prayer.isha, _prayers!.isha),
];
for (final it in items) {
if (it.value.isAfter(now)) return it;
}
return MapEntry(Prayer.fajr, _tomorrowFajr());
}
DateTime _tomorrowFajr() {
final params = _buildParams();
final tom = PrayerTimes(
_coords,
DateComponents.from(DateTime.now().add(const Duration(days: 1))),
params,
);
return tom.fajr;
}
DateTime _duhaTime() => _prayers!.sunrise.add(const Duration(minutes: 15));
DateTime _islamicMidnight() {
final maghrib = _prayers!.maghrib;
final nextFajr = _tomorrowFajr();
final night = nextFajr.difference(maghrib);
return maghrib.add(Duration(seconds: night.inSeconds ~/ 2));
}
DateTime _lastThirdOfNight() {
final maghrib = _prayers!.maghrib;
final nextFajr = _tomorrowFajr();
final night = nextFajr.difference(maghrib);
return maghrib.add(Duration(seconds: (night.inSeconds * 2) ~/ 3));
}
String _fmt(DateTime dt) =>
'${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
String _fmtHMS(Duration d) {
final s = d.isNegative ? 0 : d.inSeconds;
final h = (s ~/ 3600).toString().padLeft(2, '0');
final m = ((s % 3600) ~/ 60).toString().padLeft(2, '0');
final sec = (s % 60).toString().padLeft(2, '0');
return '-$h:$m:$sec';
}
double _kaabaKm() {
const kLat = 21.4225 * math.pi / 180;
const kLon = 39.8262 * math.pi / 180;
final l1 = _coords.latitude * math.pi / 180;
final dLat = kLat - l1;
final dLon = kLon - (_coords.longitude * math.pi / 180);
final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
math.cos(l1) * math.cos(kLat) * math.sin(dLon / 2) * math.sin(dLon / 2);
return 6371 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}
void _openSettingsWheelSheet() {
final lang = widget.lang;
final muezzins = ['aqsa', 'makkah', 'madinah', 'algeria', 'mezghena', 'boulaidi'];
final iqamaChoices = [0, 5, 10, 15, 20, 25, 30];
final iqPrayers = [
Prayer.fajr,
Prayer.dhuhr,
Prayer.asr,
Prayer.maghrib,
Prayer.isha
];
Prayer selectedIqPrayer = Prayer.fajr;
showModalBottomSheet(
context: context,
isScrollControlled: true,
backgroundColor: const Color(0xFFF3F2EE),
shape: const RoundedRectangleBorder(
borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
),
builder: (ctx) => StatefulBuilder(
builder: (ctx, setModal) => SafeArea(
child: SingleChildScrollView(
padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text(AppStrings.t(lang, 'settings'),
style: const TextStyle(
fontSize: 22, fontWeight: FontWeight.w700)),
IconButton(
onPressed: () => Navigator.pop(ctx),
icon: const Icon(Icons.close),
),
],
),
const SizedBox(height: 10),
Text(AppStrings.t(lang, 'modeAdhan'),
style: const TextStyle(
fontSize: 16, fontWeight: FontWeight.w700)),
const SizedBox(height: 8),
Container(
height: 120,
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(18),
),
child: CupertinoPicker(
itemExtent: 42,
useMagnifier: true,
magnification: 1.08,
scrollController: FixedExtentScrollController(
initialItem: muezzins.indexOf(_muezzin).clamp(0, muezzins.length - 1),
),
onSelectedItemChanged: (idx) async {
HapticFeedback.selectionClick();
setState(() => _muezzin = muezzins[idx]);
setModal(() {});
_previewMuezzin10s(_muezzin);
final p = await SharedPreferences.getInstance();
await p.setString('selected_muezzin', _muezzin);
await _scheduleAll();
},
children: muezzins
.map((id) => Center(
child: Text(AppStrings.t(lang, id),
style: const TextStyle(
fontSize: 18,
fontWeight: FontWeight.w600)),
))
.toList(),
),
),
const SizedBox(height: 10),
Row(
children: [
Expanded(
child: ElevatedButton.icon(
style: ElevatedButton.styleFrom(
backgroundColor: const Color(0xFFC99B3B),
foregroundColor: Colors.white,
),
onPressed: () async {
await _toggleAudio();
setModal(() {});
},
icon: Icon(_isPlaying
? Icons.stop_rounded
: Icons.play_arrow_rounded),
label: Text(_isPlaying ? 'Stop' : 'Adhan'),
),
),

],
),
const SizedBox(height: 18),
Text(AppStrings.t(lang, 'calcSection'),
style: const TextStyle(
fontSize: 16, fontWeight: FontWeight.w700)),
const SizedBox(height: 8),
Container(
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(18),
),
child: Column(
children: [
RadioListTile<String>(
value: 'auto',
groupValue: _calcPref,
activeColor: const Color(0xFFC99B3B),
title: Text(AppStrings.t(lang, 'methodAuto'),
style: const TextStyle(
fontSize: 14.5, fontWeight: FontWeight.w700)),
subtitle: Text(
AppStrings.t(
lang,
_calcMethod == 'algeria'
? 'methodAlgeria'
: 'methodMwl'),
style: const TextStyle(
fontSize: 12, color: Color(0xFF8C6614)),
),
onChanged: (v) async {
if (v == null) return;
HapticFeedback.selectionClick();
setState(() {
_calcPref = v;
_applyAutoMethodIfNeeded();
_recalc();
});
setModal(() {});
final p = await SharedPreferences.getInstance();
await p.setString('calc_pref', v);
},
),
const Divider(height: 1, indent: 16, endIndent: 16),
RadioListTile<String>(
value: 'algeria',
groupValue: _calcPref,
activeColor: const Color(0xFFC99B3B),
title: Text(AppStrings.t(lang, 'methodAlgeria'),
style: const TextStyle(
fontSize: 14.5, fontWeight: FontWeight.w600)),
onChanged: (v) async {
if (v == null) return;
HapticFeedback.selectionClick();
setState(() {
_calcPref = v;
_calcMethod = v;
_recalc();
});
setModal(() {});
final p = await SharedPreferences.getInstance();
await p.setString('calc_pref', v);
},
),
const Divider(height: 1, indent: 16, endIndent: 16),
RadioListTile<String>(
value: 'mwl',
groupValue: _calcPref,
activeColor: const Color(0xFFC99B3B),
title: Text(AppStrings.t(lang, 'methodMwl'),
style: const TextStyle(
fontSize: 14.5, fontWeight: FontWeight.w600)),
onChanged: (v) async {
if (v == null) return;
HapticFeedback.selectionClick();
setState(() {
_calcPref = v;
_calcMethod = v;
_recalc();
});
setModal(() {});
final p = await SharedPreferences.getInstance();
await p.setString('calc_pref', v);
},
),
],
),
),
const SizedBox(height: 18),
Row(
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
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text(AppStrings.t(lang, 'iqama'),
style: const TextStyle(
fontSize: 16, fontWeight: FontWeight.w700)),
Switch(
value: _iqamaEnabled,
activeTrackColor: const Color(0xFFC99B3B),
onChanged: (v) async {
setState(() => _iqamaEnabled = v);
setModal(() {});
final p = await SharedPreferences.getInstance();
await p.setBool('iqama_enabled', v);
await _scheduleAll();
},
),
],
),
Container(
height: 130,
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(18),
),
child: Row(
children: [
Expanded(
child: CupertinoPicker(
itemExtent: 36,
onSelectedItemChanged: (idx) {
setModal(() => selectedIqPrayer = iqPrayers[idx]);
},
children: iqPrayers
.map((pr) => Center(
child: Text(AppStrings.t(lang, pr.name))))
.toList(),
),
),
Expanded(
child: CupertinoPicker(
key: ValueKey(selectedIqPrayer),
itemExtent: 36,
scrollController: FixedExtentScrollController(
initialItem: iqamaChoices
.indexOf(_iqamaMins[selectedIqPrayer] ?? 15)
.clamp(0, iqamaChoices.length - 1),
),
onSelectedItemChanged: (idx) async {
final val = iqamaChoices[idx];
setState(() => _iqamaMins[selectedIqPrayer] = val);
setModal(() {});
final p = await SharedPreferences.getInstance();
await p.setInt(
'iqama${selectedIqPrayer.name}', val);
await _scheduleAll();
},
children: iqamaChoices
.map((m) => Center(child: Text('+$m min')))
.toList(),
),
),
],
),
),
],
),
),
),
),
);
}
@override
Widget build(BuildContext context) {
final lang = widget.lang;
HijriCalendar.setLocal(lang == 'ar' ? 'ar' : 'en');
final hijri = HijriCalendar.now();
final now = DateTime.now();
final target = _nextTarget();
final distKm = _kaabaKm().round();
final altM = _altitude.round();
return StreamBuilder(
stream: FlutterQiblah.qiblahStream,
builder: (context, snap) {
double angle = 0;
bool aligned = false;
if (snap.hasData) {
double norm = snap.data!.qiblah % 360;
                double signedDiff = norm > 180 ? norm - 360 : norm;
                QiblaHapticService.update(signedDiff);
if (norm > 180) norm -= 360;
if (norm < -180) norm += 360;
angle = norm;
aligned = norm.abs() <= 2.5;

}
final guide = !snap.hasData || aligned
? AppStrings.t(lang, 'facingQibla')
: (angle < 0
? AppStrings.t(lang, 'turnLeft')
: AppStrings.t(lang, 'turnRight'));
return Scaffold(
backgroundColor: _isDark ? const Color(0xFF0B1614) : const Color(0xFFF6F1E7),
floatingActionButton: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    FloatingActionButton.small(
      heroTag: "test_adhan_fab",
      backgroundColor: Colors.redAccent,
      foregroundColor: Colors.white,
      tooltip: "Test Adhan 5s",
      onPressed: () async {
        try {
          HapticFeedback.mediumImpact();
          final nextP = _nextTarget().key;
          const pMode = PrayerAlertMode.adhan;
          final pMuez = _muezzin;
          await NotificationService.schedule(
            id: 9999,
            title: "Falah • Test",
            body: "Notification test (5s)",
            when: DateTime.now().add(const Duration(seconds: 5)),
            mode: pMode,
            muezzinId: pMuez,
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Verrouillez l'iPhone : notification dans 5s !"), duration: Duration(seconds: 4)),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur: $e")));
          }
        }
      },
      child: const Icon(Icons.notifications_active, size: 20),
    ),
    const SizedBox(width: 8),
    FloatingActionButton.extended(
      heroTag: 'adhkar_fab',
      backgroundColor: _isDark ? const Color(0xFF152925) : Colors.white,
      foregroundColor: _isDark ? const Color(0xFFF3D58D) : const Color(0xFF1F4E42),
      icon: const Icon(Icons.auto_stories_rounded, color: Color(0xFFD4AF37)),
      label: Text(lang == 'ar' ? '\u0623\u0630\u0643\u0627\u0631' : 'Adhkar', style: lang == 'ar' ? GoogleFonts.reemKufi(fontWeight: FontWeight.bold) : const TextStyle(fontWeight: FontWeight.bold)),
      onPressed: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdhkarView(lang: lang, isDark: _isDark)));
      },
    ),
    const SizedBox(width: 10),
    FloatingActionButton.extended(
      heroTag: 'tasbih_fab',
      backgroundColor: const Color(0xFFD4AF37),
      foregroundColor: Colors.black,
      icon: const Icon(Icons.fingerprint),
      label: Text(lang == 'ar' ? '\u062a\u0633\u0627\u0628\u064a\u062d' : 'Tasbih', style: lang == 'ar' ? GoogleFonts.reemKufi(fontWeight: FontWeight.bold) : const TextStyle(fontWeight: FontWeight.bold)),
      onPressed: () {
        QiblaHapticService.tasbihTap();
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => TasbihView(lang: lang)));
      },
    ),
  ],
),
body: SingleChildScrollView(
child: Column(
children: [
Container(
width: double.infinity,
padding: EdgeInsets.only(
top: MediaQuery.of(context).padding.top + 8,
left: 16,
right: 16,
bottom: 10,
),
decoration: BoxDecoration(
gradient: LinearGradient(
begin: Alignment.topCenter,
end: Alignment.bottomCenter,
colors: aligned
? const [
Color(0xFFC6932E),
Color(0xFFDFC07C),
Color(0xFFF3F2EE)
]
: const [
Color(0xFFB3955E),
Color(0xFFD8C6A3),
Color(0xFFF3F2EE)
],
),
),
child: Column(
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
IconButton(
onPressed: _refreshPos,
icon: const Icon(Icons.my_location_rounded,
color: Color(0xFF2B2823)),
),
Row(
children: [
IconButton(
onPressed: () => widget.onScaleDelta(-0.08),
icon: const Icon(Icons.remove, size: 18),
),
const Text('A',
style:
TextStyle(fontWeight: FontWeight.w700)),
IconButton(
onPressed: () => widget.onScaleDelta(0.08),
icon: const Icon(Icons.add, size: 18),
),
],
),
Row(
children: [
PopupMenuButton(
onSelected: widget.onLangChanged,
itemBuilder: (ctx) => const [
PopupMenuItem(
value: 'fr', child: Text('Français')),
PopupMenuItem(
value: 'ar', child: Text('العربية')),
PopupMenuItem(
value: 'en', child: Text('English')),
],
child: const Padding(
padding: EdgeInsets.all(8.0),
child: Icon(Icons.language_rounded,
color: Color(0xFF2B2823)),
),
),
IconButton(
onPressed: _toggleDarkMode,
icon: Icon(
_isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
color: _isDark ? const Color(0xFFF3D58D) : const Color(0xFF2B2823),
),
),
IconButton(
onPressed: _openSettingsWheelSheet,
icon: Icon(
Icons.tune_rounded,
color: _isDark ? Colors.white : const Color(0xFF2B2823),
),
),
],
),
],
),
Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
const SizedBox(width: 60),
Expanded(
child: Text(
_city,
textAlign: TextAlign.center,
style: const TextStyle(
fontSize: 22,
fontWeight: FontWeight.w700,
color: Colors.white,
),
),
),
Builder(
builder: (context) {
final current = _mosques.isEmpty
? null
: _mosques[_mosqueIdx % _mosques.length];
return SizedBox(
width: 60,
height: 60,
child: current == null
? const SizedBox.shrink()
: GestureDetector(
onTap: () {
final idx =
_mosqueIdx % _mosques.length;
showDialog<void>(
context: context,
builder: (ctx) => Dialog(
shape: RoundedRectangleBorder(
borderRadius:
BorderRadius.circular(22),
),
clipBehavior: Clip.antiAlias,
child: Column(
mainAxisSize: MainAxisSize.min,
children: [Image.network(
current.imageUrl,
height: 230,
width: double.infinity,
fit: BoxFit.cover,
errorBuilder: (_, _, _) =>
const SizedBox.shrink(),
),
Padding(
padding:
const EdgeInsets.all(
14),
child: Column(
children: [
Text(
current.title,
textAlign:
TextAlign.center,
style:
const TextStyle(
fontSize: 15,
fontWeight:
FontWeight.w700,
color: Color(
0xFF2B2823),
),
),
if (_mosques.length >
1) ...[
const SizedBox(
height: 4),
Text(
'${idx + 1} / ${_mosques.length}',
style:
const TextStyle(
fontSize: 12,
fontWeight:
FontWeight
.w600,
color: Color(
0xFF8C6614),
),
),
],
],
),
),
],
),
),
);
},
child: Container(
decoration: BoxDecoration(
shape: BoxShape.circle,
border: Border.all(
color: Colors.white, width: 2),
boxShadow: [
BoxShadow(
color: Colors.black
.withValues(alpha: 0.16),
blurRadius: 6,
offset: const Offset(0, 2),
),
],
),
child: ClipOval(
child: AnimatedSwitcher(
duration: const Duration(
milliseconds: 650),
child: Image.network(
current.imageUrl,
key: ValueKey(current.imageUrl),
width: 56,
height: 56,
fit: BoxFit.cover,
errorBuilder: (_, _, _) =>
const SizedBox.shrink(),
),
),
),
),
),
);
},
),
],
),
Text(
AppStrings.t(
lang,
_calcMethod == 'algeria'
? 'methodAlgeria'
: 'methodMwl'),
textAlign: TextAlign.center,
style: const TextStyle(
fontSize: 12, color: Colors.white)),
const SizedBox(height: 12),
SizedBox(
width: double.infinity,
height: 265,
child: CustomPaint(
painter: QiblaBeamPainter(
lang: lang,
angleDeg: angle,
aligned: aligned,
distText: "$distKm ${AppStrings.t(lang, 'toKaaba')}",
altText: "$altM ${AppStrings.t(lang, 'aboveSea')}",
guideText: guide,
),
),
),
],
),
),
SunnahFastingPill(now: now, lang: lang, isDark: _isDark),
AfterAdhanDouaaBanner(
prayers: _prayers,
now: now,
lang: lang,
isAdhanPlaying: _isPlaying,
),
Builder(
builder: (context) {
final entry = QuranContextService.select(
hijri: hijri,
now: now,
nextPrayer: target.key,
manualOffset: _ayahOffset,
);
final ref = lang == 'ar'
? entry.refAr
: (lang == 'en' ? entry.refEn : entry.refFr);
final trans = lang == 'en' ? entry.en : entry.fr;
return Container(
margin: const EdgeInsets.fromLTRB(18, 2, 18, 10),
padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
decoration: BoxDecoration(
color: Colors.white.withValues(alpha: 0.88),
borderRadius: BorderRadius.circular(18),
border: Border.all(
color:
const Color(0xFFC99B3B).withValues(alpha: 0.35),
),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Expanded(
child: Text(
ref,
style: const TextStyle(
fontSize: 11.5,
fontWeight: FontWeight.w700,
color: Color(0xFF8C6614),
),
),
),
InkWell(
borderRadius: BorderRadius.circular(20),
onTap: () {
HapticFeedback.selectionClick();
setState(() => _ayahOffset++);
},
child: const Padding(
padding: EdgeInsets.all(4.0),
child: Icon(
Icons.refresh_rounded,
size: 17,
color: Color(0xFF8C6614),
),
),
),
],
),
const SizedBox(height: 6),
Text(
entry.ar,
textDirection: TextDirection.rtl,
textAlign: TextAlign.center,
style: GoogleFonts.amiri(
fontSize: 18.5,
height: 1.65,
fontWeight: FontWeight.w700,
color: const Color(0xFF231F1A),
),
),
if (lang != 'ar') ...[
const SizedBox(height: 5),
Text(
trans,
textAlign: TextAlign.center,
style: const TextStyle(
fontSize: 12.2,
height: 1.38,
fontStyle: FontStyle.italic,
color: Color(0xFF5A5246),
),
),
],
],
),
);
},
),
Padding(
padding: const EdgeInsets.symmetric(horizontal: 18),
child: Column(
children: [
Text(hijri.toFormat('dd MMMM yyyy'),
style: const TextStyle(
fontSize: 15,
fontWeight: FontWeight.w600,
color: Color(0xFF5A564E))),
const SizedBox(height: 10),
Container(
padding: const EdgeInsets.symmetric(
horizontal: 16, vertical: 12),
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(18),
border: Border.all(
color: const Color(0xFFC99B3B)
.withValues(alpha: 0.4)),
),
child: Center(
child: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.center,
children: [
Text(AppStrings.t(lang, target.key.name),
textAlign: TextAlign.center,
style: const TextStyle(
fontSize: 14,
fontWeight: FontWeight.w700,
color: Color(0xFF8C6614))),
const SizedBox(height: 2),
Directionality(
textDirection: TextDirection.ltr,
child: Text(
_fmtHMS(target.value.difference(now)),
textAlign: TextAlign.center,
style: const TextStyle(
fontSize: 22,
fontWeight: FontWeight.w700,
color: Color(0xFFC99B3B))),
),
],
),
),
),
const SizedBox(height: 12),
if (_prayers != null) ...[
...[
MapEntry(Prayer.fajr, _prayers!.fajr),
MapEntry(Prayer.sunrise, _prayers!.sunrise),
MapEntry(Prayer.dhuhr, _prayers!.dhuhr),
MapEntry(Prayer.asr, _prayers!.asr),
MapEntry(Prayer.maghrib, _prayers!.maghrib),
MapEntry(Prayer.isha, _prayers!.isha),
].map((e) {
final isNext = e.key == target.key;
final iq = _iqamaMins[e.key] ?? 0;
final mode = _modes[e.key] ?? PrayerAlertMode.adhan;
return GestureDetector(
onTap: () {
setState(() {
_modes[e.key] = mode == PrayerAlertMode.adhan
? PrayerAlertMode.beep
: (mode == PrayerAlertMode.beep
? PrayerAlertMode.mute
: PrayerAlertMode.adhan);
});
_scheduleAll();
},
child: Container(
margin: const EdgeInsets.only(bottom: 6),
padding: const EdgeInsets.symmetric(
horizontal: 14, vertical: 12),
decoration: BoxDecoration(
color: _isDark
? (isNext ? const Color(0xFF152925) : const Color(0xFF10201D))
: (isNext ? Colors.white : Colors.white.withValues(alpha: 0.55)),
borderRadius: BorderRadius.circular(14),
border: isNext
? Border.all(
color: const Color(0xFFC99B3B),
width: 1.3)
: null,
),
child: Row(
children: [
Expanded(
child: Column(
crossAxisAlignment:
CrossAxisAlignment.start,
children: [
Text(AppStrings.t(lang, e.key.name),
style: TextStyle(
fontSize: 17,
fontWeight: FontWeight.w600,
color: _isDark ? Colors.white : const Color(0xFF1E1B16))),
if (iq > 0)
  Text(
    "${AppStrings.t(lang, 'iqama')} ${_fmt(e.value.add(Duration(minutes: iq)))} (+${iq}m)",
    style: const TextStyle(
      fontSize: 12,
      color: Color(0xFF8C6614),
    ),
  ),
],
),
),
if (e.key != Prayer.sunrise && mode == PrayerAlertMode.adhan)
  Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _cyclePrayerMuezzin(e.key),
      onLongPress: () {
        setState(() => _muezzin = _prayerMuezzins[e.key] ?? _muezzin);
        _toggleAudio();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFC99B3B).withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFC99B3B).withValues(alpha: 0.55),
            width: 0.9,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.graphic_eq_rounded,
              size: 13,
              color: Color(0xFF8C6614),
            ),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 74),
              child: Text(
                AppStrings.t(lang, _prayerMuezzins[e.key] ?? _muezzin).split('(').first.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF6E4F0E),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
Icon(
mode == PrayerAlertMode.adhan
? Icons.volume_up_rounded
: (mode == PrayerAlertMode.beep
? Icons.vibration_rounded
: Icons.volume_off_rounded),
size: 20,
),
const SizedBox(width: 12),
Text(_fmt(e.value),
style: TextStyle(
fontSize: 17,
fontWeight: FontWeight.w700,
color: _isDark ? const Color(0xFFF3D58D) : const Color(0xFF1E1B16))),
],
),
),
);
}),
const SizedBox(height: 10),
InkWell(
borderRadius: BorderRadius.circular(12),
onTap: () {
HapticFeedback.selectionClick();
setState(
() => _showExtraTimes = !_showExtraTimes);
},
child: Padding(
padding: const EdgeInsets.symmetric(vertical: 6),
child: Row(
children: [
const Expanded(
child: Divider(
color: Color(0xFFD5CFC4),
thickness: 1)),
Padding(
padding: const EdgeInsets.symmetric(
horizontal: 10),
child: Row(
mainAxisSize: MainAxisSize.min,
children: [
Text(
AppStrings.t(lang, 'extraTimes'),
style: const TextStyle(
fontSize: 13.5,
fontWeight: FontWeight.w600,
color: Color(0xFF6E6556),
),
),
const SizedBox(width: 4),
Icon(
_showExtraTimes
? Icons.keyboard_arrow_up_rounded
: Icons.keyboard_arrow_down_rounded,
size: 18,
color: const Color(0xFF6E6556),
),
],
),
),
const Expanded(
child: Divider(
color: Color(0xFFD5CFC4),
thickness: 1)),
],
),
),
),
if (_showExtraTimes) ...[
const SizedBox(height: 4),
...[
MapEntry('duha', _duhaTime()),
MapEntry('midnight', _islamicMidnight()),
MapEntry('lastThird', _lastThirdOfNight()),
].map(
(ex) => Container(
margin: const EdgeInsets.only(bottom: 6),
padding: const EdgeInsets.symmetric(
horizontal: 14, vertical: 11),
decoration: BoxDecoration(
color: Colors.white.withValues(alpha: 0.45),
borderRadius: BorderRadius.circular(14),
),
child: Row(
mainAxisAlignment:
MainAxisAlignment.spaceBetween,
children: [
Text(
AppStrings.t(lang, ex.key),
style: const TextStyle(
fontSize: 16,
fontWeight: FontWeight.w500,
color: Color(0xFF3E382E),
),
),
Text(
_fmt(ex.value),
style: const TextStyle(
fontSize: 16,
fontWeight: FontWeight.w700,
color: Color(0xFF3E382E),
),
),
],
),
),
),
],
],
const SizedBox(height: 24),
],
),
),
],
),
),
);
},
);
}
}
class QiblaBeamPainter extends CustomPainter {
final String lang;
final double angleDeg;
final bool aligned;
final String distText;
final String altText;
final String guideText;
QiblaBeamPainter({
required this.lang,
required this.angleDeg,
required this.aligned,
required this.distText,
required this.altText,
required this.guideText,
});
@override
void paint(Canvas canvas, Size size) {
final c = Offset(size.width / 2, size.height / 2 + 4);
const r = 92.0;
final rad = angleDeg * math.pi / 180.0;
canvas.save();
canvas.translate(c.dx, c.dy);
canvas.rotate(rad);
final beam = Path()
..moveTo(-12, 0)
..lineTo(-185, -400)
..lineTo(185, -400)
..lineTo(12, 0)
..close();
canvas.drawPath(
beam,
Paint()
..shader = LinearGradient(
begin: Alignment.bottomCenter,
end: Alignment.topCenter,
colors: [
Colors.white.withValues(alpha: aligned ? 0.72 : 0.52),
Colors.white.withValues(alpha: 0.0),
],
).createShader(const Rect.fromLTWH(-185, -400, 370, 400)),
);
canvas.restore();
canvas.drawCircle(
c,
r,
Paint()
..color = Colors.white.withValues(alpha: aligned ? 0.90 : 0.60)
..style = PaintingStyle.stroke
..strokeWidth = 1.6,
);
final kCenter = Offset(c.dx, c.dy - r);
canvas.drawCircle(
kCenter,
20,
Paint()
..color = Colors.black.withValues(alpha: 0.08)
..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
);
canvas.drawCircle(kCenter, 19, Paint()..color = Colors.white);
_drawNusukKaabaWireframe(canvas, kCenter);
canvas.save();
canvas.translate(c.dx, c.dy);
canvas.rotate(rad);
final arrow = Path()
..moveTo(0, -21)
..lineTo(15, 13)
..lineTo(0, 6)
..lineTo(-15, 13)
..close();
canvas.drawPath(arrow, Paint()..color = Colors.white);
final dashPaint = Paint()
..color = Colors.white.withValues(alpha: 0.65)
..strokeWidth = 2.0
..strokeCap = StrokeCap.round;
for (double y = 34; y <= r - 12; y += 9) {
canvas.drawLine(Offset(0, y), Offset(0, y + 4), dashPaint);
}
canvas.drawCircle(const Offset(0, r), 7.5, Paint()..color = Colors.white);
canvas.drawCircle(
const Offset(0, r),
5.5,
Paint()
..color = aligned ? const Color(0xFF2E9E5B) : const Color(0xFFC99B3B),
);
canvas.restore();
_drawArcText(
canvas,
c,
r + 16,
distText,
startAngle: 2.68,
clockwise: true,
color: const Color(0xFF3E382E),
fontSize: 11.5,
prefixKaaba: true,
);
_drawArcText(
canvas,
c,
r + 16,
altText,
startAngle: -0.68,
clockwise: true,
color: const Color(0xFF3E382E),
fontSize: 11.5,
prefixWave: true,
);
_drawArcText(
canvas,
c,
r - 16,
guideText,
startAngle: 2.08,
clockwise: false,
color: const Color(0xFFC99B3B),
fontSize: 12.5,
);
}
void _drawNusukKaabaWireframe(Canvas canvas, Offset center) {
final stroke = Paint()
..color = const Color(0xFF1A1816)
..style = PaintingStyle.stroke
..strokeWidth = 1.15
..strokeJoin = StrokeJoin.round;
final cx = center.dx;
final cy = center.dy;
const dx = 9.5;
const dy = 3.8;
final top = Path()
..moveTo(cx, cy - 11.5)
..lineTo(cx + dx, cy - 11.5 + dy)
..lineTo(cx, cy - 11.5 + dy * 2)
..lineTo(cx - dx, cy - 11.5 + dy)
..close();
canvas.drawPath(top, stroke);
canvas.drawLine(
Offset(cx - dx, cy - 11.5 + dy), Offset(cx - dx, cy + 7.5), stroke);
canvas.drawLine(
Offset(cx, cy - 11.5 + dy * 2), Offset(cx, cy + 11.2), stroke);
canvas.drawLine(
Offset(cx + dx, cy - 11.5 + dy), Offset(cx + dx, cy + 7.5), stroke);
for (final offset in [4.2, 8.2, 11.5]) {
final yMid = cy - 11.5 + dy * 2 + offset;
final ySide = cy - 11.5 + dy + offset;
final band = Path()
..moveTo(cx - dx, ySide)
..lineTo(cx, yMid)
..lineTo(cx + dx, ySide);
canvas.drawPath(band, stroke);
}
}
void _drawArcText(
Canvas canvas,
Offset center,
double radius,
String text, {
required double startAngle,
required bool clockwise,
required Color color,
required double fontSize,
bool prefixKaaba = false,
bool prefixWave = false,
}) {
final isAr = lang == 'ar';
if (isAr) {
final tp = TextPainter(
text: TextSpan(
text: text,
style: TextStyle(
fontSize: fontSize, fontWeight: FontWeight.w700, color: color),
),
textDirection: TextDirection.rtl,
)..layout();
final posAngle = clockwise ? startAngle + 0.45 : startAngle - 0.50;
canvas.save();
canvas.translate(
center.dx + radius * math.cos(posAngle),
center.dy + radius * math.sin(posAngle),
);
canvas.rotate(posAngle + (clockwise ? math.pi / 2 : -math.pi / 2));
tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
canvas.restore();
return;
}
double currentAngle = startAngle;
final dir = clockwise ? 1.0 : -1.0;
if (prefixKaaba || prefixWave) {
final ix = center.dx + (radius + 2) * math.cos(currentAngle - 0.14);
final iy = center.dy + (radius + 2) * math.sin(currentAngle - 0.14);
canvas.save();
canvas.translate(ix, iy);
canvas.rotate(currentAngle - 0.14 + math.pi / 2);
final p = Paint()
..color = color
..style = PaintingStyle.stroke
..strokeWidth = 1.2;
if (prefixKaaba) {
canvas.drawRect(const Rect.fromLTWH(-5, -5, 10, 10), p);
canvas.drawLine(const Offset(-5, -2), const Offset(5, -2), p);
} else {
final w = Path()
..moveTo(-6, 3)
..quadraticBezierTo(-2, -5, 2, 1)
..quadraticBezierTo(4, 4, 6, 1);
canvas.drawPath(w, p);
}
canvas.restore();
}
for (int i = 0; i < text.length; i++) {
final ch = text[i];
final tp = TextPainter(
text: TextSpan(
text: ch,
style: TextStyle(
fontSize: fontSize, fontWeight: FontWeight.w600, color: color),
),
textDirection: TextDirection.ltr,
)..layout();
final step = (tp.width + 0.6) / radius;
final theta = currentAngle + dir * (step / 2);
canvas.save();
canvas.translate(
center.dx + radius * math.cos(theta),
center.dy + radius * math.sin(theta),
);
canvas.rotate(theta + (clockwise ? math.pi / 2 : -math.pi / 2));
tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
canvas.restore();
currentAngle += dir * step;
}
}
@override
bool shouldRepaint(covariant QiblaBeamPainter old) => true;
}
