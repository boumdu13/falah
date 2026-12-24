import 'package:audioplayers/audioplayers.dart';
import 'dart:async';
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
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

enum PrayerAlertMode { adhan, beep, mute }

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  await NotificationService.init();
  await AudioPlayer.global.setAudioContext(AudioContext(
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: {AVAudioSessionOptions.mixWithOthers},
    ),
  ));
  final prefs = await SharedPreferences.getInstance();
  runApp(FalahApp(
    initialLang: prefs.getString('app_lang') ?? 'fr',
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
          presentSound: true,
          interruptionLevel: InterruptionLevel.timeSensitive,
          sound: soundFile,
        ),
        android: AndroidNotificationDetails(
          'falah_$muezzinId',
          'Falah Adhan',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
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
      'modeAdhan': 'الأذان',
      'makkah': 'مكة المكرمة',
      'madinah': 'المدينة المنورة',
      'aqsa': 'المسجد الأقصى',
      'iqama': 'الإقامة',
      'testLock': 'اختبار الأذان (5 ثوانٍ)',
      'testLockHint': 'اقفل شاشة الآيفون الآن: سيؤذن بعد 5 ثوانٍ',
      'now': 'الوقت الحالي',
      'nextIn': 'المتبقي للصلاة القادمة',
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
      'modeAdhan': 'Muezzin & Adhan',
      'makkah': 'La Mecque',
      'madinah': 'Médine',
      'aqsa': 'Al-Aqsa',
      'iqama': 'Iqama',
      'testLock': 'Tester Adhan (5s)',
      'testLockHint': 'Verrouillez l’iPhone maintenant : Adhan dans 5s',
      'now': 'Heure actuelle',
      'nextIn': 'Prochaine prière dans',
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
      'modeAdhan': 'Muezzin & Adhan',
      'makkah': 'Makkah',
      'madinah': 'Madinah',
      'aqsa': 'Al-Aqsa',
      'iqama': 'Iqama',
      'testLock': 'Test Adhan (5s)',
      'testLockHint': 'Lock your iPhone now: Adhan in 5s',
      'now': 'Current time',
      'nextIn': 'Next prayer in',
    },
  };

  static String t(String lang, String key) =>
      values[lang]?[key] ?? values['fr']![key]!;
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

  @override
  void initState() {
    super.initState();
    _lang = widget.initialLang;
    _scale = widget.initialScale;
  }

  Future<void> _setLang(String v) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('app_lang', v);
    setState(() => _lang = v);
  }

  Future<void> _addScale(double delta) async {
    final next = (_scale + delta).clamp(0.85, 1.30);
    final p = await SharedPreferences.getInstance();
    await p.setDouble('text_scale', next);
    setState(() => _scale = next);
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
      home: FalahSplashScreen(
        nextScreen: FalahHomeScreen(
          lang: _lang,
          onLangChanged: _setLang,
          onScaleDelta: _addScale,
        ),
      ),
    );
  }
}

class FalahSplashScreen extends StatefulWidget {
  final Widget nextScreen;
  const FalahSplashScreen({super.key, required this.nextScreen});

  @override
  State<FalahSplashScreen> createState() => _FalahSplashScreenState();
}

class _FalahSplashScreenState extends State<FalahSplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => widget.nextScreen),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Center(
              child: Image.asset(
                'assets/icon/falah_simple.png',
                width: 220,
                fit: BoxFit.contain,
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Text(
                '© Copyright : Hadj Boumediene Meziane',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF6E6556),
                ),
              ),
            ),
          ],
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

