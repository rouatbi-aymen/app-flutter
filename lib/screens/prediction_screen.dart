import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/weather_provider.dart';
import '../theme/app_theme.dart';

class PredictionScreen extends StatefulWidget {
  const PredictionScreen({super.key});

  @override
  State<PredictionScreen> createState() => _PredictionScreenState();
}

class _PredictionScreenState extends State<PredictionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<WeatherProvider>(context, listen: false).fetchWeather();
    });
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  Widget _glassCard({required Widget child, EdgeInsetsGeometry? padding, BorderRadius? radius}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.glassWhite,
        borderRadius: radius ?? BorderRadius.circular(20),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: child,
    );
  }

  String _cloudLabel(int pct) {
    if (pct < 25) return '☀️ Ensoleillé';
    if (pct < 60) return '⛅ Partiellement nuageux';
    return '☁️ Couvert';
  }

  Color _cloudColor(int pct) {
    if (pct < 25) return AppTheme.primaryYellow;
    if (pct < 60) return Colors.orange;
    return Colors.blueAccent;
  }

  String _predictionEmoji(String level) {
    if (level == 'Élevée') return '☀️';
    if (level == 'Moyenne') return '⛅';
    return '☁️';
  }

  Color _predictionColor(String level) {
    if (level == 'Élevée') return AppTheme.primaryYellow;
    if (level == 'Moyenne') return Colors.orange;
    return Colors.blueAccent;
  }

  Widget _buildWeatherDataRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppTheme.primaryYellowDim, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: AppTheme.primaryYellow, size: 16),
          ),
          const SizedBox(width: 14),
          Text(label, style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildIrradianceChart(List<double> hourlyIrradiance) {
    if (hourlyIrradiance.isEmpty) return const SizedBox.shrink();
    final maxVal = hourlyIrradiance.reduce((a, b) => a > b ? a : b);
    final spots = List.generate(
      hourlyIrradiance.length,
      (i) => FlSpot(i.toDouble(), hourlyIrradiance[i]),
    );

    return _glassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Irradiance sur 24h', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: AppTheme.primaryYellowDim, borderRadius: BorderRadius.circular(8)),
                child: const Text('W/m²', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primaryYellow)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 160,
            child: LineChart(LineChartData(
              minX: 0,
              maxX: (hourlyIrradiance.length - 1).toDouble(),
              minY: 0,
              maxY: maxVal * 1.2,
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  curveSmoothness: 0.4,
                  color: AppTheme.primaryYellow,
                  barWidth: 2.5,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      colors: [AppTheme.primaryYellow.withOpacity(0.3), AppTheme.primaryYellow.withOpacity(0.0)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ],
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 6,
                    getTitlesWidget: (value, _) {
                      final h = value.toInt();
                      if (h >= 0 && h <= 23) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('${h}h', style: const TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxVal > 0 ? maxVal / 4 : 100,
                getDrawingHorizontalLine: (_) => FlLine(color: Colors.white.withOpacity(0.05), strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
            )),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDeep,
      appBar: AppBar(
        backgroundColor: AppTheme.bgDeep,
        title: const Text('Prédiction Solaire'),
        actions: [
          Consumer<WeatherProvider>(
            builder: (_, wp, __) => IconButton(
              icon: const Icon(Icons.refresh_rounded, color: AppTheme.primaryYellow),
              onPressed: wp.isLoading ? null : wp.fetchWeather,
              tooltip: 'Actualiser',
            ),
          ),
        ],
      ),
      body: Consumer<WeatherProvider>(
        builder: (context, wp, _) {
          // ── Loading ─────────────────────────────────────────────────────
          if (wp.isLoading) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryYellow),
                  SizedBox(height: 16),
                  Text('Récupération des données météo…', style: TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            );
          }

          // ── Error ────────────────────────────────────────────────────────
          if (wp.error != null && wp.weatherData == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_rounded, color: AppTheme.textMuted, size: 60),
                  const SizedBox(height: 16),
                  Text('Erreur: ${wp.error}', style: const TextStyle(color: AppTheme.textSecondary), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: wp.fetchWeather,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }

          final wd     = wp.weatherData;
          final level  = wp.getPredictionLevel();
          final powerW = wp.getEstimatedPowerNetW();

          return RefreshIndicator(
            color: AppTheme.primaryYellow,
            backgroundColor: AppTheme.bgCard,
            onRefresh: wp.fetchWeather,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              children: [
                // ── Production Banner ─────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_predictionColor(level).withOpacity(0.25), AppTheme.bgCard],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: _predictionColor(level).withOpacity(0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_predictionEmoji(level), style: const TextStyle(fontSize: 40)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _predictionColor(level).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: _predictionColor(level).withOpacity(0.4)),
                            ),
                            child: Text('PRODUCTION $level'.toUpperCase(),
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _predictionColor(level))),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Text('Puissance estimée', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(powerW.toStringAsFixed(0), style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: _predictionColor(level))),
                          const SizedBox(width: 8),
                          const Padding(
                            padding: EdgeInsets.only(bottom: 6),
                            child: Text('W', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textSecondary)),
                          ),
                        ],
                      ),
                      Text('Lat: ${wp.latitude.toStringAsFixed(2)} · Lng: ${wp.longitude.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                if (wd != null) ...[
                  // ── Irradiance Chart ──────────────────────────────────
                  if (wp.hourlyIrradiance.isNotEmpty) _buildIrradianceChart(wp.hourlyIrradiance),

                  const SizedBox(height: 16),

                  // ── Tomorrow Forecast ─────────────────────────────────
                  _glassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Prévisions Demain', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary)),
                        const SizedBox(height: 16),
                        _buildWeatherDataRow(Icons.thermostat_outlined, 'Temp. Max',     '${wd.tomorrowTempMax.toStringAsFixed(1)} °C'),
                        _buildWeatherDataRow(Icons.cloud_outlined, 'Nuages',             '${wd.tomorrowCloudCover}%'),
                        _buildWeatherDataRow(Icons.wb_sunny_outlined, 'Irradiance totale', '${wd.tomorrowIrradianceSum.toStringAsFixed(1)} MJ/m²'),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                          decoration: BoxDecoration(
                            color: _cloudColor(wd.tomorrowCloudCover).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _cloudColor(wd.tomorrowCloudCover).withOpacity(0.3)),
                          ),
                          child: Text(
                            '${_cloudLabel(wd.tomorrowCloudCover)} — ${wd.tomorrowIrradianceSum > 15 ? 'Bonne production attendue' : wd.tomorrowIrradianceSum > 8 ? 'Production modérée' : 'Production faible'}',
                            style: TextStyle(fontWeight: FontWeight.bold, color: _cloudColor(wd.tomorrowCloudCover)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
