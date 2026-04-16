import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/installation_provider.dart';
import '../providers/weather_provider.dart';
import '../services/measurement_scheduler.dart';
import '../services/firestore_measurement_service.dart';
import '../theme/app_theme.dart';
import '../models/measurement_models.dart';
import '../widgets/countdown_timer.dart';
import '../widgets/last_measurement_card.dart';
import '../widgets/historical_hourly_view.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final FirestoreMeasurementService _firestoreService = FirestoreMeasurementService();
  RealtimeMeasurement? _lastMeasurement;
  bool _isLoading = true;
  Stream<RealtimeMeasurement?>? _measurementStream;
  String? _currentInstId;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    final auth = context.read<AuthProvider>();
    final installation = context.read<InstallationProvider>().installation;
    
    debugPrint('[DashboardScreen] 🔄 Chargement initial des données...');
    
    if (auth.user != null && installation?.id != null) {
      final userId = auth.user!.uid;
      final instId = installation!.id!;
      _currentInstId = instId;

      try {
        // Initialiser le Stream
        _measurementStream = _firestoreService.getLastMeasurementStream(userId, instId);
        
        final last = await _firestoreService.getLastMeasurement(userId, instId);
        
        if (mounted) {
          setState(() {
            _lastMeasurement = last;
          });
        }
      } catch (e) {
        debugPrint('[DashboardScreen] ❌ Erreur chargement données: $e');
      } finally {
        // Déclencher aussi le chargement météo
        if (mounted) {
           Provider.of<WeatherProvider>(context, listen: false).fetchWeather();
           setState(() => _isLoading = false);
        }
      }
    } else {
      debugPrint('[DashboardScreen] ⚠️ IDs manquants au démarrage.');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final installationProvider = context.watch<InstallationProvider>();
    final installation = installationProvider.installation;
    final scheduler = context.watch<MeasurementScheduler>();

    // RE-SYNCHRONISATION GÉRÉE : Si l'ID change ou devient disponible après le initState
    if (auth.user != null && installation?.id != null && installation!.id != _currentInstId) {
      _currentInstId = installation.id;
      final uid = auth.user!.uid;
      debugPrint('[DashboardScreen] 🔍 Tentative de flux pour UID: $uid / Inst: $_currentInstId');
      _measurementStream = _firestoreService.getLastMeasurementStream(uid, _currentInstId!);
    }

    return Scaffold(
      backgroundColor: AppTheme.bgDeep,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadDashboardData,
          color: AppTheme.primaryYellow,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            children: [
              _buildHeader(),
              const SizedBox(height: 10),
              
              // 0. MÉTÉO & DATE (TOP)
              _buildWeatherSection(),
              const SizedBox(height: 24),
              
              // TITRES PRINCIPAUX
              const Text(
                '☀️ DASHBOARD PRINCIPAL',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
              ),
              const SizedBox(height: 8),
              Text(
                installation?.name ?? 'Mon Installation',
                style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 30),

              // 1. COMPTE À REBOURS
              const CountdownTimerWidget(),
              const SizedBox(height: 30),
 
              // 2. DERNIÈRE MESURE
              StreamBuilder<RealtimeMeasurement?>(
                stream: _measurementStream ?? const Stream.empty(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    debugPrint('[DashboardScreen] ❌ Erreur Stream Firestore: ${snapshot.error}');
                    return Center(child: Text("Erreur flux: ${snapshot.error}", style: const TextStyle(color: Colors.red, fontSize: 10)));
                  }

                  final measurement = snapshot.data ?? _lastMeasurement;
                  
                  if (snapshot.connectionState == ConnectionState.waiting && measurement == null) {
                    return const Center(child: CircularProgressIndicator(color: AppTheme.primaryYellow));
                  }
                  
                  final weatherData = context.read<WeatherProvider>().weatherData;
                  
                  return LastMeasurementCard(
                    measurement: measurement,
                    utcOffsetSeconds: weatherData?.utcOffsetSeconds ?? 0,
                    onManualMeasure: () async {
                      if (auth.user != null && installation?.id != null) {
                        await scheduler.triggerManualMeasurement(auth.user!.uid, installation!.id!);
                      }
                    },
                  );
                },
              ),
              const SizedBox(height: 30),


              // 4. IMPACT ÉCONOMIQUE & ENVIRONNEMENTAL
              _buildImpactSection(),
              
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primaryYellow.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.solar_power_rounded, color: AppTheme.primaryYellow, size: 20),
            ),
            const SizedBox(width: 10),
            const Text(
              'PV MONITOR',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF003D2E).withOpacity(0.5),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF00FFC2).withOpacity(0.3)),
            boxShadow: [
              BoxShadow(color: const Color(0xFF00FFC2).withOpacity(0.1), blurRadius: 10, spreadRadius: 1),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(color: Color(0xFF00FFC2), shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              const Text(
                'CONNECTED',
                style: TextStyle(color: Color(0xFF00FFC2), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImpactSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.query_stats_rounded, color: AppTheme.primaryYellow.withOpacity(0.7), size: 18),
            const SizedBox(width: 10),
            const Text(
              'IMPACT ÉCONOMIQUE & ENVIRONNEMENTAL',
              style: TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 0.5),
            ),
          ],
        ),
        const SizedBox(height: 16),
        
        // Carte Économies
        _buildImpactCard(
          label: 'ÉCONOMIES RÉALISÉES',
          value: '142.500',
          unit: 'TND',
          subtext: 'ce mois-ci',
          icon: Icons.account_balance_wallet_rounded,
          color: Colors.blueGrey,
        ),
        const SizedBox(height: 12),
        
        // Carte Planète
        _buildImpactCard(
          label: 'IMPACT PLANÈTE',
          value: '12.4',
          unit: 'kg CO₂',
          subtext: 'Équivalent à 2 arbres plantés 🌲',
          icon: Icons.eco_rounded,
          color: const Color(0xFF004D40),
        ),
      ],
    );
  }

  Widget _buildImpactCard({
    required String label,
    required String value,
    required String unit,
    required String subtext,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: Colors.white70, size: 24),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(value, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(unit, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(subtext, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- MÉTÉO HELPERS ---

  Widget _buildWeatherSection() {
    return Consumer<WeatherProvider>(
      builder: (context, wp, _) {
        final wd = wp.weatherData;
        if (wd == null) return const SizedBox.shrink();

        final now = DateTime.now().toUtc();
        final localTime = now.add(Duration(seconds: wd.utcOffsetSeconds));
        
        final dateStr = DateFormat('EEEE d MMMM', 'fr_FR').format(localTime);
        final timeStr = DateFormat('HH:mm').format(localTime);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.wb_sunny_rounded, color: AppTheme.primaryYellow.withOpacity(0.7), size: 18),
                    const SizedBox(width: 10),
                    const Text(
                      'MÉTÉO ACTUELLE',
                      style: TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                    ),
                  ],
                ),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (wp.address != null)
                        Text(
                          wp.address!,
                          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          textAlign: TextAlign.end,
                        ),
                      Text(
                        '$dateStr • $timeStr',
                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.w500),
                        textAlign: TextAlign.end,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withOpacity(0.05)),
              ),
              child: Column(
                children: [
                   _buildWeatherDataRow(Icons.thermostat_outlined, 'Température', '${wd.currentTemp.toStringAsFixed(1)} °C'),
                   _buildWeatherDataRow(Icons.wb_sunny_outlined, 'Irradiance', '${wd.currentIrradiance.toStringAsFixed(0)} W/m²'),
                   _buildWeatherDataRow(Icons.cloud_outlined, 'Couverture', '${wd.currentCloudCover}%'),
                   const SizedBox(height: 12),
                   Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                      decoration: BoxDecoration(
                        color: _cloudColor(wd.currentCloudCover).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _cloudColor(wd.currentCloudCover).withOpacity(0.3)),
                      ),
                      child: Text(
                        _cloudLabel(wd.currentCloudCover),
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _cloudColor(wd.currentCloudCover)),
                      ),
                   ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildWeatherDataRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryYellow, size: 16),
          const SizedBox(width: 14),
          Text(label, style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
        ],
      ),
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
}
