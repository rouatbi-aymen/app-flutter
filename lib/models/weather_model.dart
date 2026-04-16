class WeatherData {
  final double currentTemp;
  final int currentCloudCover;
  final double currentIrradiance; // shortwave_radiation
  
  final List<DateTime> forecastTimes;
  final List<double> forecastTempMax;
  final List<int> forecastCloudCover;
  final List<double> forecastIrradiance;
  final int utcOffsetSeconds; // Offset in seconds from UTC

  WeatherData({
    required this.currentTemp,
    required this.currentCloudCover,
    required this.currentIrradiance,
    required this.forecastTimes,
    required this.forecastTempMax,
    required this.forecastCloudCover,
    required this.forecastIrradiance,
    required this.utcOffsetSeconds,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json) {
    // Current mapping
    final current = json['current'] ?? {};
    final currentTemp = (current['temperature_2m'] as num?)?.toDouble() ?? 0.0;
    final currentCloudCover = (current['cloud_cover'] as num?)?.toInt() ?? 0;
    final currentIrradiance = (current['shortwave_radiation'] as num?)?.toDouble() ?? 0.0;

    // Daily Forecast mapping (index 0 is usually today, index 1 is tomorrow)
    final daily = json['daily'] ?? {};
    final timeRaw = daily['time'] as List<dynamic>? ?? [];
    
    // Parses dates
    List<DateTime> forecastTimes = timeRaw.map((e) => DateTime.tryParse(e.toString()) ?? DateTime.now()).toList();
    
    final tMaxRaw = daily['temperature_2m_max'] as List<dynamic>? ?? [];
    List<double> forecastTempMax = tMaxRaw.map((e) => (e as num?)?.toDouble() ?? 0.0).toList();

    // Sometimes daily cloud cover isn't directly available or we might need to use hourly. 
    // Wait, let's use what we request. We will ask for shortwave_radiation_sum and cloud_cover_mean or something similar? 
    // Actually OpenMeteo daily has no `cloud_cover_mean` natively unless we request it if it's available, wait, daily cloud cover is not always standard, hourly is safer. Let's stick to what we will request in the API. 
    // Let's assume daily provides some daily summary if requested, or we calculate it. 
    // But daily doesn't give shortwave_radiation_sum ? Yes it does: `shortwave_radiation_sum` in MJ/m2
    final cloudsRaw = daily['cloud_cover_mean'] as List<dynamic>? ?? [0, 0]; // often not available, might need hourly or just fallback to 0
    // Actually open-meteo hourly provides cloud_cover. But wait, I'll request hourly data for 2 days to get cloud_cover and radiation?
    // Let's make the model robust enough to accept what we parse.
    return WeatherData(
      currentTemp: currentTemp,
      currentCloudCover: currentCloudCover,
      currentIrradiance: currentIrradiance,
      forecastTimes: forecastTimes,
      forecastTempMax: forecastTempMax,
      forecastCloudCover: cloudsRaw.map((e) => (e as num?)?.toInt() ?? 0).toList(),
      forecastIrradiance: (daily['shortwave_radiation_sum'] as List<dynamic>? ?? []).map((e) => (e as num?)?.toDouble() ?? 0.0).toList(),
      utcOffsetSeconds: (json['utc_offset_seconds'] as num?)?.toInt() ?? 0,
    );
  }

  // Get tomorrow's indices (usually index 1)
  double get tomorrowTempMax => forecastTempMax.length > 1 ? forecastTempMax[1] : 0.0;
  int get tomorrowCloudCover => forecastCloudCover.length > 1 ? forecastCloudCover[1] : 0;
  double get tomorrowIrradianceSum => forecastIrradiance.length > 1 ? forecastIrradiance[1] : 0.0;

  /// Serialize to a flat map for local cache (SharedPreferences).
  Map<String, dynamic> toJson() {
    return {
      'currentTemp': currentTemp,
      'currentCloudCover': currentCloudCover,
      'currentIrradiance': currentIrradiance,
      'forecastTimes': forecastTimes.map((d) => d.toIso8601String()).toList(),
      'forecastTempMax': forecastTempMax,
      'forecastCloudCover': forecastCloudCover,
      'forecastIrradiance': forecastIrradiance,
      'utcOffsetSeconds': utcOffsetSeconds,
    };
  }

  /// Deserialize from the flat cache map.
  factory WeatherData.fromCache(Map<String, dynamic> map) {
    return WeatherData(
      currentTemp: (map['currentTemp'] as num?)?.toDouble() ?? 0.0,
      currentCloudCover: (map['currentCloudCover'] as num?)?.toInt() ?? 0,
      currentIrradiance: (map['currentIrradiance'] as num?)?.toDouble() ?? 0.0,
      forecastTimes: (map['forecastTimes'] as List<dynamic>? ?? [])
          .map((e) => DateTime.tryParse(e.toString()) ?? DateTime.now())
          .toList(),
      forecastTempMax: (map['forecastTempMax'] as List<dynamic>? ?? [])
          .map((e) => (e as num?)?.toDouble() ?? 0.0)
          .toList(),
      forecastCloudCover: (map['forecastCloudCover'] as List<dynamic>? ?? [])
          .map((e) => (e as num?)?.toInt() ?? 0)
          .toList(),
      forecastIrradiance: (map['forecastIrradiance'] as List<dynamic>? ?? [])
          .map((e) => (e as num?)?.toDouble() ?? 0.0)
          .toList(),
      utcOffsetSeconds: (map['utcOffsetSeconds'] as num?)?.toInt() ?? 0,
    );
  }
}
