import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/auth_provider.dart';
import '../providers/installation_provider.dart';
import '../services/firestore_measurement_service.dart';
import '../models/measurement_models.dart';
import '../theme/app_theme.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  int _selectedTime = 1; // 0=1h 1=6h 2=24h
  final FirestoreMeasurementService _firestoreService = FirestoreMeasurementService();

  Widget _buildSegment(String text, bool isSelected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryYellow : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? AppTheme.bgDeep : AppTheme.textMuted,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatBox(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(title.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color, letterSpacing: 1)),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final installation = context.watch<InstallationProvider>().installation;

    return Scaffold(
      backgroundColor: AppTheme.bgDeep,
      appBar: AppBar(
        backgroundColor: AppTheme.bgDeep,
        elevation: 0,
        title: const Text('Bilan de Puissance', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: (auth.user == null || installation?.id == null)
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryYellow))
          : StreamBuilder<List<RealtimeMeasurement>>(
              stream: _firestoreService.getRecentMeasurementsStream(
                auth.user!.uid,
                installation!.id!,
                _getDuration(),
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: AppTheme.primaryYellow));
                }

                final history = snapshot.data ?? [];
                
                if (history.isEmpty) {
                  return Column(
                    children: [
                      const SizedBox(height: 20),
                      _buildTimeSelector(),
                      const Expanded(
                        child: Center(
                          child: Text('Aucune donnée enregistrée dans cette période', 
                            style: TextStyle(color: AppTheme.textSecondary)
                          )
                        ),
                      ),
                    ],
                  );
                }

                Duration timeWindow = _getDuration();
                final DateTime now = DateTime.now();
                final cutoffTime = now.subtract(timeWindow);

                const int numBuckets = 50; // Plus fluide pour les points espacés
                final double bucketSizeSeconds = timeWindow.inSeconds / numBuckets;
                List<FlSpot> spotsProduction = [];
                List<FlSpot> spotsConsumption = [];
                
                // On utilise les points réels car ils sont espacés (30min ou 1min)
                // Le lissage par buckets est moins pertinent ici
                for (var m in history) {
                  final double x = m.timestamp.difference(cutoffTime).inSeconds.toDouble();
                  if (x >= 0) {
                    spotsProduction.add(FlSpot(x, m.productionAC));
                    spotsConsumption.add(FlSpot(x, m.consommationAC));
                  }
                }

                final currentProd = history.last.productionAC;
                final currentCons = history.last.consommationAC;
                final double netPower = currentProd - currentCons;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                  children: [
                    _buildTimeSelector(),
                    const SizedBox(height: 20),
                    // Chart card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.bgCard,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white.withOpacity(0.05)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('PROD. VS CONS. (W)', style: TextStyle(color: AppTheme.textMuted, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                              Row(children: [
                                _dot(AppTheme.primaryYellow), const SizedBox(width: 4),
                                const Text('PROD.', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.textSecondary)),
                                const SizedBox(width: 12),
                                _dot(AppTheme.accentRed), const SizedBox(width: 4),
                                const Text('CONS.', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.textSecondary)),
                              ]),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('BILAN ACTUEL', style: TextStyle(fontSize: 10, color: AppTheme.textMuted, fontWeight: FontWeight.bold)),
                                  Text(
                                    '${netPower.toStringAsFixed(1)} W',
                                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: netPower >= 0 ? AppTheme.accentGreen : AppTheme.accentRed),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 32),
                          SizedBox(
                            height: 220,
                            child: LineChart(LineChartData(
                              minX: 0,
                              maxX: timeWindow.inSeconds.toDouble(),
                              lineBarsData: [
                                LineChartBarData(
                                  spots: spotsProduction,
                                  isCurved: true,
                                  color: AppTheme.primaryYellow,
                                  barWidth: 3,
                                  isStrokeCapRound: true,
                                  dotData: const FlDotData(show: false),
                                  belowBarData: BarAreaData(
                                    show: true,
                                    gradient: LinearGradient(
                                      colors: [AppTheme.primaryYellow.withOpacity(0.2), AppTheme.primaryYellow.withOpacity(0)],
                                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                    ),
                                  ),
                                ),
                                LineChartBarData(
                                  spots: spotsConsumption,
                                  isCurved: true,
                                  color: AppTheme.accentRed,
                                  barWidth: 3,
                                  isStrokeCapRound: true,
                                  dotData: const FlDotData(show: false),
                                  belowBarData: BarAreaData(
                                    show: true,
                                    gradient: LinearGradient(
                                      colors: [AppTheme.accentRed.withOpacity(0.2), AppTheme.accentRed.withOpacity(0)],
                                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                    ),
                                  ),
                                ),
                              ],
                              titlesData: const FlTitlesData(show: false),
                              gridData: FlGridData(
                                show: true,
                                drawHorizontalLine: true,
                                horizontalInterval: 500,
                                getDrawingHorizontalLine: (_) => FlLine(color: Colors.white.withOpacity(0.05), strokeWidth: 1),
                              ),
                              borderData: FlBorderData(show: false),
                            )),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(4, (i) {
                              final secondsOffset = (timeWindow.inSeconds * i / 3).round();
                              final time = cutoffTime.add(Duration(seconds: secondsOffset));
                              final timeStr = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                              return Text(timeStr, style: const TextStyle(fontSize: 9, color: AppTheme.textMuted));
                            }),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _buildStatBox('PROD. AC', '${currentProd.toStringAsFixed(1)} W', AppTheme.primaryYellow),
                        const SizedBox(width: 12),
                        _buildStatBox('CONS. AC', '${currentCons.toStringAsFixed(1)} W', AppTheme.accentRed),
                      ],
                    ),
                  ],
                );
              },
            ),
    );
  }

  Duration _getDuration() {
    if (_selectedTime == 0) return const Duration(hours: 1);
    if (_selectedTime == 1) return const Duration(hours: 6);
    return const Duration(hours: 24);
  }

  Widget _buildTimeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppTheme.bgCard, borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          _buildSegment('1H',  _selectedTime == 0, () => setState(() => _selectedTime = 0)),
          _buildSegment('6H',  _selectedTime == 1, () => setState(() => _selectedTime = 1)),
          _buildSegment('24H', _selectedTime == 2, () => setState(() => _selectedTime = 2)),
        ],
      ),
    );
  }

  Widget _dot(Color c) => Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
}