class _FalahHomeScreenState extends State<FalahHomeScreen>
    with WidgetsBindingObserver {
  static const _geoChannel = MethodChannel('com.falah/geocoder');
  static const _nativeAudio = MethodChannel('com.falah/audio');


Coordinates _coords = Coordinates(34.8828, -1.3167);
double _altitude = 773.0;
String _city = '';
String _muezzin = 'aqsa';
bool _iqamaEnabled = true;
bool _isPlaying = false;
bool _wasAligned = false;
bool _isLocating = false;
PrayerTimes? _prayers;
Timer? _timer;
StreamSubscription? _posSub;
final Map<Prayer, PrayerAlertMode> _modes = {
Prayer.fajr: PrayerAlertMode.adhan,
Prayer.sunrise: PrayerAlertMode.mute,
Prayer.dhuhr: PrayerAlertMode.adhan,
Prayer.asr: PrayerAlertMode.adhan,
Prayer.maghrib: PrayerAlertMode.adhan,
Prayer.isha: PrayerAlertMode.adhan,
};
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
_city = AppStrings.t(widget.lang, 'defaultCity');
_loadPrefs();
_recalc();
_initLocation();
_nativeAudio.setMethodCallHandler((call) async {
      if (call.method == 'onAdhanFinished' && mounted) {
        setState(() => _isPlaying = false);
      }
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      final nxt = _nextTarget();
      final diff = nxt.value.difference(DateTime.now()).inSeconds;
      if (diff == 0 && !_isPlaying && (_modes[nxt.key] == PrayerAlertMode.adhan)) {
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
}
}
@override
void dispose() {
WidgetsBinding.instance.removeObserver(this);
_timer?.cancel();
_posSub?.cancel();
    
super.dispose();
}
Future _loadPrefs() async {
final p = await SharedPreferences.getInstance();
if (!mounted) return;
setState(() {
_muezzin = p.getString('selected_muezzin') ?? 'aqsa';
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
_recalc();
});
}
Future _initLocation() async {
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
} catch (e) {}
}
Future _refreshPos() async {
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
} catch (e) {
} finally {
if (mounted) setState(() => _isLocating = false);
}
}
Future _applyPos(Position pos) async {
final p = await SharedPreferences.getInstance();
await p.setDouble('last_lat', pos.latitude);
await p.setDouble('last_lon', pos.longitude);
if (!mounted) return;
setState(() {
_coords = Coordinates(pos.latitude, pos.longitude);
if (pos.altitude != 0) _altitude = pos.altitude;
_recalc();
});
await _resolveCity(pos.latitude, pos.longitude);
}
Future _resolveCity(double lat, double lon) async {
try {
final res = await _geoChannel.invokeMethod('reverseGeocode', {
'lat': lat,
'lon': lon,
'lang': widget.lang,
});
if (!mounted) return;
final clean = (res != null && res.isNotEmpty)
? res.split(',').first.trim()
: AppStrings.t(widget.lang, 'defaultCity');
setState(() => _city = clean);
final p = await SharedPreferences.getInstance();
await p.setString('last_city', clean);
} catch (e) {}
}
void _recalc() {
final params = CalculationMethod.muslim_world_league.getParameters();
params.madhab = Madhab.shafi;
_prayers = PrayerTimes(_coords, DateComponents.from(DateTime.now()), params);
_scheduleAll();
}
Future _scheduleAll() async {
await NotificationService.cancelAll();
final params = CalculationMethod.muslim_world_league.getParameters();
params.madhab = Madhab.shafi;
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
muezzinId: _muezzin,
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
}
Future _test5s() async {
HapticFeedback.mediumImpact();
await NotificationService.schedule(
id: 999,
title: '${AppStrings.t(widget.lang, 'appName')} • ${AppStrings.t(widget.lang, _muezzin)}',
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
Future _toggleAudio() async {
HapticFeedback.mediumImpact();
if (_isPlaying) {
if (mounted) setState(() => _isPlaying = false);
} else {
      if (mounted) setState(() => _isPlaying = true);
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
final params = CalculationMethod.muslim_world_league.getParameters();
params.madhab = Madhab.shafi;
final tom = PrayerTimes(
_coords, DateComponents.from(now.add(const Duration(days: 1))), params);
return MapEntry(Prayer.fajr, tom.fajr);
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
final muezzins = ['aqsa', 'makkah', 'madinah'];
final iqamaChoices = [5, 10, 15, 20, 25, 30, 35, 40, 45];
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
itemExtent: 38,
scrollController: FixedExtentScrollController(
initialItem: muezzins.indexOf(_muezzin).clamp(0, 2),
),
onSelectedItemChanged: (idx) async {
HapticFeedback.selectionClick();
setState(() => _muezzin = muezzins[idx]);
setModal(() {});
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
const SizedBox(width: 10),
Expanded(
child: OutlinedButton.icon(
onPressed: () {
Navigator.pop(ctx);
_test5s();
},
icon: const Icon(Icons.lock_clock_rounded, size: 18),
label: Text(AppStrings.t(lang, 'testLock')),
),
),
],
),
const SizedBox(height: 18),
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
if (norm > 180) norm -= 360;
if (norm < -180) norm += 360;
angle = norm;
aligned = norm.abs() <= 2.5;
if (aligned && !_wasAligned) { HapticFeedback.heavyImpact(); Future.delayed(const Duration(milliseconds: 140), HapticFeedback.mediumImpact); }
_wasAligned = aligned;
}
final guide = !snap.hasData || aligned
? AppStrings.t(lang, 'facingQibla')
: (angle < 0
? AppStrings.t(lang, 'turnLeft')
: AppStrings.t(lang, 'turnRight'));
return Scaffold(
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
onPressed: _openSettingsWheelSheet,
icon: const Icon(Icons.tune_rounded,
color: Color(0xFF2B2823)),
),
],
),
],
),
Text(_city,
style: const TextStyle(
fontSize: 22,
fontWeight: FontWeight.w700,
color: Colors.white)),
Text(AppStrings.t(lang, 'calcMethod'),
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
distText:
'$distKm ${AppStrings.t(lang, 'toKaaba')}',
altText: '$altM ${AppStrings.t(lang, 'aboveSea')}',
guideText: guide,
),
),
),
],
),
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
child: Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(AppStrings.t(lang, 'now'),
style: TextStyle(
fontSize: 12,
color: Colors.grey.shade600)),
Text(
'${_fmt(now)}:${now.second.toString().padLeft(2, '0')}',
style: const TextStyle(
fontSize: 20,
fontWeight: FontWeight.w700),
),
],
),
Column(
crossAxisAlignment: CrossAxisAlignment.end,
children: [
Text(AppStrings.t(lang, target.key.name),
style: const TextStyle(
fontSize: 13,
fontWeight: FontWeight.w700,
color: Color(0xFF8C6614))),
Directionality(textDirection: TextDirection.ltr, child: Text(_fmtHMS(target.value.difference(now)),
style: const TextStyle(
fontSize: 20,
fontWeight: FontWeight.w700,
color: Color(0xFFC99B3B)))),
],
),
],
),
),
const SizedBox(height: 12),
if (_prayers != null)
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
color: isNext
? Colors.white
: Colors.white.withValues(alpha: 0.55),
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
style: const TextStyle(
fontSize: 17,
fontWeight: FontWeight.w600)),
if (iq > 0)
Text(
'${AppStrings.t(lang, 'iqama')} ${_fmt(e.value.add(Duration(minutes: iq)))} (+${iq}m)',
style: const TextStyle(
fontSize: 12,
color: Color(0xFF8C6614))),
],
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
const SizedBox(width: 14),
Text(_fmt(e.value),
style: const TextStyle(
fontSize: 17,
fontWeight: FontWeight.w700)),
],
),
),
);
}),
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

    // 1. Faisceau lumineux rotatif vers la Qibla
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

    // 2. Cercle principal de la boussole
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.white.withValues(alpha: aligned ? 0.90 : 0.60)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // 3. Médaillon Kaaba style Nusuk fixé en haut du cercle (12h)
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

    // 4. Flèche centrale blanche orientée vers la Qibla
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

    // 5. Point doré cerclé de blanc + trait pointillé sur le périmètre (comme Nusuk)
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
      Paint()..color = aligned ? const Color(0xFF2E9E5B) : const Color(0xFFC99B3B),
    );
    canvas.restore();

    // 6. Textes courbés le long de l'arc extérieur (gauche, droite et bas)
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

    // Losange du toit supérieur
    final top = Path()
      ..moveTo(cx, cy - 11.5)
      ..lineTo(cx + dx, cy - 11.5 + dy)
      ..lineTo(cx, cy - 11.5 + dy * 2)
      ..lineTo(cx - dx, cy - 11.5 + dy)
      ..close();
    canvas.drawPath(top, stroke);

    // Arêtes verticales gauche, centre, droite
    canvas.drawLine(Offset(cx - dx, cy - 11.5 + dy), Offset(cx - dx, cy + 7.5), stroke);
    canvas.drawLine(Offset(cx, cy - 11.5 + dy * 2), Offset(cx, cy + 11.2), stroke);
    canvas.drawLine(Offset(cx + dx, cy - 11.5 + dy), Offset(cx + dx, cy + 7.5), stroke);

    // Lignes horizontales en perspective (bandes de la Kiswah et base)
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
      // En arabe, dessiner le bloc complet sans couper les lettres liées
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: color),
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
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, color: color),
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
