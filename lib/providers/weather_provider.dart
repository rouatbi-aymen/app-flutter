import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/weather_model.dart';
import '../models/installation_pv.dart';
import '../services/weather_service.dart';
import '../services/location_service.dart';

/// Duration before the local cache is considered stale.
const Duration _kCacheTtl = Duration(minutes: 30);

/// WeatherProvider is bound to [AuthProvider] and [InstallationProvider] via [ProxyProvider].
class WeatherProvider with ChangeNotifier {
  final WeatherService _weatherService = WeatherService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── State ────────────────────────────────────────────────────────────────────
  WeatherData? _weatherData;
  WeatherData? get weatherData => _weatherData;

  List<double> _hourlyIrradiance = [];
  List<double> get hourlyIrradiance => _hourlyIrradiance;

  String? _address;
  String? get address => _address;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  double _latitude = 36.8; // Default: Tunis
  double get latitude => _latitude;

  double _longitude = 10.18; // Default: Tunis
  double get longitude => _longitude;

  /// The currently authenticated Firebase user.
  User? _currentUser;

  // ── Public API ────────────────────────────────────────────────────────────────

  /// Called automatically by [ChangeNotifierProxyProvider] when [AuthProvider]
  /// or [InstallationProvider] changes.
  Future<void> updateUser(User? user, InstallationPV? installation) async {
    // If the user hasn't changed AND the installation coordinates are the same as current, return.
    final bool userSame = user?.uid == _currentUser?.uid;
    final bool coordsSame = installation != null &&
        installation.latitude == _latitude &&
        installation.longitude == _longitude;

    if (userSame && (installation == null || coordsSame)) return;
    
    _currentUser = user;

    if (user == null) {
      // Logged-out → clear weather and reset to defaults
      _weatherData = null;
      _hourlyIrradiance = [];
      _latitude = 36.8;
      _longitude = 10.18;
      notifyListeners();
      return;
    }

    if (installation != null) {
      _latitude = installation.latitude;
      _longitude = installation.longitude;
    } else {
      // Fallback: Fetch persisted location from Firestore, then get weather.
      await _loadLocationFromFirestore(user.uid);
    }
    
    await fetchWeather();
    await _fetchAddress();
  }

  /// Persists a new location for the current user and refreshes weather data.
  /// Writes to both SharedPreferences (fast) and Firestore (multi-device sync).
  Future<void> updateLocation(double lat, double lng) async {
    _latitude = lat;
    _longitude = lng;

    // Local fast write
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('latitude', lat);
    await prefs.setDouble('longitude', lng);

    // Remote write (Firestore) so other devices pick it up
    if (_currentUser != null) {
      try {
        await _firestore.collection('users').doc(_currentUser!.uid).set(
          {'latitude': lat, 'longitude': lng},
          SetOptions(merge: true),
        );
      } catch (e) {
        debugPrint('[WeatherProvider] Firestore location update failed: $e');
      }
    }

    // Invalidate cache and re-fetch
    await _clearCache();
    await fetchWeather();
    await _fetchAddress();
  }

  /// Fetch fresh weather for the current lat/lng.
  /// Serves from cache if it is less than [_kCacheTtl] old.
  Future<void> fetchWeather() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // 1 – Try local cache first
      final cached = await _readCache();
      if (cached != null) {
        _weatherData = cached;
        _isLoading = false;
        notifyListeners();
        // Fetch hourly in background
        _fetchHourlyBackground();
        return;
      }

      // 2 – Cache miss → live API call
      _weatherData = await _weatherService.fetchWeather(_latitude, _longitude);
      _hourlyIrradiance =
          await _weatherService.fetchHourlyIrradiance(_latitude, _longitude);

      // Save to cache
      if (_weatherData != null) {
        await _writeCache(_weatherData!);
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Prediction helpers (logic based on WeatherData) ─────────────────────────

  String getPredictionLevel() {
    if (_weatherData == null) return 'Inconnu';
    final irr = _weatherData!.currentIrradiance;
    final clouds = _weatherData!.currentCloudCover;
    if (irr > 600 && clouds < 30) return 'Élevée';
    if (irr > 200) return 'Moyenne';
    return 'Faible';
  }

  double getEstimatedPowerNetW() {
    if (_weatherData == null) return 0.0;
    // Rough estimation
    return _weatherData!.currentIrradiance * 10 * 0.20;
  }

  // ── Private helpers ───────────────────────────────────────────────────────────

  Future<void> _loadLocationFromFirestore(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        _latitude = (data['latitude'] as num?)?.toDouble() ?? _latitude;
        _longitude = (data['longitude'] as num?)?.toDouble() ?? _longitude;
        return;
      }
    } catch (e) {
      debugPrint('[WeatherProvider] Firestore location read failed: $e');
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      _latitude = prefs.getDouble('latitude') ?? 36.8;
      _longitude = prefs.getDouble('longitude') ?? 10.18;
    } catch (_) {}
  }

  String get _cacheKey {
    final uid = _currentUser?.uid ?? 'anonymous';
    // Include coordinates in cache key so changing location doesn't serve old cached weather.
    final latStr = _latitude.toStringAsFixed(2);
    final lngStr = _longitude.toStringAsFixed(2);
    return 'weather_cache_${uid}_${latStr}_$lngStr';
  }
  String get _cacheTimeKey => '${_cacheKey}_time';

  Future<WeatherData?> _readCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTime = prefs.getInt(_cacheTimeKey);
      if (savedTime == null) return null;

      final age = DateTime.now()
          .difference(DateTime.fromMillisecondsSinceEpoch(savedTime));
      if (age > _kCacheTtl) return null;

      final jsonStr = prefs.getString(_cacheKey);
      if (jsonStr == null) return null;

      final map = json.decode(jsonStr) as Map<String, dynamic>;
      return WeatherData.fromCache(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(WeatherData data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, json.encode(data.toJson()));
      await prefs.setInt(
          _cacheTimeKey, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {}
  }

  Future<void> _clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
      await prefs.remove(_cacheTimeKey);
    } catch (_) {}
  }

  Future<void> _fetchHourlyBackground() async {
    try {
      _hourlyIrradiance =
          await _weatherService.fetchHourlyIrradiance(_latitude, _longitude);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _fetchAddress() async {
    try {
      final addr = await LocationService.getAddressFromLatLng(_latitude, _longitude);
      _address = addr;
      notifyListeners();
    } catch (e) {
      debugPrint('[WeatherProvider] Address fetch error: $e');
    }
  }
}
