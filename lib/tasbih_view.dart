import 'package:flutter/material.dart';
import 'qibla_haptic_service.dart';

class TasbihView extends StatefulWidget {
  const TasbihView({super.key});

  @override
  State<TasbihView> createState() => _TasbihViewState();
}

class _TasbihViewState extends State<TasbihView> {
  final List<Map<String, String>> _adhkar = [
    {'ar': 'سُبْحَانَ اللَّهِ', 'fr': 'SubhanAllah', 'target': '33'},
    {'ar': 'الْحَمْدُ لِلَّهِ', 'fr': 'Alhamdulillah', 'target': '33'},
    {'ar': 'اللَّهُ أَكْبَرُ', 'fr': 'Allahu Akbar', 'target': '33'},
    {'ar': 'أَسْتَغْفِرُ اللَّهَ', 'fr': 'Astaghfirullah', 'target': '100'},
    {'ar': 'لَا إِلَٰهَ إِلَّا اللَّهُ', 'fr': 'La ilaha illallah', 'target': '100'},
  ];

  int _selectedIndex = 0;
  int _count = 0;
  int _totalSession = 0;

  int get _currentTarget => int.parse(_adhkar[_selectedIndex]['target']!);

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

  @override
  Widget build(BuildContext context) {
    final current = _adhkar[_selectedIndex];
    final progress = (_count % _currentTarget == 0 && _count > 0)
        ? 1.0
        : (_count % _currentTarget) / _currentTarget;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1B1E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Tasbih', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFFD4AF37)),
            onPressed: _reset,
            tooltip: 'Réinitialiser',
          ),
        ],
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
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(_adhkar[index]['fr']!),
                    selected: selected,
                    selectedColor: const Color(0xFFD4AF37),
                    backgroundColor: const Color(0xFF162A2F),
                    labelStyle: TextStyle(
                      color: selected ? Colors.black : Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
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
            style: const TextStyle(
              color: Color(0xFFD4AF37),
              fontSize: 34,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            '${current['fr']} • Objectif : $_currentTarget',
            style: const TextStyle(color: Colors.white60, fontSize: 15),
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
                          const Text(
                            'Toucher pour compter',
                            style: TextStyle(color: Colors.white54, fontSize: 12),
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
            padding: const EdgeInsets.only(bottom: 28),
            child: Text(
              'Total session : $_totalSession',
              style: const TextStyle(color: Colors.white54, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
