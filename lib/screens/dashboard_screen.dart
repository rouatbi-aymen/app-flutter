import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/data_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/circular_progress_widget.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Widget _buildTopHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryYellow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.solar_power, color: Colors.white),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mon Installation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text('PV', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F5ED),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              const Text('ESP32\nConnecté', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildSectionTitle(String title, {String? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          if (trailing != null)
            Text(trailing, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.primaryYellow)),
        ],
      ),
    );
  }

  Widget _buildEnvCard({required IconData icon, required String title, required String value, required String unit}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.accentYellowLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.primaryYellow),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 12, color: AppTheme.textDark.withOpacity(0.6))),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                  const SizedBox(width: 4),
                  Text(unit, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                ],
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildPvStatBar(String title, String value, String unit, double progress) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textDark.withOpacity(0.8))),
              const Icon(Icons.flash_on, color: AppTheme.primaryYellow, size: 16),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
              const SizedBox(width: 6),
              Text(unit, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textDark.withOpacity(0.6))),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey[200],
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryYellow),
              minHeight: 6,
            ),
          )
        ],
      ),
    );
  }

  Widget _buildConsumerCard(IconData icon, String title, String value, String unit) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: AppTheme.primaryYellow, size: 28),
          const SizedBox(height: 12),
          Text(title.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1, color: AppTheme.textDark)),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
              const SizedBox(width: 4),
              Text(unit, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer<DataProvider>(
          builder: (context, dataProvider, child) {
            final data = dataProvider.currentData;
            
            // Normalize values for progress bars (assuming max V=50, max I=15, max P=500W)
            double vProgress = (data.vPv / 50.0).clamp(0.0, 1.0);
            double iProgress = (data.iPv / 15.0).clamp(0.0, 1.0);
            double pProgress = (data.pPv / 500.0).clamp(0.0, 1.0);

            return ListView(
              padding: const EdgeInsets.all(24.0),
              children: [
                _buildTopHeader(),
                
                _buildSectionTitle('Données Environnementales', trailing: 'TEMPS RÉEL'),
                _buildEnvCard(icon: Icons.wb_sunny_outlined, title: 'Irradiance', value: data.irradiance.toStringAsFixed(0), unit: 'W/m²'),
                _buildEnvCard(icon: Icons.thermostat_outlined, title: 'Température', value: data.temperature.toStringAsFixed(1), unit: '°C'),
                _buildEnvCard(icon: Icons.water_drop_outlined, title: 'Humidité', value: data.humidity.toStringAsFixed(0), unit: '%'),
                
                _buildSectionTitle('Stats Panneau PV'),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15, offset: const Offset(0, 5))
                    ],
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      CircularPowerIndicator(
                        value: pProgress,
                        title: 'PUISSANCE PPV',
                        mainValue: (data.pPv / 1000).toStringAsFixed(2), // converted to kW
                        unit: 'kW',
                      ),
                      const SizedBox(height: 32),
                      _buildPvStatBar('Tension Vpv', data.vPv.toStringAsFixed(1), 'VOLTS', vProgress),
                      _buildPvStatBar('Courant Ipv', data.iPv.toStringAsFixed(1), 'AMPS', iProgress),
                    ],
                  ),
                ),

                _buildSectionTitle('Charge & Consommation'),
                _buildConsumerCard(Icons.electrical_services, 'TENSION DE CHARGE', data.vConsumer.toStringAsFixed(1), 'V'),
                _buildConsumerCard(Icons.power_input, 'COURANT DE CHARGE', data.iConsumer.toStringAsFixed(1), 'A'),
                _buildConsumerCard(Icons.power_settings_new, 'PUISSANCE APPARENTE', (data.pConsumer / 1000).toStringAsFixed(1), 'kVA'), // Assuming VA ~ W for this example
                
                const SizedBox(height: 40), // Bottom padding
              ],
            );
          },
        ),
      ),
    );
  }
}

