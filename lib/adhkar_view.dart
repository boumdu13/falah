import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class DhikrItem {
  final String ar;
  final String translit;
  final String fr;
  final String en;
  final int targetCount;
  final String ref;

  const DhikrItem({
    required this.ar,
    required this.translit,
    required this.fr,
    required this.en,
    required this.targetCount,
    required this.ref,
  });
}

class AdhkarView extends StatefulWidget {
  final String lang;
  final bool isDark;

  const AdhkarView({
    super.key,
    required this.lang,
    this.isDark = false,
  });

  @override
  State<AdhkarView> createState() => _AdhkarViewState();
}

class _AdhkarViewState extends State<AdhkarView> {
  late bool _isMorning;
  late List<int> _remaining;

  @override
  void initState() {
    super.initState();
    _isMorning = DateTime.now().hour < 15;
    _resetCounts();
  }

  List<DhikrItem> get _items => _isMorning ? _morningList : _eveningList;

  void _resetCounts() {
    _remaining = _items.map((e) => e.targetCount).toList();
  }

  void _switchPeriod(bool morning) {
    if (_isMorning == morning) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isMorning = morning;
      _resetCounts();
    });
  }

  Future<void> _tapItem(int index) async {
    if (_remaining[index] <= 0) return;
    setState(() {
      _remaining[index] -= 1;
    });
    if (_remaining[index] == 0) {
      await HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 70));
      await HapticFeedback.mediumImpact();
    } else {
      await HapticFeedback.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.lang == 'ar';
    final bg = widget.isDark ? const Color(0xFF0B1614) : const Color(0xFFF6F1E7);
    final cardBg = widget.isDark ? const Color(0xFF132521) : Colors.white;
    final doneBg = widget.isDark
        ? const Color(0xFF1A3A32).withValues(alpha: 0.65)
        : const Color(0xFF1F5C4D).withValues(alpha: 0.10);
    final textPrimary = widget.isDark ? Colors.white : const Color(0xFF1E1B16);
    final textSecondary = widget.isDark ? Colors.white70 : const Color(0xFF5D564A);
    const gold = Color(0xFFC99B3B);

    final completedCount = _remaining.where((c) => c == 0).length;
    final progress = _items.isEmpty ? 0.0 : completedCount / _items.length;

    final title = isAr
        ? 'أذكار الصباح والمساء'
        : (widget.lang == 'en' ? 'Morning & Evening Adhkar' : 'Invocations Matin & Soir');
    final morningLabel = isAr ? 'أذكار الصباح' : (widget.lang == 'en' ? 'Morning' : 'Matin');
    final eveningLabel = isAr ? 'أذكار المساء' : (widget.lang == 'en' ? 'Evening' : 'Soir');

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textPrimary),
        title: Text(
          title,
          style: isAr
              ? GoogleFonts.reemKufi(fontWeight: FontWeight.w700, color: textPrimary)
              : TextStyle(fontWeight: FontWeight.w700, color: textPrimary),
        ),
        actions: [
          IconButton(
            tooltip: 'Reset',
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(_resetCounts);
            },
            icon: const Icon(Icons.refresh_rounded, color: gold),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: _periodTab(
                    label: morningLabel,
                    icon: Icons.wb_sunny_rounded,
                    selected: _isMorning,
                    isAr: isAr,
                    isDark: widget.isDark,
                    onTap: () => _switchPeriod(true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _periodTab(
                    label: eveningLabel,
                    icon: Icons.nights_stay_rounded,
                    selected: !_isMorning,
                    isAr: isAr,
                    isDark: widget.isDark,
                    onTap: () => _switchPeriod(false),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: gold.withValues(alpha: 0.20),
                valueColor: const AlwaysStoppedAnimation<Color>(gold),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              itemCount: _items.length,
              itemBuilder: (context, idx) {
                final item = _items[idx];
                final rem = _remaining[idx];
                final done = rem == 0;
                final translation = widget.lang == 'en' ? item.en : item.fr;

                return GestureDetector(
                  onTap: () => _tapItem(idx),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: done ? doneBg : cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: done
                            ? const Color(0xFF1F5C4D).withValues(alpha: 0.55)
                            : gold.withValues(alpha: 0.35),
                        width: 1.1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: gold.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                item.ref,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF9A721C),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: done ? const Color(0xFF1F5C4D) : gold,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    done ? Icons.check_rounded : Icons.touch_app_rounded,
                                    size: 14,
                                    color: done ? Colors.white : Colors.black,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    done ? '✓' : '$rem / ${item.targetCount}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: done ? Colors.white : Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(
                            item.ar,
                            textAlign: TextAlign.right,
                            style: GoogleFonts.reemKufi(
                              fontSize: 19,
                              height: 1.75,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                        ),
                        if (!isAr) ...[
                          const SizedBox(height: 10),
                          Text(
                            item.translit,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontStyle: FontStyle.italic,
                              color: gold.withValues(alpha: 0.95),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            translation,
                            style: TextStyle(

fontSize: 13.5,
height: 1.45,
color: textSecondary,
),
),
],
],
),
),
);
},
),
),
],
),
);
}
Widget _periodTab({
required String label,
required IconData icon,
required bool selected,
required bool isAr,
required bool isDark,
required VoidCallback onTap,
}) {
const gold = Color(0xFFC99B3B);
return GestureDetector(
onTap: onTap,
child: AnimatedContainer(
duration: const Duration(milliseconds: 180),
padding: const EdgeInsets.symmetric(vertical: 11),
decoration: BoxDecoration(
color: selected
? gold
: (isDark ? const Color(0xFF132521) : Colors.white.withValues(alpha: 0.85)),
borderRadius: BorderRadius.circular(14),
border: Border.all(color: gold.withValues(alpha: 0.5)),
),
child: Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(
icon,
size: 18,
color: selected ? Colors.black : (isDark ? Colors.white70 : const Color(0xFF5D564A)),
),
const SizedBox(width: 6),
Text(
label,
style: isAr
? GoogleFonts.reemKufi(
fontSize: 15,
fontWeight: FontWeight.w700,
color: selected ? Colors.black : (isDark ? Colors.white : const Color(0xFF1E1B16)),
)
: TextStyle(
fontSize: 14,
fontWeight: FontWeight.w700,
color: selected ? Colors.black : (isDark ? Colors.white : const Color(0xFF1E1B16)),
),
),
],
),
),
);
}
static const List _commonTop = [
DhikrItem(
ar: 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ',
translit: 'Allahu la ilaha illa Huwal-Hayyul-Qayyum, la ta’khudhuhu sinatun wa la nawm...',
fr: 'Allah ! Point de divinité à part Lui, le Vivant, Celui qui subsiste par Lui-même. Ni somnolence ni sommeil ne Le saisissent... (Ayat al-Kursi — Protection jusqu’au matin/soir).',
en: 'Allah! There is no deity except Him, the Ever-Living, the Sustainer of existence. Neither drowsiness overtakes Him nor sleep... (Ayat al-Kursi — Protection until morning/evening).',
targetCount: 1,
ref: 'آية الكرسي • البقرة ٢٥٥',
),
DhikrItem(
ar: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝ قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ',
translit: 'Qul Huwa Allahu Ahad, Allahus-Samad, lam yalid wa lam yulad, wa lam yakun lahu kufuwan ahad.',
fr: 'Dis : « Il est Allah, Unique. Allah, Le Seul à être imploré pour ce que nous désirons. Il n’a jamais engendré, n’a pas été engendré non plus. Et nul n’est égal à Lui. »',
en: 'Say: "He is Allah, [who is] One, Allah, the Eternal Refuge. He neither begets nor is born, nor is there to Him any equivalent."',
targetCount: 3,
ref: 'سورة الإخلاص (٣ مرات)',
),
DhikrItem(
ar: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝ قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِنْ شَرِّ مَا خَلَقَ ۝ وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ',
translit: 'Qul a‘udhu bi-Rabbil-falaq, min sharri ma khalaq, wa min sharri ghasiqin idha waqab...',
fr: 'Dis : « Je cherche protection auprès du Seigneur de l’aube naissante, contre le mal des êtres qu’Il a créés, contre le mal de l’obscurité quand elle s’approfondit... »',
en: 'Say: "I seek refuge in the Lord of daybreak, from the evil of that which He created, and from the evil of darkness when it settles..."',
targetCount: 3,
ref: 'سورة الفلق (٣ مرات)',
),
DhikrItem(
ar: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝ قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ',
translit: 'Qul a‘udhu bi-Rabbin-nas, Malikin-nas, Ilahin-nas, min sharril-waswasil-khannas...',
fr: 'Dis : « Je cherche protection auprès du Seigneur des hommes, le Souverain des hommes, Dieu des hommes, contre le mal du mauvais conseiller furtif... »',
en: 'Say: "I seek refuge in the Lord of mankind, the Sovereign of mankind, the God of mankind, from the evil of the retreating whisperer..."',
targetCount: 3,
ref: 'سورة الناس (٣ مرات)',
),
DhikrItem(
ar: 'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ',
translit: 'Allahumma Anta Rabbi la ilaha illa Anta, khalaqtani wa ana ‘abduka...',
fr: 'Ô Allah ! Tu es mon Seigneur, il n’y a de divinité que Toi. Tu m’as créé et je suis Ton serviteur... (Maître de l’imploration du pardon — Sayyid al-Istighfar).',
en: 'O Allah, You are my Lord, none has the right to be worshipped except You. You created me and I am Your servant... (Master Supplication for Forgiveness).',
targetCount: 1,
ref: 'سيد الاستغفار • البخاري',
),
DhikrItem(
ar: 'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
translit: 'Bismillahil-ladhi la yadurru ma‘as-mihi shay’un fil-ardi wa la fis-sama’i wa Huwas-Sami‘ul-‘Alim.',
fr: 'Au nom d’Allah, tel qu’en compagnie de Son Nom rien sur terre ni au ciel ne peut nuire, et Il est l’Audient, l’Omniscient.',
en: 'In the Name of Allah with Whose Name nothing is harmed on earth nor in the heavens, and He is the All-Hearing, the All-Knowing.',
targetCount: 3,
ref: 'أبو داود والترمذي (٣ مرات)',
),
DhikrItem(
ar: 'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا',
translit: 'Raditu billahi Rabban, wa bil-Islami dinan, wa bi-Muhammadin ﷺ nabiyyan.',
fr: 'J’agrée Allah comme Seigneur, l’Islam comme religion et Muhammad ﷺ comme Prophète.',
en: 'I am pleased with Allah as my Lord, with Islam as my religion, and with Muhammad ﷺ as my Prophet.',
targetCount: 3,
ref: 'أحمد وأبو داود (٣ مرات)',
),
DhikrItem(
ar: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
translit: 'SubhanAllahi wa bihamdihi.',
fr: 'Gloire et louange à Allah (celui qui le dit 100 fois voit ses péchés effacés).',
en: 'Glory and praise be to Allah (whoever says it 100 times has their sins forgiven).',
targetCount: 100,
ref: 'صحيح مسلم (١٠٠ مرة)',
),
];
static final List _morningList = [
..._commonTop,
const DhikrItem(
ar: 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
translit: 'Asbahna wa asbahal-mulku lillah, wal-hamdu lillah, la ilaha illallahu wahdahu la sharika lah...',
fr: 'Nous voici au matin et la royauté appartient à Allah, louange à Allah. Nul n’est en droit d’être adoré en dehors d’Allah, Seul et sans associé...',
en: 'We have reached the morning and at this very time all sovereignty belongs to Allah, and all praise is for Allah...',
targetCount: 1,
ref: 'ذكر الصباح • صحيح مسلم',
),
const DhikrItem(
ar: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا مُتَقَبَّلًا',
translit: 'Allahumma inni as’aluka ‘ilman nafi‘an, wa rizqan tayyiban, wa ‘amalan mutaqabbalan.',
fr: 'Ô Allah ! Je Te demande une science utile, une subsistance licite et bonne, et une œuvre agréée.',
en: 'O Allah, I ask You for beneficial knowledge, good provision, and acceptable deeds.',
targetCount: 1,
ref: 'دعاء الصباح • ابن ماجه',
),
];
static final List _eveningList = [
..._commonTop,
const DhikrItem(
ar: 'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
translit: 'Amsayna wa amsal-mulku lillah, wal-hamdu lillah, la ilaha illallahu wahdahu la sharika lah...',
fr: 'Nous voici au soir et la royauté appartient à Allah, louange à Allah. Nul n’est en droit d’être adoré en dehors d’Allah, Seul et sans associé...',
en: 'We have reached the evening and at this very time all sovereignty belongs to Allah, and all praise is for Allah...',
targetCount: 1,
ref: 'ذكر المساء • صحيح مسلم',
),
const DhikrItem(
ar: 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ',
translit: 'A‘udhu bikalimatillahit-tammati min sharri ma khalaq.',
fr: 'Je cherche protection auprès des paroles parfaites d’Allah contre le mal de ce qu’Il a créé.',
en: 'I seek refuge in the Perfect Words of Allah from the evil of what He has created.',
targetCount: 3,
ref: 'ذكر المساء • صحيح مسلم (٣ مرات)',
),
];
}
