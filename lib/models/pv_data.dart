class PvData {
  final double irradiance;
  final double temperature;
  final double humidity;
  
  final double vPv;
  final double iPv;
  final double pPv;
  
  final double vConsumer;
  final double iConsumer;
  final double pConsumer;
  
  final DateTime timestamp;

  PvData({
    required this.irradiance,
    required this.temperature,
    required this.humidity,
    required this.vPv,
    required this.iPv,
    required this.pPv,
    required this.vConsumer,
    required this.iConsumer,
    required this.pConsumer,
    required this.timestamp,
  });

  factory PvData.empty() {
    return PvData(
      irradiance: 0.0,
      temperature: 0.0,
      humidity: 0.0,
      vPv: 0.0,
      iPv: 0.0,
      pPv: 0.0,
      vConsumer: 0.0,
      iConsumer: 0.0,
      pConsumer: 0.0,
      timestamp: DateTime.now(),
    );
  }
}

class PredictionData {
  final double predictedVPv;
  final double predictedIPv;
  final double predictedPPv;
  final DateTime targetTime;

  PredictionData({
    required this.predictedVPv,
    required this.predictedIPv,
    required this.predictedPPv,
    required this.targetTime,
  });
}
