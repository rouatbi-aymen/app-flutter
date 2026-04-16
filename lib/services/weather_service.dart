import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';
import 'dart:io';

class WeatherService {
  // Open-Meteo doesn't require an API key
  static const String baseUrl = 'https://api.open-meteo.com/v1/forecast';

  Future<WeatherData> fetchWeather(double lat, double lng) async {
    try {
      final url = Uri.parse(
          '$baseUrl?latitude=$lat&longitude=$lng'
          '&current=temperature_2m,cloud_cover,shortwave_radiation'
          '&daily=temperature_2m_max,shortwave_radiation_sum'
          '&timezone=auto');

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return WeatherData.fromJson(data);
      } else {
        throw Exception('Failed to load weather: ${response.statusCode}');
      }
    } on SocketException {
      throw Exception('Network error: No Internet Connection');
    } on Exception catch (e) {
      throw Exception('An error occurred: $e');
    }
  }

  // To draw the 24h prediction chart, we need hourly shortwave_radiation
  Future<List<double>> fetchHourlyIrradiance(double lat, double lng) async {
    try {
      final url = Uri.parse(
          '$baseUrl?latitude=$lat&longitude=$lng'
          '&hourly=shortwave_radiation'
          '&forecast_days=2'
          '&timezone=auto');

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final hourly = data['hourly'] ?? {};
        final radiationRaw = hourly['shortwave_radiation'] as List<dynamic>? ?? [];
        
        return radiationRaw.map((e) => (e as num?)?.toDouble() ?? 0.0).toList();
      } else {
         throw Exception('Failed to load hourly data');
      }
    } catch (e) {
      return [];
    }
  }
}
