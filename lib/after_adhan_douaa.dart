import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AfterAdhanDouaaBanner extends StatefulWidget {
  final PrayerTimes? prayers;
  final DateTime now;
  final String lang;
  final bool isAdhanPlaying;

  const AfterAdhanDouaaBanner({
    super.key,
    required this.prayers,
    required this.now,
    required this.lang,
    this.isAdhanPlaying = false,
  });

  @override
  State<AfterAdhanDouaaBanner> createState() => _AfterAdhanDouaaBannerState();
}

class _AfterAdhanDouaaBannerState extends State<AfterAdhanDouaaBanner>
    with SingleTickerProviderStateMixin {
  late final ScrollController _scrollController;
  late final AnimationController _ticker;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..addListener(_onTick);
    _ticker.repeat();
  }

  void _onTick() {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    if (max <= 0) return;
    final next = _scrollController.offset + 0.65;
    if (next >= max) {
      _scrollController.jumpTo(0);
    } else {
      _scrollController.jumpTo(next);
    }
  }

  @override
  void dispose() {
    _ticker.removeListener(_onTick);
    _ticker.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String? _activePrayerLabel() {
    final p = widget.prayers;
    if (p == null) return widget.isAdhanPlaying ? _prayerName('adhan') : null;

    final list = <MapEntry<String, DateTime>>[
      MapEntry('fajr', p.fajr),
      MapEntry('dhuhr', p.dhuhr),
      MapEntry('asr', p.asr),
      MapEntry('maghrib', p.maghrib),
      MapEntry('isha', p.isha),
    ];

    for (final item in list.reversed) {
      final diff = widget.now.difference(item.value);
      if (!diff.isNegative && diff.inMinutes < 30) {
        return _prayerName(item.key);
      }
    }
    if (widget.isAdhanPlaying) {
      return _prayerName('adhan');
    }
    return null;
  }

  String _prayerName(String key) {
    final l = widget.lang;
    const names = {
      'fajr': {'ar': 'الفجر', 'fr': 'Fajr', 'en': 'Fajr'},
      'dhuhr': {'ar': 'الظهر', 'fr': 'Dhuhr', 'en': 'Dhuhr'},
      'asr': {'ar': 'العصر', 'fr': 'Asr', 'en': 'Asr'},
      'maghrib': {'ar': 'المغرب', 'fr': 'Maghrib', 'en': 'Maghrib'},
      'isha': {'ar': 'العشاء', 'fr': 'Isha', 'en': 'Isha'},
      'adhan': {'ar': 'الأذان', 'fr': 'Adhan', 'en': 'Adhan'},
    };
    return names[key]?[l] ?? names[key]?['ar'] ?? '';
  }

  String _douaaText(String prayerLabel) {
    if (widget.lang == 'ar') {
      return '🤲 دعاء بعد أذان $prayerLabel : « اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلَاةِ الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ، وَابْعَثْهُ مَقَامًا مَحْمُودًا الَّذِي وَعَدْتَهُ • رَبَّنَا تَقَبَّلْ مِنَّا صَلَاتَنَا وَدُعَاءَنَا إِنَّكَ أَنْتَ السَّمِيعُ الْعَلِيمُ »      ✦      ';
    }
    if (widget.lang == 'en') {
      return '🤲 Douaa after $prayerLabel Adhan: “O Allah, Lord of this perfect call and established prayer, grant Muhammad the Waseelah and superiority, and raise him to the praised station You have promised him. Our Lord, accept our prayer and supplication.”      ✦      ';
    }
    return '🤲 Douaa après l’Adhan de $prayerLabel : « Ô Allah, Seigneur de cet appel parfait et de la prière que l’on va accomplir, accorde à Muhammad la Waseelah et l’excellence, et ressuscite-le au rang loué que Tu lui as promis. Seigneur, accepte notre prière et nos invocations. »      ✦      ';
  }

  @override
  Widget build(BuildContext context) {
    final prayerLabel = _activePrayerLabel();
    if (prayerLabel == null) {
      return const SizedBox.shrink();
    }

    final isAr = widget.lang == 'ar';
    final text = _douaaText(prayerLabel);
    final style = isAr
        ? GoogleFonts.reemKufi(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1F3A34),
          )
        : const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1F3A34),
          );

    return Container(
      height: 36,
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(18, 4, 18, 6),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFC99B3B).withValues(alpha: 0.22),
            const Color(0xFF1F5C4D).withValues(alpha: 0.14),
            const Color(0xFFC99B3B).withValues(alpha: 0.22),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFC99B3B).withValues(alpha: 0.65),
          width: 1.1,
        ),
      ),
      child: Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: ListView.builder(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 40,
          itemBuilder: (context, index) => Container(
            alignment: Alignment.center,
            child: Text(
              text,
              maxLines: 1,
              softWrap: false,
              style: style,
            ),
          ),
        ),
      ),
    );
  }
}
