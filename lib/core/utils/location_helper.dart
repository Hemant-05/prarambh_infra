import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class DeviceLocationData {
  final double latitude;
  final double longitude;
  final String address;

  const DeviceLocationData({
    required this.latitude,
    required this.longitude,
    required this.address,
  });
}

class LocationHelper {
  static final Map<String, String> _addressCache = {};

  static Future<DeviceLocationData?> fetchCurrentLocationWithAddress() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled. Please enable GPS.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Location permission is required for site visit photos.');
    }

    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } catch (_) {
      position = await Geolocator.getLastKnownPosition();
    }

    if (position == null) {
      throw Exception('Unable to determine device location.');
    }

    final address = await resolveAddress(
      position.latitude,
      position.longitude,
    );

    return DeviceLocationData(
      latitude: position.latitude,
      longitude: position.longitude,
      address: address,
    );
  }

  static Future<String> resolveAddress(double lat, double lng) async {
    final cacheKey = '${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)}';
    final cached = _addressCache[cacheKey];
    if (cached != null) return cached;

    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final parts = <String>[
          if ((p.name ?? '').trim().isNotEmpty) p.name!.trim(),
          if ((p.street ?? '').trim().isNotEmpty &&
              p.street!.trim() != (p.name ?? '').trim())
            p.street!.trim(),
          if ((p.subLocality ?? '').trim().isNotEmpty) p.subLocality!.trim(),
          if ((p.locality ?? '').trim().isNotEmpty) p.locality!.trim(),
          if ((p.subAdministrativeArea ?? '').trim().isNotEmpty &&
              p.subAdministrativeArea!.trim() != (p.locality ?? '').trim())
            p.subAdministrativeArea!.trim(),
          if ((p.administrativeArea ?? '').trim().isNotEmpty)
            p.administrativeArea!.trim(),
          if ((p.postalCode ?? '').trim().isNotEmpty) p.postalCode!.trim(),
          if ((p.country ?? '').trim().isNotEmpty) p.country!.trim(),
        ];
        final formatted = parts.join(', ');
        if (formatted.isNotEmpty) {
          _addressCache[cacheKey] = formatted;
          return formatted;
        }
      }
    } catch (e) {
      debugPrint('Reverse geocoding failed: $e');
    }

    return '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
  }

  static Future<void> openInMaps(
    BuildContext context,
    double lat,
    double lng,
  ) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Maps application.')),
      );
    }
  }
}
