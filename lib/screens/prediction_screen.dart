import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/data_provider.dart';
import '../theme/app_theme.dart';

class PredictionScreen extends StatelessWidget {
  const PredictionScreen({super.key});

  Widget _buildTopBanner() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.accentYellowLight,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(color: AppTheme.primaryYellow, shape: BoxShape.circle),
                child: const Icon(Icons.psychology, color: Colors.white, size: 32),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('IA OPTIMISÉE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primaryYellow)),
              )
            ],
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            // IntrinsicHeight pour aligner les deux colonnes en hauteur
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Expanded : occupe l'espace restant, empêche l'overflow
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estimation de production',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textDark),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pour les 6 prochaines heures',
                        style: TextStyle(fontSize: 12, color: AppTheme.textDark.withOpacity(0.6)),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Haute Confiance (94%)',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.primaryYellow),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Flexible : se rétrécit si nécessaire, ne déborde jamais
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '18.4 kWh',
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                        ),
                      ),
                      Text(
                        'Total estimé',
                        style: TextStyle(fontSize: 10, color: AppTheme.textDark.withOpacity(0.6)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildLiveChart(List<FlSpot> spots, double currentVal, String unit) {
    return Container(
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
              const Text("Ppv vs Temps (Aujourd'hui)", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('Peak: ', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.primaryYellow)),
              const Text('4.2 kW', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.primaryYellow)),
              const SizedBox(width: 12),
              const Padding(
                padding: EdgeInsets.only(bottom: 4.0),
                child: Text('~+12% vs hier', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.accentGreen)),
              )
            ],
          ),
          const SizedBox(height: 4),
          const Text('Pic attendu vers 13:45', style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 32),
          
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: AppTheme.primaryYellow,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(show: true, checkToShowDot: (spot, barData) => spot.x == spots[spots.length ~/ 2].x), // Mock a 'peak' dot
                    belowBarData: BarAreaData(show: false),
                  ),
                ],
                titlesData: const FlTitlesData(show: false),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                extraLinesData: ExtraLinesData(
                  verticalLines: [
                    VerticalLine(
                      x: spots.isNotEmpty ? spots[spots.length ~/ 2].x : 0, // Mock peak line
                      color: AppTheme.primaryYellow.withOpacity(0.5),
                      strokeWidth: 1,
                      dashArray: [5, 5],
                    )
                  ]
                )
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Time layout x-axis mock
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('12h', style: TextStyle(fontSize: 10, color: Colors.grey)),
              Text('13h', style: TextStyle(fontSize: 10, color: Colors.grey)),
              Text('14h', style: TextStyle(fontSize: 10, color: Colors.grey)),
              Text('15h', style: TextStyle(fontSize: 10, color: Colors.grey)),
              Text('16h', style: TextStyle(fontSize: 10, color: Colors.grey)),
              Text('17h', style: TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildTomorrowCard(IconData icon, String title, String value, String sub, {Color? bg}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: bg == null ? Border.all(color: Colors.grey.withOpacity(0.1)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: AppTheme.primaryYellow),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
          const SizedBox(height: 4),
          Text(sub, style: TextStyle(fontSize: 10, color: bg == null ? AppTheme.accentGreen : AppTheme.textDark.withOpacity(0.6))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prédictions IA'),
        leading: const Icon(Icons.arrow_back), // aesthetic leading back button
      ),
      body: Consumer<DataProvider>(
        builder: (context, dataProvider, child) {
          final predictions = dataProvider.predictions;
          
          if (predictions.isEmpty) {
            return const Center(child: Text('En attente des données IA...'));
          }

          // Generate spots for the chart
          List<FlSpot> spots = [];
          
          for (int i = 0; i < predictions.length; i++) {
            // Using power prediction for the main chart
            spots.add(FlSpot(i.toDouble(), predictions[i].predictedPPv));
          }

          return ListView(
            padding: const EdgeInsets.all(24.0),
            children: [
              _buildTopBanner(),
              const SizedBox(height: 32),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Prévision de Puissance (Ppv)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.accentYellowLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('LIVE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primaryYellow)),
                  )
                ],
              ),
              const SizedBox(height: 16),
              
              _buildLiveChart(spots, predictions.last.predictedPPv, 'W'),
              
              const SizedBox(height: 32),
              const Text('PRÉVISIONS POUR DEMAIN', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(child: _buildTomorrowCard(Icons.flash_on, 'Tension (V)', '234.5 V', 'Stable')),
                  const SizedBox(width: 12),
                  Expanded(child: _buildTomorrowCard(Icons.electrical_services, 'Courant (A)', '12.8 A', 'Moyenne estimée')),
                ],
              ),
              
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.accentYellowLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            Icon(Icons.bolt, size: 14, color: AppTheme.primaryYellow),
                            SizedBox(width: 8),
                            Text('Énergie Totale', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text('42.2 kWh', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryYellow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text('DEMAIN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                    )
                  ],
                ),
              ),
              
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  const Text('Modèle entraîné avec succès le 24/05/2024', style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: Colors.grey)),
                ],
              ),
              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }
}


