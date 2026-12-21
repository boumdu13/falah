import 'dart:async';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_qiblah/flutter_qiblah.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

enum PrayerAlertMode { adhan, beep, mute }

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  await NotificationService.init();
  final prefs = await SharedPreferences.getInstance();
  final savedLang = prefs.getString('app_lang') ?? 'ar';
  runApp(FalahApp(initialLang: savedLang));
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    await _notifications.initialize(
      settings: const InitializationSettings(
        iOS: iosSettings,
        android: androidSettings,
      ),
    );
  }

  static Future<void> schedulePrayerNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    required PrayerAlertMode mode,
    required String muezzinId,
  }) async {
    if (mode == PrayerAlertMode.mute || scheduledTime.isBefore(DateTime.now())) {
      return;
    }
    await _notifications.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(scheduledTime, tz.local),
      notificationDetails: NotificationDetails(
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
          sound: mode == PrayerAlertMode.adhan ? 'adhan_$muezzinId.caf' : null,
        ),
        android: const AndroidNotificationDetails(
          'falah_adhan_channel',
          'Adhan Notifications',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  static Future<void> cancelAll() async => _notifications.cancelAll();
}

class AppStrings {
  static const Map<String, Map<String, String>> values = {
    'ar': {
      'appName': 'فلاح',
      'nextPrayer': 'الصلاة القادمة',
      'in': 'بعد',
      'toKaaba': 'كم إلى الكعبة',
      'fajr': 'الفجر',
      'sunrise': 'الشروق',
      'dhuhr': 'الظهر',
      'asr': 'العصر',
      'maghrib': 'المغرب',
      'isha': 'العشاء',
      'extraTimes': 'مواقيت إضافية',
      'duha': 'الضحى',
      'midnight': 'منتصف الليل',
      'lastThird': 'الثلث الأخير من الليل',
      'quote': '« أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ »',
      'locating': 'جاري تحديد الموقع...',
      'defaultCity': 'تلمسان، الجزائر',
      'modeAdhan': 'أذان',
      'modeBeep': 'تنبيه',
      'modeMute': 'صامت',
      'makkah': 'مكة المكرمة',
      'madinah': 'المدينة المنورة',
      'aqsa': 'المسجد الأقصى',
      'playAdhan': 'سماع الأذان',
      'stopAdhan': 'إيقاف الصوت',
      'testAlarm': 'اختبار (5ث)',
      'testScheduled': 'اقفل الهاتف الآن، سيؤذن بعد 5 ثوانٍ',
      'iqama': 'الإقامة',
      'moonNew': 'محاق (هلال جديد)',
      'moonWaxingCrescent': 'هلال متزايد',
      'moonFirstQuarter': 'تربيع أول',
      'moonWaxingGibbous': 'أحدب متزايد',
      'moonFull': 'بدر مكتمل',
      'moonWaningGibbous': 'أحدب متناقص',
      'moonLastQuarter': 'تربيع أخير',
      'moonWaningCrescent': 'هلال متناقص',
    },
    'fr': {
      'appName': 'Falah',
      'nextPrayer': 'PROCHAINE PRIÈRE',
      'in': 'dans',
      'toKaaba': 'km vers la Kaaba',
      'fajr': 'Fajr',
      'sunrise': 'Lever du soleil',
      'dhuhr': 'Dhuhr',
      'asr': 'Asr',
      'maghrib': 'Maghrib',
      'isha': 'Isha',
      'extraTimes': 'Horaires supplémentaires',
      'duha': 'Duha',
      'midnight': 'Minuit',
      'lastThird': 'Dernier tiers de la nuit',
      'quote': 'La sérénité commence par la louange d’Allah',
      'locating': 'Localisation GPS...',
      'defaultCity': 'Tlemcen, Algérie',
      'modeAdhan': 'Adhan',
      'modeBeep': 'Bip',
      'modeMute': 'Muet',
      'makkah': 'La Mecque',
      'madinah': 'Médine',
      'aqsa': 'Al-Aqsa',
      'playAdhan': 'Écouter l’Adhan',
      'stopAdhan': 'Arrêter le son',
      'testAlarm': 'Test (5s)',
      'testScheduled': 'Verrouillez l’iPhone : Adhan dans 5 sec',
      'iqama': 'Iqama',
      'moonNew': 'Nouvelle lune',
      'moonWaxingCrescent': 'Premier croissant',
      'moonFirstQuarter': 'Premier quartier',
      'moonWaxingGibbous': 'Gibbeuse croissante',
      'moonFull': 'Pleine lune',
      'moonWaningGibbous': 'Gibbeuse décroissante',
      'moonLastQuarter': 'Dernier quartier',
      'moonWaningCrescent': 'Dernier croissant',
    },
    'en': {
      'appName': 'Falah',
      'nextPrayer': 'NEXT PRAYER',
      'in': 'in',
      'toKaaba': 'km to Kaaba',
      'fajr': 'Fajr',
      'sunrise': 'Sunrise',
      'dhuhr': 'Dhuhr',
      'asr': 'Asr',
      'maghrib': 'Maghrib',
      'isha': 'Isha',
      'extraTimes': 'Additional times',
      'duha': 'Duha',
      'midnight': 'Midnight',
      'lastThird': 'Last third of night',
      'quote': 'Verily, in the remembrance of Allah do hearts find rest',
      'locating': 'Locating GPS...',
      'defaultCity': 'Tlemcen, Algeria',
      'modeAdhan': 'Adhan',
      'modeBeep': 'Beep',
      'modeMute': 'Mute',
      'makkah': 'Makkah',
      'madinah': 'Madinah',
      'aqsa': 'Al-Aqsa',
      'playAdhan': 'Play Adhan',
      'stopAdhan': 'Stop Audio',
      'testAlarm': 'Test (5s)',
      'testScheduled': 'Lock iPhone now: Adhan in 5s',
      'iqama': 'Iqama',
      'moonNew': 'New Moon',
      'moonWaxingCrescent': 'Waxing Crescent',
      'moonFirstQuarter': 'First Quarter',
      'moonWaxingGibbous': 'Waxing Gibbous',
      'moonFull': 'Full Moon',
      'moonWaningGibbous': 'Waning Gibbous',
      'moonLastQuarter': 'Last Quarter',
      'moonWaningCrescent': 'Waning Crescent',
    },
  };

  static String t(String lang, String key) =>
      values[lang]?[key] ?? values['ar']![key]!;
}

class FalahApp extends StatefulWidget {
  final String initialLang;
  const FalahApp({super.key, required this.initialLang});

  @override
  State<FalahApp> createState() => _FalahAppState();
}

class _FalahAppState extends State<FalahApp> {
  late String _lang;

  @override
  void initState() {
    super.initState();
    _lang = widget.initialLang;
  }

  Future<void> _changeLanguage(String newLang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_lang', newLang);
    setState(() => _lang = newLang);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = _lang == 'ar';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Falah',
      locale: Locale(_lang),
      supportedLocales: const [Locale('ar'), Locale('fr'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFAF9F6),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD4AF37),
          primary: const Color(0xFFD4AF37),
        ),
        fontFamily: isArabic
            ? GoogleFonts.reemKufi().fontFamily
            : GoogleFonts.plusJakartaSans().fontFamily,
      ),
      home: FalahHomeScreen(
        lang: _lang,
        onLanguageChanged: _changeLanguage,
      ),
    );
  }
}

