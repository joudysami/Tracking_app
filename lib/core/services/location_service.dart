import 'dart:async'; // DEMO - remove after demo
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';
import 'package:tracking_app/core/domain/entities/geo_point.dart';
import 'package:tracking_app/core/domain/entities/location_permission_status.dart';

const bool useDemoLocation = true; // DEMO - remove after demo

@injectable
class LocationService {
  final GeolocatorPlatform geolocator;
  List<GeoPoint>? _demoRoutePoints; // DEMO - remove after demo

  LocationService(this.geolocator);

  // DEMO - remove after demo
  void setDemoRoutePoints(List<GeoPoint> points) {
    // DEMO - remove after demo
    _demoRoutePoints ??= points; // DEMO - remove after demo
  } // DEMO - remove after demo

  Future<bool> isLocationServiceEnabled() async {
    return geolocator.isLocationServiceEnabled();
  }

  LocationPermissionStatus _mapPermission(LocationPermission permission) {
    switch (permission) {
      case LocationPermission.denied:
        return LocationPermissionStatus.denied;
      case LocationPermission.deniedForever:
        return LocationPermissionStatus.deniedForever;
      case LocationPermission.whileInUse:
        return LocationPermissionStatus.whileInUse;
      case LocationPermission.always:
        return LocationPermissionStatus.always;
      case LocationPermission.unableToDetermine:
        return LocationPermissionStatus.unableToDetermine;
    }
  }

  Future<LocationPermissionStatus> checkPermission() async {
    final permission = await geolocator.checkPermission();
    return _mapPermission(permission);
  }

  Future<LocationPermissionStatus> requestPermission() async {
    final permission = await geolocator.requestPermission();
    return _mapPermission(permission);
  }

  Future<bool> openAppSettings() async {
    return geolocator.openAppSettings();
  }

  Future<bool> openLocationSettings() async {
    return geolocator.openLocationSettings();
  }

  Future<GeoPoint> getCurrentPosition() async {
    final position = await geolocator.getCurrentPosition();

    return GeoPoint(latitude: position.latitude, longitude: position.longitude);
  }

  Future<GeoPoint?> getLastKnownPosition() async {
    final position = await geolocator.getLastKnownPosition();
    if (position == null) return null;

    return GeoPoint(latitude: position.latitude, longitude: position.longitude);
  }

  // DEMO - remove after demo
  Stream<GeoPoint> _getDemoPositionStream() {
    // DEMO - remove after demo
    return Stream<GeoPoint>.multi((controller) {
      // DEMO - remove after demo
      var index = 0; // DEMO - remove after demo
      final timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        // DEMO - remove after demo
        final points =
            _demoRoutePoints ?? const <GeoPoint>[]; // DEMO - remove after demo
        if (points.isEmpty) return; // DEMO - remove after demo
        final point = points[index]; // DEMO - remove after demo
        print(
          'LOC service demo lat=${point.latitude}, lng=${point.longitude}',
        ); // DEMO - remove after demo
        controller.add(point); // DEMO - remove after demo
        index++; // DEMO - remove after demo
        if (index == points.length) {
          // DEMO - remove after demo
          timer.cancel(); // DEMO - remove after demo
          unawaited(controller.close()); // DEMO - remove after demo
        } // DEMO - remove after demo
      }); // DEMO - remove after demo
      controller.onCancel = timer.cancel; // DEMO - remove after demo
    }); // DEMO - remove after demo
  } // DEMO - remove after demo

  Stream<GeoPoint> getPositionStream() {
    if (useDemoLocation) {
      // DEMO - remove after demo
      return _getDemoPositionStream(); // DEMO - remove after demo
    } // DEMO - remove after demo
    return geolocator
        .getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 0,
          ),
        )
        .map((position) {
          print(
            'LOC service lat=${position.latitude}, '
            'lng=${position.longitude}, mocked=${position.isMocked}',
          );
          return GeoPoint(
            latitude: position.latitude,
            longitude: position.longitude,
          );
        });
  }
}
