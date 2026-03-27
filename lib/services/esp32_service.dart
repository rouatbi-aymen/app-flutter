import 'dart:async';
import 'dart:math';
import '../models/pv_data.dart';

class Esp32Service {
  final Random _random = Random();
  Timer? _timer;
  
  // Callbacks
  Function(PvData)? onDataReceived;

  /// Génère 24h de données historiques simulées (un point toutes les 2 minutes)
  /// pour que les graphiques 1h, 6h et 24h soient immédiatement remplis au démarrage.
  List<PvData> generateHistoricalData() {
    final List<PvData> history = [];
    final DateTime now = DateTime.now();
    // 24h * 60min/h / 2min par point = 720 points
    const int totalPoints = 720;
    const int intervalMinutes = 2;

    for (int i = totalPoints; i >= 1; i--) {
      final DateTime timestamp = now.subtract(Duration(minutes: i * intervalMinutes));

      double irradiance = 800 + _random.nextDouble() * 200 - 100;
      double temp = 25 + _random.nextDouble() * 10 - 5;
      double hum = 40 + _random.nextDouble() * 20 - 10;

      double vpv = 35 + _random.nextDouble() * 5 - 2.5;
      double ipv = 8 + _random.nextDouble() * 2 - 1;
      double ppv = vpv * ipv;

      double vcons = 220 + _random.nextDouble() * 10 - 5;
      double icons = 1 + _random.nextDouble() * 0.5 - 0.25;
      double pcons = vcons * icons;

      history.add(PvData(
        irradiance: irradiance,
        temperature: temp,
        humidity: hum,
        vPv: vpv,
        iPv: ipv,
        pPv: ppv,
        vConsumer: vcons,
        iConsumer: icons,
        pConsumer: pcons,
        timestamp: timestamp,
      ));
    }
    return history;
  }

  void startMockStream() {
    _timer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (onDataReceived != null) {
        final now = DateTime.now();
        
        double irradiance = 800 + _random.nextDouble() * 200 - 100;
        double temp = 25 + _random.nextDouble() * 10 - 5;
        double hum = 40 + _random.nextDouble() * 20 - 10;
        
        double vpv = 35 + _random.nextDouble() * 5 - 2.5;
        double ipv = 8 + _random.nextDouble() * 2 - 1;
        double ppv = vpv * ipv;
        
        double vcons = 220 + _random.nextDouble() * 10 - 5;
        double icons = 1 + _random.nextDouble() * 0.5 - 0.25;
        double pcons = vcons * icons;
        
        final data = PvData(
          irradiance: irradiance,
          temperature: temp,
          humidity: hum,
          vPv: vpv,
          iPv: ipv,
          pPv: ppv,
          vConsumer: vcons,
          iConsumer: icons,
          pConsumer: pcons,
          timestamp: now,
        );
        
        onDataReceived!(data);
      }
    });
  }

  void stopStream() {
    _timer?.cancel();
  }
}