class FalahHomeScreen extends StatefulWidget {
  final String lang;
  final ValueChanged<String> onLanguageChanged;

  const FalahHomeScreen({
    super.key,
    required this.lang,
    required this.onLanguageChanged,
  });

  @override
  State<FalahHomeScreen> createState() => _FalahHomeScreenState();
}

class _FalahHomeScreenState extends State<FalahHomeScreen> {
  static const _geoChannel = MethodChannel('com.falah/geocoder');
  static const _audioChannel = MethodChannel('com.falah/audio');
  Coordinates _coords = Coordinates(34.8828, -1.3167);
  String _cityName = '';
  String _selectedMuezzin = 'aqsa';
  PrayerTimes? _prayerTimes;
  SunnahTimes? _sunnahTimes;
  Timer? _countdownTimer;
  Duration _remaining = Duration.zero;
  bool _showExtra = false;
  bool _isPreviewPlaying = false;

  final Map<Prayer, PrayerAlertMode> _alertModes = {
    Prayer.fajr: PrayerAlertMode.adhan,
    Prayer.sunrise: PrayerAlertMode.mute,
    Prayer.dhuhr: PrayerAlertMode.adhan,
    Prayer.asr: PrayerAlertMode.adhan,
    Prayer.maghrib: PrayerAlertMode.adhan,
    Prayer.isha: PrayerAlertMode.adhan,
  };

  double scaleSize(BuildContext context, double size) {
    final shortest = MediaQuery.of(context).size.shortestSide;
    final factor = shortest >= 600 ? 1.50 : 1.22;
    return size * factor;
  }

  @override
  void initState() {
    super.initState();
    _cityName = AppStrings.t(widget.lang, 'locating');
    _loadSavedMuezzin();
    _calculatePrayers();
    _initLocation();
    _audioChannel.setMethodCallHandler((call) async {
      if (call.method == 'onAdhanFinished' && mounted) {
        setState(() => _isPreviewPlaying = false);
      }
    });
    _startTimer();
  }

