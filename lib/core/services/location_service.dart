import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class CustomerGpsResult {
  final double lat;
  final double lng;
  final String formattedAddress;

  const CustomerGpsResult({
    required this.lat,
    required this.lng,
    this.formattedAddress = '',
  });
}

class CustomerLocationService {
  CustomerLocationService._();

  static double distanceKmBetween(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final meters = Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
    return double.parse((meters / 1000.0).toStringAsFixed(2));
  }

  static Future<CustomerGpsResult?> detectCurrentLocation() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return null;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      String formatted = '';
      try {
        final placemarks = await Geocoding().placemarkFromCoordinates(
          pos.latitude,
          pos.longitude,
        );
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          formatted = [
            p.name,
            p.subLocality,
            p.locality,
            p.administrativeArea,
            p.postalCode,
          ]
              .whereType<String>()
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toSet()
              .join(', ');
        }
      } catch (e) {
        debugPrint('[CustomerLocationService] Reverse geocode skipped: $e');
      }

      return CustomerGpsResult(
        lat: pos.latitude,
        lng: pos.longitude,
        formattedAddress: formatted,
      );
    } catch (e) {
      debugPrint('[CustomerLocationService] GPS detection failed: $e');
      return null;
    }
  }

  static Future<CustomerGpsResult?> geocodeAddress(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return null;

    try {
      final locations = await Geocoding().locationFromAddress(trimmed);
      if (locations.isEmpty) return null;
      final loc = locations.first;
      return CustomerGpsResult(
        lat: loc.latitude,
        lng: loc.longitude,
        formattedAddress: trimmed,
      );
    } catch (e) {
      debugPrint('[CustomerLocationService] Forward geocode skipped: $e');
      return null;
    }
  }
}
