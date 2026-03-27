import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/data_provider.dart';
import '../models/pv_data.dart';
import '../theme/app_theme.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  int _selectedSource = 0; // 0 = PV, 1 = Consumer
  int _selectedMetric = 0; // 0 = V, 1 = A, 2 = W
  int _selectedTime = 1;   // 0 = 1h, 1 = 6h, 2 = 24h

  Widget _buildSegment(String text, bool isSelected, VoidCallback onTap, {bool isLarge = false}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: isLarge ? 12 : 8),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryYellow : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? Colors.white : AppTheme.textDark.withOpacity(0.6),
                fontSize: isLarge ? 14 : 12,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatBox(String title, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Text(title.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Graphiques Dynamiques'),
        leading: const Icon(Icons.arrow_back), // Mock back button for aesthetics as per mockup
      ),
      body: Consumer<DataProvider>(
        builder: (context, dataProvider, child) {
          final fullHistory = dataProvider.history;
          
          if (fullHistory.isEmpty) {
            return const Center(child: Text('Waiting for data...'));
          }

          Duration timeWindow;
          if (_selectedTime == 0) {
            timeWindow = const Duration(hours: 1);
          } else if (_selectedTime == 1) {
            timeWindow = const Duration(hours: 6);
          } else {
            timeWindow = const Duration(hours: 24);
          }

          // On prend l'heure actuelle comme début de référence
          DateTime referenceTime = DateTime.now();
          DateTime cutoffTime = referenceTime.subtract(timeWindow);

          List<PvData> history = fullHistory.where((data) {
            return data.timestamp.isAfter(cutoffTime) || data.timestamp.isAtSameMomentAs(cutoffTime);
          }).toList();

          // ─── Regroupement temporel (time bucketing) + lissage ───────────────────
          // Divise la fenêtre en 200 intervalles de durée égale.
          // Pour chaque intervalle, on calcule la MOYENNE des points qui s'y trouvent.
          // Résultat : densité uniforme sur tout le graphique (données historiques
          // à 2 min ET données temps réel à 2 s sont traitées de façon identique).
          const int numBuckets = 200;
          final double bucketSizeSeconds = timeWindow.inSeconds / numBuckets;

          // Extraire la valeur sélectionnée d'un PvData
          double getValue(PvData d) {
            if (_selectedSource == 0) {
              if (_selectedMetric == 0) return d.vPv;
              if (_selectedMetric == 1) return d.iPv;
              return d.pPv;
            } else {
              if (_selectedMetric == 0) return d.vConsumer;
              if (_selectedMetric == 1) return d.iConsumer;
              return d.pConsumer;
            }
          }

          List<FlSpot> spots = [];
          double currentVal = 0.0;
          double minVal = double.maxFinite;
          double maxVal = -double.maxFinite;
          double sumVal = 0.0;
          int statsCount = 0;

          for (int b = 0; b < numBuckets; b++) {
            final double bucketStart = b * bucketSizeSeconds;
            final double bucketEnd   = (b + 1) * bucketSizeSeconds;

            // Trouver tous les points dans cet intervalle
            final inBucket = history.where((d) {
              final x = d.timestamp.difference(cutoffTime).inSeconds.toDouble();
              return x >= bucketStart && x < bucketEnd;
            }).toList();

            if (inBucket.isEmpty) continue;

            // Moyenne des valeurs du bucket (lissage)
            double bucketVal = 0;
            for (final d in inBucket) { bucketVal += getValue(d); }
            bucketVal /= inBucket.length;

            // Milieu du bucket comme coordonnée X
            final double xMid = bucketStart + bucketSizeSeconds / 2;
            spots.add(FlSpot(xMid, bucketVal));

            currentVal = bucketVal;
            if (bucketVal < minVal) minVal = bucketVal;
            if (bucketVal > maxVal) maxVal = bucketVal;
            sumVal += bucketVal;
            statsCount++;
          }

          // Valeurs de stats sur les buckets non-vides
          double avgVal = statsCount > 0 ? sumVal / statsCount : 0;
          if (minVal == double.maxFinite) minVal = 0;
          if (maxVal == -double.maxFinite) maxVal = 0;

          // Valeur actuelle = dernier point de l'historique brut
          if (history.isNotEmpty) {
            currentVal = getValue(history.last);
          }
          String unit = _selectedMetric == 0 ? 'V' : _selectedMetric == 1 ? 'A' : 'W';

          // L'axe X couvre toujours la fenêtre complète (0 → 1h, 6h ou 24h en secondes)
          final double axisMinX = 0;
          final double axisMaxX = timeWindow.inSeconds.toDouble();

          return ListView(
            padding: const EdgeInsets.all(24.0),
            children: [
              // Primary Toggle (Source)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.accentYellowLight,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    _buildSegment('Panneau PV', _selectedSource == 0, () => setState(() => _selectedSource = 0), isLarge: true),
                    _buildSegment('Consommateur', _selectedSource == 1, () => setState(() => _selectedSource = 1), isLarge: true),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              // Secondary Toggle (Metric)
              Row(
                children: [
                  _buildSegment('Tension (V)', _selectedMetric == 0, () => setState(() => _selectedMetric = 0)),
                  _buildSegment('Courant (A)', _selectedMetric == 1, () => setState(() => _selectedMetric = 1)),
                  _buildSegment('Puissance (W)', _selectedMetric == 2, () => setState(() => _selectedMetric = 2)),
                ],
              ),
              const SizedBox(height: 24),
              
              // Graph Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.grey.withOpacity(0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Évolution Temps Réel', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.accentGreenLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: const [
                              Icon(Icons.trending_up, color: AppTheme.accentGreen, size: 14),
                              SizedBox(width: 4),
                              Text('+1.2%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.accentGreen)),
                            ],
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('${currentVal.toStringAsFixed(1)}$unit', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppTheme.primaryYellow)),
                    const SizedBox(height: 24),
                    
                    // The Chart
                    SizedBox(
                      height: 180,
                      child: LineChart(
                        LineChartData(
                          minX: axisMinX,
                          maxX: axisMaxX,
                          lineBarsData: [
                            LineChartBarData(
                              spots: spots,
                              isCurved: true,
                              color: AppTheme.primaryYellow,
                              barWidth: 3,
                              isStrokeCapRound: true,
                              dotData: FlDotData(show: true, checkToShowDot: (spot, barData) => spots.isNotEmpty && spot.x == spots.last.x), // Only show dot on last
                              belowBarData: BarAreaData(
                                show: true,
                                gradient: LinearGradient(
                                  colors: [
                                    AppTheme.primaryYellow.withOpacity(0.3),
                                    AppTheme.primaryYellow.withOpacity(0.0),
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                          ],
                          titlesData: const FlTitlesData(show: false), // Clean look mimicking mockup inner graph
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Labels de l'axe X : 5 points répartis uniformément sur la fenêtre
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(5, (index) {
                        // Calcul du temps exact de chaque label (0%, 25%, 50%, 75%, 100%)
                        final secondsOffset = (timeWindow.inSeconds * index / 4).round();
                        final time = cutoffTime.add(Duration(seconds: secondsOffset));
                        
                        String timeStr;
                        if (_selectedTime == 0) {
                          // Vue 1h : HH:mm:ss
                          timeStr = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:${time.second.toString().padLeft(2, '0')}';
                        } else {
                          // Vue 6h / 24h : HH:mm
                          timeStr = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                        }
                        
                        return Text(timeStr, style: const TextStyle(fontSize: 10, color: Colors.grey));
                      }),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.backgroundLight,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          _buildSegment('1h', _selectedTime == 0, () => setState(() => _selectedTime = 0)),
                          _buildSegment('6h', _selectedTime == 1, () => setState(() => _selectedTime = 1)),
                          _buildSegment('24h', _selectedTime == 2, () => setState(() => _selectedTime = 2)),
                        ],
                      ),
                    )
                  ],
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Stats
              Row(
                children: [
                  _buildStatBox('MIN', '${minVal.toStringAsFixed(1)}$unit'),
                  const SizedBox(width: 8),
                  _buildStatBox('MOYENNE', '${avgVal.toStringAsFixed(1)}$unit'),
                  const SizedBox(width: 8),
                  _buildStatBox('MAX', '${maxVal.toStringAsFixed(1)}$unit'),
                ],
              ),
              
              const SizedBox(height: 24),
              Row(
                children: const [
                  Icon(Icons.info, color: AppTheme.primaryYellow, size: 20),
                  SizedBox(width: 8),
                  Text('Analyse du signal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textDark)),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FB),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(color: AppTheme.accentYellowLight, shape: BoxShape.circle),
                      child: const Icon(Icons.flash_on, color: AppTheme.primaryYellow),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Stabilité de la tension', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                          const SizedBox(height: 4),
                          Text('Le réseau est stable à 98.5% sur la période sélectionnée.', style: TextStyle(fontSize: 12, color: AppTheme.textDark.withOpacity(0.6))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }
}


