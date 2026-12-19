import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/core/base/base_response.dart';
import 'package:tracking_app/core/domain/entities/geo_point.dart';
import 'package:tracking_app/core/domain/entities/location_permission_status.dart';
import 'package:tracking_app/features/location_tracking/domain/entities/location_entity.dart';
import 'package:tracking_app/features/location_tracking/domain/entities/location_report_entity.dart';
import 'package:tracking_app/features/location_tracking/domain/entities/route_entity.dart'; // DEMO - remove after demo
import 'package:tracking_app/features/location_tracking/domain/repos/location_repo.dart';
import 'package:tracking_app/features/location_tracking/domain/use_cases/location_tracking_use_case.dart';

class FakeLocationRepo implements LocationRepo {
  @override // DEMO - remove after demo
  void setDemoRoutePoints(List<RoutePointEntity> _) {} // DEMO - remove after demo

  Stream<LocationEntity>? positionStream;
  int getPositionStreamCallCount = 0;

  @override
  Stream<LocationEntity> getPositionStream() {
    getPositionStreamCallCount++;
    return positionStream!;
  }

  @override
  Future<BaseResponse<LocationPermissionStatus>> checkAndRequestPermission() {
    throw UnimplementedError();
  }

  @override
  Future<BaseResponse<LocationPermissionStatus>> checkPermission() {
    throw UnimplementedError();
  }

  @override
  Future<BaseResponse<GeoPoint>> getCurrentPosition() {
    throw UnimplementedError();
  }

  @override
  Future<BaseResponse<GeoPoint?>> getLastKnownPosition() {
    throw UnimplementedError();
  }

  @override
  Future<BaseResponse<RouteEntity>> getRoute({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<BaseResponse<bool>> isLocationServiceEnabled() {
    throw UnimplementedError();
  }

  @override
  Future<BaseResponse<bool>> openAppSettings() {
    throw UnimplementedError();
  }

  @override
  Future<BaseResponse<bool>> openLocationSettings() {
    throw UnimplementedError();
  }

  @override
  Future<BaseResponse<LocationReportEntity>> reportLocation(
    LocationEntity location,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<BaseResponse<LocationPermissionStatus>> requestPermission() {
    throw UnimplementedError();
  }
}

void main() {
  late FakeLocationRepo fakeRepo;
  late LocationTrackingUseCase useCase;

  final tLocation = LocationEntity(
    lat: 30.0444,
    lng: 31.2357,
    recordedAt: DateTime.utc(2026, 10, 23, 12, 0, 0),
  );

  setUp(() {
    fakeRepo = FakeLocationRepo();
    useCase = LocationTrackingUseCase(fakeRepo);
  });

  group('LocationTrackingUseCase', () {
    test('delegates to the repo and returns the expected stream', () async {
      final expectedStream = Stream.fromIterable([tLocation]);
      fakeRepo.positionStream = expectedStream;

      final result = useCase();

      expect(await result.first, tLocation);
      expect(fakeRepo.getPositionStreamCallCount, 1);
    });

    test('increments call counter when invoked', () {
      final expectedStream = Stream<LocationEntity>.empty();
      fakeRepo.positionStream = expectedStream;

      useCase();

      expect(fakeRepo.getPositionStreamCallCount, 1);
    });
  });
}