  Future<void> _loadSavedMuezzin() async {

final prefs = await SharedPreferences.getInstance();
final saved = prefs.getString('selected_muezzin') ?? 'aqsa';
if (mounted) {
setState(() => _selectedMuezzin = saved);
}
}
@override
void didUpdateWidget(covariant FalahHomeScreen oldWidget) {
super.didUpdateWidget(oldWidget);
if (oldWidget.lang != widget.lang) {
_resolveCityName(_coords.latitude, _coords.longitude);
_scheduleAllNotifications();
}
}
@override
void dispose() {
_countdownTimer?.cancel();
super.dispose();
}
Future _initLocation() async {
try {
bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
if (!serviceEnabled) {
setState(() => _cityName = AppStrings.t(widget.lang, 'defaultCity'));
return;
}
LocationPermission permission = await Geolocator.checkPermission();
if (permission == LocationPermission.denied) {
permission = await Geolocator.requestPermission();
}
if (permission == LocationPermission.denied ||
permission == LocationPermission.deniedForever) {
setState(() => _cityName = AppStrings.t(widget.lang, 'defaultCity'));
return;
}
final pos = await Geolocator.getCurrentPosition(
locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
);
setState(() {
_coords = Coordinates(pos.latitude, pos.longitude);
_calculatePrayers();
});
await _resolveCityName(pos.latitude, pos.longitude);
} catch (e) {
setState(() => _cityName = AppStrings.t(widget.lang, 'defaultCity'));
}
}
Future _resolveCityName(double lat, double lon) async {
try {
final resolved = await _geoChannel.invokeMethod('reverseGeocode', {
'lat': lat,
'lon': lon,
'lang': widget.lang,
});
setState(() {
_cityName = (resolved != null && resolved.isNotEmpty)
? resolved
: AppStrings.t(widget.lang, 'defaultCity');
});
} catch (e) {
setState(() => _cityName = AppStrings.t(widget.lang, 'defaultCity'));
}
}
void _calculatePrayers() {
final params = CalculationMethod.muslim_world_league.getParameters();
params.madhab = Madhab.shafi;
final date = DateComponents.from(DateTime.now());
setState(() {
_prayerTimes = PrayerTimes(_coords, date, params);
_sunnahTimes = SunnahTimes(_prayerTimes!);
});
_scheduleAllNotifications();
}
int _iqamaOffsetMinutes(Prayer prayer) {
return switch (prayer) {
Prayer.fajr => 20,
Prayer.dhuhr => 15,
Prayer.asr => 15,
Prayer.maghrib => 10,
Prayer.isha => 15,
_ => 0,
};
}
Future _scheduleTestAdhan5s() async {
HapticFeedback.heavyImpact();
final triggerTime = DateTime.now().add(const Duration(seconds: 5));
await NotificationService.schedulePrayerNotification(
id: 999,
title:
'${AppStrings.t(widget.lang, 'appName')} • ${AppStrings.t(widget.lang, _selectedMuezzin)}',
body: AppStrings.t(widget.lang, 'nextPrayer'),
scheduledTime: triggerTime,
mode: PrayerAlertMode.adhan,
muezzinId: _selectedMuezzin,
);
if (mounted) {
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
backgroundColor: const Color(0xFF2E8B57),
content: Text(
AppStrings.t(widget.lang, 'testScheduled'),
style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
),
),
);
}
}
Future _scheduleAllNotifications() async {
await NotificationService.cancelAll();
final params = CalculationMethod.muslim_world_league.getParameters();
params.madhab = Madhab.shafi;
final now = DateTime.now();
for (int dayOffset = 0; dayOffset < 5; dayOffset++) {
final targetDate = DateComponents.from(now.add(Duration(days: dayOffset)));
final pt = PrayerTimes(_coords, targetDate, params);
final map = {
1: MapEntry(Prayer.fajr, pt.fajr),
2: MapEntry(Prayer.sunrise, pt.sunrise),
3: MapEntry(Prayer.dhuhr, pt.dhuhr),
4: MapEntry(Prayer.asr, pt.asr),
5: MapEntry(Prayer.maghrib, pt.maghrib),
6: MapEntry(Prayer.isha, pt.isha),
};
for (final entry in map.entries) {
final prayer = entry.value.key;
final time = entry.value.value;
final mode = _alertModes[prayer] ?? PrayerAlertMode.mute;
final name = AppStrings.t(widget.lang, prayer.name);
if (mode != PrayerAlertMode.mute && time.isAfter(now)) {
await NotificationService.schedulePrayerNotification(
id: dayOffset * 20 + entry.key,
title: '${AppStrings.t(widget.lang, 'appName')} • $name',
body: name,
scheduledTime: time,
mode: mode,
muezzinId: _selectedMuezzin,
);
}
final iqamaMins = _iqamaOffsetMinutes(prayer);
if (iqamaMins > 0 && mode != PrayerAlertMode.mute) {
final iqamaTime = time.add(Duration(minutes: iqamaMins));
if (iqamaTime.isAfter(now)) {
await NotificationService.schedulePrayerNotification(
id: dayOffset * 20 + entry.key + 10,
title: '${AppStrings.t(widget.lang, 'iqama')} • $name',
body:
'${AppStrings.t(widget.lang, 'iqama')} $name (${_format24h(iqamaTime)})',
scheduledTime: iqamaTime,
mode: PrayerAlertMode.beep,
muezzinId: _selectedMuezzin,
);
}
}
}
}
}
void _cycleAlertMode(Prayer prayer) {
final current = _alertModes[prayer] ?? PrayerAlertMode.adhan;
final next = switch (current) {
PrayerAlertMode.adhan => PrayerAlertMode.beep,
PrayerAlertMode.beep => PrayerAlertMode.mute,
PrayerAlertMode.mute => PrayerAlertMode.adhan,
};
if (next == PrayerAlertMode.beep) {
SystemSound.play(SystemSoundType.click);
HapticFeedback.mediumImpact();
} else if (next == PrayerAlertMode.adhan) {
HapticFeedback.lightImpact();
}
setState(() => _alertModes[prayer] = next);
_scheduleAllNotifications();
}
String _assetForMuezzin(String id) {
return switch (id) {
'makkah' => 'assets/audio/adhan_makkah.mp3',
'madinah' => 'assets/audio/adhan_madinah.mp3',
'aqsa' => 'assets/audio/adhan_aqsa.mp3',
_ => 'assets/audio/adhan_aqsa.mp3',
};
}
Future _togglePreviewAdhan() async {
HapticFeedback.mediumImpact();
if (_isPreviewPlaying) {
await _audioChannel.invokeMethod('stopAdhan');
if (mounted) setState(() => _isPreviewPlaying = false);
} else {
try {
final ok = await _audioChannel.invokeMethod('playAdhan', {
'asset': _assetForMuezzin(_selectedMuezzin),
});
if (mounted) setState(() => _isPreviewPlaying = (ok == true));
} catch (e) {
if (mounted) {
setState(() => _isPreviewPlaying = false);
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Erreur audio: $e')),
);
}
}
}
}
Future _selectMuezzin(String id) async {
HapticFeedback.selectionClick();
setState(() => _selectedMuezzin = id);
final prefs = await SharedPreferences.getInstance();
await prefs.setString('selected_muezzin', id);
await _scheduleAllNotifications();
try {
final ok = await _audioChannel.invokeMethod('playAdhan', {
'asset': _assetForMuezzin(id),
});
if (mounted) setState(() => _isPreviewPlaying = (ok == true));
} catch (e) {
if (mounted) {
setState(() => _isPreviewPlaying = false);
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Erreur audio: $e')),
);
}
}
}
void _startTimer() {
_countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
if (_prayerTimes == null) return;
final now = DateTime.now();
var next = _prayerTimes!.nextPrayer();
DateTime? nextTime = _prayerTimes!.timeForPrayer(next);
if (next == Prayer.none || nextTime == null) {
final tomorrow = DateComponents.from(now.add(const Duration(days: 1)));
final params = CalculationMethod.muslim_world_league.getParameters();
nextTime = PrayerTimes(_coords, tomorrow, params).fajr;
}
setState(() {
_remaining = nextTime!.difference(now);
});
});
}
double _distanceToKaabaKm() {
const kaabaLat = 21.4225 * math.pi / 180;
const kaabaLon = 39.8262 * math.pi / 180;
final lat1 = _coords.latitude * math.pi / 180;
final lon1 = _coords.longitude * math.pi / 180;
final dLat = kaabaLat - lat1;
final dLon = kaabaLon - lon1;
final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
math.cos(lat1) *
math.cos(kaabaLat) *
math.sin(dLon / 2) *
math.sin(dLon / 2);
return 6371 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}
String _format24h(DateTime dt) {
final h = dt.hour.toString().padLeft(2, '0');
final m = dt.minute.toString().padLeft(2, '0');
return '$h:$m';
}
String _formatCountdown(Duration d) {
if (d.isNegative) return '00:00:00';
final h = d.inHours.toString().padLeft(2, '0');
final m = (d.inMinutes % 60).toString().padLeft(2, '0');
final s = (d.inSeconds % 60).toString().padLeft(2, '0');
return '$h:$m:$s';
}
String _moonPhaseName(String lang, int hijriDay) {
if (hijriDay == 1 || hijriDay >= 30) return AppStrings.t(lang, 'moonNew');
if (hijriDay <= 6) return AppStrings.t(lang, 'moonWaxingCrescent');
if (hijriDay <= 8) return AppStrings.t(lang, 'moonFirstQuarter');
if (hijriDay <= 13) return AppStrings.t(lang, 'moonWaxingGibbous');
if (hijriDay <= 16) return AppStrings.t(lang, 'moonFull');
if (hijriDay <= 21) return AppStrings.t(lang, 'moonWaningGibbous');
if (hijriDay <= 23) return AppStrings.t(lang, 'moonLastQuarter');
return AppStrings.t(lang, 'moonWaningCrescent');
}
@override
Widget build(BuildContext context) {
final lang = widget.lang;
HijriCalendar.setLocal(lang == 'ar' ? 'ar' : 'en');
final hijri = HijriCalendar.now();
final double lunarAge = (hijri.hDay % 30) / 30.0;
final int illuminationPct =
((1 - math.cos(lunarAge * 2 * math.pi)) / 2 * 100).round();
Prayer nextPrayerEnum = _prayerTimes?.nextPrayer() ?? Prayer.fajr;
if (nextPrayerEnum == Prayer.none) nextPrayerEnum = Prayer.fajr;
final nextPrayerName = AppStrings.t(lang, nextPrayerEnum.name);
final nextPrayerTime = _prayerTimes?.timeForPrayer(nextPrayerEnum);
return Scaffold(
body: SafeArea(
top: false,
child: Column(
children: [
Container(
padding: EdgeInsets.only(
top: MediaQuery.of(context).padding.top + 8,
left: 16,
right: 16,
bottom: 12,
),
decoration: const BoxDecoration(
gradient: LinearGradient(
begin: Alignment.topCenter,
end: Alignment.bottomCenter,
colors: [
Color(0xFFE6B84C),
Color(0xFFF3E2BE),
Color(0xFFFAF9F6),
],
),
),
child: Column(
children: [
Stack(
alignment: Alignment.center,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
ConstrainedBox(
constraints: BoxConstraints(
maxWidth: MediaQuery.of(context).size.width * 0.34,
),
child: GestureDetector(
onTap: _initLocation,
child: Container(
padding: const EdgeInsets.symmetric(
horizontal: 11, vertical: 7),
decoration: BoxDecoration(
color: Colors.white.withValues(alpha: 0.85),
borderRadius: BorderRadius.circular(20),
border: Border.all(
color: const Color(0xFFD4AF37)
.withValues(alpha: 0.45)),
),
child: Row(
mainAxisSize: MainAxisSize.min,
children: [
Icon(Icons.location_on,
size: scaleSize(context, 16),
color: const Color(0xFFB38728)),
const SizedBox(width: 4),
Flexible(
child: Text(
_cityName,
overflow: TextOverflow.ellipsis,
style: TextStyle(
fontSize: scaleSize(context, 13.5),
fontWeight: FontWeight.w700,
color: const Color(0xFF1E1E1E),
),
),
),
],
),
),
),
),
_buildLanguageMenu(context),
],
),
Text(
'فلاح',
style: GoogleFonts.reemKufi(
fontSize: scaleSize(context, 31),
fontWeight: FontWeight.bold,
color: const Color(0xFF8C6614),
),
),
],
),
const SizedBox(height: 8),
_buildQiblaDial(
context, lang, nextPrayerName, nextPrayerTime),
const SizedBox(height: 10),
_buildMuezzinBar(context, lang),
const SizedBox(height: 6),
Text(
AppStrings.t(lang, 'quote'),
textAlign: TextAlign.center,
style: TextStyle(
fontSize: scaleSize(context, 15),
color: const Color(0xFF6E5A30),
fontWeight: FontWeight.w700,
),
),
],
),
),
Expanded(
child: SingleChildScrollView(
padding: const EdgeInsets.symmetric(horizontal: 16),
child: Column(
children: [
Container(
width: double.infinity,
padding: const EdgeInsets.symmetric(
horizontal: 16, vertical: 14),
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(18),
border: Border.all(
color: const Color(0xFFD4AF37)
.withValues(alpha: 0.3)),
),
child: Row(
children: [
SizedBox(
width: scaleSize(context, 46),
height: scaleSize(context, 46),
child: CustomPaint(
painter: MoonPhasePainter(phase: lunarAge),
),
),
const SizedBox(width: 14),
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
hijri.toFormat('dd MMMM yyyy'),
style: TextStyle(
fontSize: scaleSize(context, 18.5),
color: const Color(0xFFB38728),
fontWeight: FontWeight.bold,
),
),
Text(
'${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year} • ${_moonPhaseName(lang, hijri.hDay)} ($illuminationPct%)',
style: TextStyle(
fontSize: scaleSize(context, 15),
fontWeight: FontWeight.w600,
color: const Color(0xFF4A463F),
),
),
],
),
),
],
),
),
const SizedBox(height: 12),
if (_prayerTimes != null) ...[
_buildPrayerTile(context, Prayer.fajr,
_prayerTimes!.fajr, nextPrayerEnum),
_buildPrayerTile(context, Prayer.sunrise,
_prayerTimes!.sunrise, nextPrayerEnum),
_buildPrayerTile(context, Prayer.dhuhr,
_prayerTimes!.dhuhr, nextPrayerEnum),
_buildPrayerTile(context, Prayer.asr,
_prayerTimes!.asr, nextPrayerEnum),
_buildPrayerTile(context, Prayer.maghrib,
_prayerTimes!.maghrib, nextPrayerEnum),
_buildPrayerTile(context, Prayer.isha,
_prayerTimes!.isha, nextPrayerEnum),
],
TextButton.icon(
onPressed: () =>
setState(() => _showExtra = !_showExtra),
icon: Icon(
_showExtra
? Icons.keyboard_arrow_up
: Icons.keyboard_arrow_down,
size: scaleSize(context, 26),
color: const Color(0xFF8C6614),
),
label: Text(
AppStrings.t(lang, 'extraTimes'),
style: TextStyle(
color: const Color(0xFF8C6614),
fontSize: scaleSize(context, 17),
fontWeight: FontWeight.w700,
),
),
),
if (_showExtra && _sunnahTimes != null) ...[
_buildSimpleTimeRow(
context,
AppStrings.t(lang, 'duha'),
_prayerTimes!.sunrise.add(const Duration(minutes: 20)),
),
_buildSimpleTimeRow(
context,
AppStrings.t(lang, 'midnight'),
_sunnahTimes!.middleOfTheNight,
),
_buildSimpleTimeRow(
context,
AppStrings.t(lang, 'lastThird'),
_sunnahTimes!.lastThirdOfTheNight,
),
],
const SizedBox(height: 28),
],
),
),
),
],
),
),
);
}
Widget _buildMuezzinBar(BuildContext context, String lang) {
final options = ['aqsa', 'makkah', 'madinah'];
return Container(
width: double.infinity,
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
decoration: BoxDecoration(
color: Colors.white.withValues(alpha: 0.92),
borderRadius: BorderRadius.circular(20),
border: Border.all(
color: const Color(0xFFD4AF37).withValues(alpha: 0.5)),
),
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
GestureDetector(
onTap: _togglePreviewAdhan,
child: Container(
padding:
const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
decoration: BoxDecoration(
color: _isPreviewPlaying
? const Color(0xFF2E8B57)
: const Color(0xFFD4AF37),
borderRadius: BorderRadius.circular(16),
),
child: Row(
mainAxisSize: MainAxisSize.min,
children: [
Icon(
_isPreviewPlaying
? Icons.stop_circle_rounded
: Icons.play_circle_fill_rounded,
color: Colors.white,
size: scaleSize(context, 20),
),
const SizedBox(width: 5),
Text(
AppStrings.t(lang,
_isPreviewPlaying ? 'stopAdhan' : 'playAdhan'),
style: TextStyle(
fontSize: scaleSize(context, 14),
fontWeight: FontWeight.bold,
color: Colors.white,
),
),
],
),
),
),
const SizedBox(width: 8),
GestureDetector(
onTap: _scheduleTestAdhan5s,
child: Container(
padding:
const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
decoration: BoxDecoration(
color: const Color(0xFF2E8B57),
borderRadius: BorderRadius.circular(16),
),
child: Row(
mainAxisSize: MainAxisSize.min,
children: [
Icon(
Icons.notifications_active_rounded,
color: Colors.white,
size: scaleSize(context, 19),
),
const SizedBox(width: 5),
Text(
AppStrings.t(lang, 'testAlarm'),
style: TextStyle(
fontSize: scaleSize(context, 14),
fontWeight: FontWeight.bold,
color: Colors.white,
),
),
],
),
),
),
],
),
const SizedBox(height: 8),
Row(
children: options.map((id) {
final selected = _selectedMuezzin == id;
return Expanded(
child: GestureDetector(
onTap: () => _selectMuezzin(id),
child: Container(
margin: const EdgeInsets.symmetric(horizontal: 3),
padding:
const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
decoration: BoxDecoration(
color: selected
? const Color(0xFF8C6614)
: const Color(0xFFD4AF37).withValues(alpha: 0.14),
borderRadius: BorderRadius.circular(14),
border: Border.all(
color: selected
? const Color(0xFF8C6614)
: const Color(0xFFD4AF37).withValues(alpha: 0.4),
),
),
child: FittedBox(
fit: BoxFit.scaleDown,
child: Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(
selected && _isPreviewPlaying
? Icons.graphic_eq_rounded
: Icons.volume_up_rounded,
size: scaleSize(context, 16),
color: selected
? Colors.white
: const Color(0xFF6E5010),
),
const SizedBox(width: 4),
Text(
AppStrings.t(lang, id),
style: TextStyle(
fontSize: scaleSize(context, 14),
fontWeight: FontWeight.bold,
color: selected
? Colors.white
: const Color(0xFF5A4820),
),
),
],
),
),
),
),
);
}).toList(),
),
],
),
);
}
Widget _buildLanguageMenu(BuildContext context) {
const labels = {'ar': 'عربي', 'fr': 'FR', 'en': 'EN'};
return PopupMenuButton(
onSelected: widget.onLanguageChanged,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
itemBuilder: (BuildContext ctx) => [
PopupMenuItem(
value: 'ar',
child: Text('العربية (Reem Kufi)',
style: TextStyle(fontSize: scaleSize(context, 16)))),
PopupMenuItem(
value: 'fr',
child: Text('Français',
style: TextStyle(fontSize: scaleSize(context, 16)))),
PopupMenuItem(
value: 'en',
child: Text('English',
style: TextStyle(fontSize: scaleSize(context, 16)))),
],
child: Container(
padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
decoration: BoxDecoration(
color: const Color(0xFFD4AF37),
borderRadius: BorderRadius.circular(18),
),
child: Row(
children: [
Icon(Icons.language,
size: scaleSize(context, 18), color: Colors.white),
const SizedBox(width: 4),
Text(
labels[widget.lang] ?? 'عربي',
style: TextStyle(
color: Colors.white,
fontWeight: FontWeight.bold,
fontSize: scaleSize(context, 15),
),
),
],
),
),
);
}
Widget _buildQiblaDial(BuildContext context, String lang,
String nextPrayerName, DateTime? nextPrayerTime) {
final distanceKm = _distanceToKaabaKm().round();
final dialOuter = scaleSize(context, 200);
final dialInner = scaleSize(context, 190);
return StreamBuilder(
stream: FlutterQiblah.qiblahStream,
builder: (context, snapshot) {
final qiblahAngle = snapshot.hasData
? (snapshot.data!.qiblah * (math.pi / 180) * -1)
: 0.0;
final offsetDeg =
snapshot.hasData ? ((snapshot.data!.offset) % 360) : 0.0;
final isAligned = snapshot.hasData &&
(offsetDeg.abs() < 4 || (360 - offsetDeg.abs()) < 4);
if (isAligned) {
HapticFeedback.selectionClick();
}
return Column(
children: [
Text(
'$distanceKm ${AppStrings.t(lang, 'toKaaba')}',
style: TextStyle(
fontSize: scaleSize(context, 15),
fontWeight: FontWeight.w700,
color: const Color(0xFF7D5D18),
),
),
const SizedBox(height: 6),
SizedBox(
width: dialOuter,
height: dialOuter,
child: Stack(
alignment: Alignment.center,
children: [
Container(
width: dialInner,
height: dialInner,
decoration: BoxDecoration(
shape: BoxShape.circle,
color: Colors.white.withValues(alpha: 0.65),
border: Border.all(
color: isAligned
? const Color(0xFF2E8B57)
: const Color(0xFFD4AF37),
width: isAligned ? 3.5 : 2.2,
),
boxShadow: [
BoxShadow(
color:
const Color(0xFFD4AF37).withValues(alpha: 0.25),
blurRadius: 18,
spreadRadius: 2,
),
],
),
),
Transform.rotate(
angle: qiblahAngle,
child: Align(
alignment: Alignment.topCenter,
child: Container(
padding: const EdgeInsets.all(7),
decoration: BoxDecoration(
color: isAligned
? const Color(0xFF2E8B57)
: const Color(0xFFD4AF37),
shape: BoxShape.circle,
),
child: Icon(
Icons.mosque_rounded,
color: Colors.white,
size: scaleSize(context, 22),
),
),
),
),
Column(
mainAxisSize: MainAxisSize.min,
children: [
Text(
AppStrings.t(lang, 'nextPrayer'),
style: TextStyle(
fontSize: scaleSize(context, 13.5),
letterSpacing: 0.6,
color: const Color(0xFF8C6614),
fontWeight: FontWeight.w700,
),
),
Text(
nextPrayerName,
style: TextStyle(
fontSize: scaleSize(context, 28),
fontWeight: FontWeight.bold,
color: const Color(0xFF1E1E1E),
),
),
if (nextPrayerTime != null)
Text(
_format24h(nextPrayerTime),
style: TextStyle(
fontSize: scaleSize(context, 26),
fontWeight: FontWeight.w800,
color: const Color(0xFFB38728),
),
),
const SizedBox(height: 4),
Container(
padding: const EdgeInsets.symmetric(
horizontal: 12, vertical: 4),
decoration: BoxDecoration(
color:
const Color(0xFFD4AF37).withValues(alpha: 0.2),
borderRadius: BorderRadius.circular(14),
),
child: Text(
'${AppStrings.t(lang, 'in')} ${_formatCountdown(_remaining)}',
style: TextStyle(
fontSize: scaleSize(context, 14.5),
fontWeight: FontWeight.w800,
color: const Color(0xFF6E5010),
),
),
),
],
),
],
),
),
],
);
},
);
}
Widget _buildPrayerTile(
BuildContext context, Prayer prayer, DateTime time, Prayer activePrayer) {
final isNext = prayer == activePrayer;
final mode = _alertModes[prayer] ?? PrayerAlertMode.adhan;
final iqamaMins = _iqamaOffsetMinutes(prayer);
final (IconData iconData, Color iconColor, String modeLabel) = switch (mode) {
PrayerAlertMode.adhan => (
Icons.volume_up_rounded,
const Color(0xFFD4AF37),
AppStrings.t(widget.lang, 'modeAdhan')
),
PrayerAlertMode.beep => (
Icons.notifications_active_rounded,
const Color(0xFF2E8B57),
AppStrings.t(widget.lang, 'modeBeep')
),
PrayerAlertMode.mute => (
Icons.volume_off_rounded,
Colors.grey.shade400,
AppStrings.t(widget.lang, 'modeMute')
),
};
return Container(
margin: const EdgeInsets.only(bottom: 11),
padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(16),
border: Border.all(
color: isNext
? const Color(0xFFD4AF37)
: Colors.grey.withValues(alpha: 0.15),
width: isNext ? 2.2 : 1,
),
boxShadow: isNext
? [
BoxShadow(
color: const Color(0xFFD4AF37).withValues(alpha: 0.2),
blurRadius: 10,
offset: const Offset(0, 4),
)
]
: null,
),
child: Row(
children: [
GestureDetector(
onTap: () => _cycleAlertMode(prayer),
child: Container(
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
decoration: BoxDecoration(
color: iconColor.withValues(alpha: 0.14),
borderRadius: BorderRadius.circular(12),
border: Border.all(color: iconColor.withValues(alpha: 0.45)),
),
child: Row(
mainAxisSize: MainAxisSize.min,
children: [
Icon(iconData, size: scaleSize(context, 22), color: iconColor),
const SizedBox(width: 5),
Text(
modeLabel,
style: TextStyle(
fontSize: scaleSize(context, 13.5),
fontWeight: FontWeight.w700,
color: mode == PrayerAlertMode.mute
? Colors.grey.shade600
: const Color(0xFF1E1E1E),
),
),
],
),
),
),
const SizedBox(width: 12),
Expanded(
child: Text(
AppStrings.t(widget.lang, prayer.name),
style: TextStyle(
fontSize: scaleSize(context, 20),
fontWeight: isNext ? FontWeight.bold : FontWeight.w700,
color: const Color(0xFF1E1E1E),
),
),
),
Column(
crossAxisAlignment: CrossAxisAlignment.end,
children: [
Text(
_format24h(time),
style: TextStyle(
fontSize: scaleSize(context, 21.5),
fontWeight: FontWeight.bold,
color: isNext
? const Color(0xFFB38728)
: const Color(0xFF1E1E1E),
),
),
if (iqamaMins > 0)
Row(
mainAxisSize: MainAxisSize.min,
children: [
Icon(
Icons.notifications_none_rounded,
size: scaleSize(context, 13.5),
color: const Color(0xFF2E8B57),
),
const SizedBox(width: 3),
Text(
'${AppStrings.t(widget.lang, 'iqama')} ${_format24h(time.add(Duration(minutes: iqamaMins)))}',
style: TextStyle(
fontSize: scaleSize(context, 13.5),
fontWeight: FontWeight.w700,
color: const Color(0xFF2E8B57),
),
),
],
),
],
),
],
),
);
}
Widget _buildSimpleTimeRow(
BuildContext context, String label, DateTime time) {
return Padding(
padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
child: Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text(label,
style: TextStyle(
color: const Color(0xFF4A463F),
fontSize: scaleSize(context, 17),
fontWeight: FontWeight.w600)),
Text(_format24h(time),
style: TextStyle(
color: const Color(0xFF1E1E1E),
fontWeight: FontWeight.bold,
fontSize: scaleSize(context, 18))),
],
),
);
}
}
class MoonPhasePainter extends CustomPainter {
final double phase;
MoonPhasePainter({required this.phase});
@override
void paint(Canvas canvas, Size size) {
final center = Offset(size.width / 2, size.height / 2);
final radius = size.width / 2;
final darkPaint = Paint()..color = const Color(0xFF2B2823);
final goldPaint = Paint()..color = const Color(0xFFD4AF37);
final borderPaint = Paint()
..color = const Color(0xFFB38728)
..style = PaintingStyle.stroke
..strokeWidth = 1.5;
canvas.drawCircle(center, radius, darkPaint);
final path = Path();
final isWaxing = phase <= 0.5;
final normalized = isWaxing ? phase * 2 : (1 - phase) * 2;
final sweepOffset = radius * (1 - 2 * normalized);
if (isWaxing) {
path.addArc(
Rect.fromCircle(center: center, radius: radius),
-math.pi / 2,
math.pi,
);
path.arcTo(
Rect.fromCenter(
center: center, width: sweepOffset.abs() * 2, height: radius * 2),
math.pi / 2,
sweepOffset >= 0 ? -math.pi : math.pi,
false,
);
} else {
path.addArc(
Rect.fromCircle(center: center, radius: radius),
math.pi / 2,
math.pi,
);
path.arcTo(
Rect.fromCenter(
center: center, width: sweepOffset.abs() * 2, height: radius * 2),
-math.pi / 2,
sweepOffset >= 0 ? math.pi : -math.pi,
false,
);
}
canvas.drawPath(path, goldPaint);
canvas.drawCircle(center, radius, borderPaint);
}
@override
bool shouldRepaint(covariant MoonPhasePainter oldDelegate) =>
oldDelegate.phase != phase;
}
