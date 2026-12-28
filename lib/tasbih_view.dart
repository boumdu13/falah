import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'qibla_haptic_service.dart';

class TasbihView extends StatefulWidget {
  final String lang;
  const TasbihView({super.key, this.lang = 'ar'});

  @override
  State<TasbihView> createState() => _TasbihViewState();
}

class _TasbihViewState extends State<TasbihView> {
  final List<Map<String, String>> _adhkar = [
    {'ar': 'سُبْحَانَ اللَّهِ', 'fr': 'SubhanAllah', 'en': 'SubhanAllah', 'target': '33'},
    {'ar': 'الْحَمْدُ لِلَّهِ', 'fr': 'Alhamdulillah', 'en': 'Alhamdulillah', 'target': '33'},
    {'ar': 'اللَّهُ أَكْبَرُ', 'fr': 'Allahu Akbar', 'en': 'Allahu Akbar', 'target': '33'},
    {'ar': 'أَسْتَغْفِرُ اللَّهَ', 'fr': 'Astaghfirullah', 'en': 'Astaghfirullah', 'target': '100'},
    {'ar': 'لَا إِلَٰهَ إِلَّا اللَّهُ', 'fr': 'La ilaha illallah', 'en': 'La ilaha illallah', 'target': '100'},
  ];

  int _selectedIndex = 0;
  int _count = 0;
  int _totalSession = 0;

  int get _currentTarget => int.parse(_adhkar[_selectedIndex]['target']!);

  String _tr(String ar, String fr, String en) {
    if (widget.lang == 'ar') return ar;
    if (widget.lang == 'en') return en;
    return fr;
  }

  TextStyle _font({
    double size = 16,
    FontWeight weight = FontWeight.w600,
    Color color = Colors.white,
  }) {
    return widget.lang == 'ar'
        ? GoogleFonts.reemKufi(fontSize: size, fontWeight: weight, color: color)
        : TextStyle(fontSize: size, fontWeight: weight, color: color);
  }

  Future<void> _increment() async {
    setState(() {
      _count++;
      _totalSession++;
    });

    if (_count % 33 == 0 || _count == _currentTarget) {
      await QiblaHapticService.tasbihMilestone();
    } else {
      await QiblaHapticService.tasbihTap();
    }
  }

  Future<void> _reset() async {
    await QiblaHapticService.tasbihTap();
    setState(() {
      _count = 0;
    });
  }

  Future<void> _exitTasbih() async {
    await QiblaHapticService.tasbihTap();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.lang == 'ar';
    final current = _adhkar[_selectedIndex];
    final progress = (_count % _currentTarget == 0 && _count > 0)
        ? 1.0
        : (_count % _currentTarget) / _currentTarget;

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D1B1E),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              isAr ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded,
              color: const Color(0xFFD4AF37),
            ),
            onPressed: _exitTasbih,
            tooltip: _tr('رجوع', 'Retour', 'Back'),
          ),
          title: Text(
            _tr('تسابيح', 'Tasbih', 'Tasbih'),
            style: _font(size: 22, weight: FontWeight.bold),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Color(0xFFD4AF37)),
              onPressed: _reset,
              tooltip: _tr('إعادة ضبط', 'Réinitialiser', 'Reset'),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: const Color(0xFFD4AF37),
          foregroundColor: Colors.black,
          icon: const Icon(Icons.fingerprint),
          label: Text(
            _tr('خروج', 'Quitter Tasbih', 'Exit Tasbih'),
            style: _font(size: 15, weight: FontWeight.bold, color: Colors.black),
          ),
          onPressed: _exitTasbih,
        ),
        body: Column(
          children: [
            SizedBox(
              height: 48,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _adhkar.length,
                itemBuilder: (context, index) {
                  final selected = index == _selectedIndex;
                  final chipText = isAr
                      ? _adhkar[index]['ar']!
                      : _adhkar[index][widget.lang] ?? _adhkar[index]['fr']!;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(
                        chipText,
                        style: _font(
                          size: isAr ? 15 : 14,
                          weight: FontWeight.w600,
                          color: selected ? Colors.black : Colors.white70,
                        ),
                      ),
                      selected: selected,
                      selectedColor: const Color(0xFFD4AF37),
                      backgroundColor: const Color(0xFF162A2F),
                      onSelected: (_) async {
                        await QiblaHapticService.tasbihTap();
                        setState(() {
                          _selectedIndex = index;
                          _count = 0;
                        });
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            Text(
              current['ar']!,
              style: GoogleFonts.reemKufi(
                color: const Color(0xFFD4AF37),
                fontSize: 34,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              isAr
                  ? 'الهدف : $_currentTarget'
                  : '${current[widget.lang] ?? current['fr']} • ${_tr('', 'Objectif', 'Target')} : $_currentTarget',
              style: _font(size: 15, weight: FontWeight.w500, color: Colors.white60),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _increment,
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 230,
                        height: 230,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 10,
                          backgroundColor: Colors.white12,
                          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFD4AF37)),
                        ),
                      ),
                      Container(
                        width: 195,
                        height: 195,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF162A2F),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFD4AF37).withValues(alpha: 0.18),
                              blurRadius: 24,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$_count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 58,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              _tr('اضغط للتسبيح', 'Toucher pour compter', 'Tap to count'),
                              style: _font(size: 13, weight: FontWeight.w500, color: Colors.white54),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 84),
              child: Text(
                '${_tr('المجموع', 'Total session', 'Session total')} : $_totalSession',
                style: _font(size: 14, weight: FontWeight.w500, color: Colors.white54),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
