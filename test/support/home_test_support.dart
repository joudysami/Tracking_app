import 'package:tracking_app/core/base/base_response.dart';
import 'package:tracking_app/core/domain/entities/geo_point.dart';
import 'package:tracking_app/core/domain/entities/location_permission_status.dart';
import 'package:tracking_app/core/services/distance_service.dart';
import 'package:tracking_app/features/location_tracking/domain/entities/location_entity.dart';
import 'package:tracking_app/features/location_tracking/domain/entities/location_report_entity.dart';
import 'package:tracking_app/features/location_tracking/domain/entities/route_entity.dart';
import 'package:tracking_app/features/location_tracking/domain/repos/location_repo.dart';
import 'package:tracking_app/features/location_tracking/domain/use_cases/check_and_request_location_permission_use_case.dart';
import 'package:tracking_app/features/location_tracking/domain/use_cases/get_route_use_case.dart';
import 'package:tracking_app/features/location_tracking/domain/use_cases/is_location_service_enabled_use_case.dart';
import 'package:tracking_app/features/location_tracking/domain/use_cases/location_reporting_use_case.dart';
import 'package:tracking_app/features/location_tracking/domain/use_cases/location_tracking_use_case.dart';
import 'package:tracking_app/features/location_tracking/domain/use_cases/open_app_settings_use_case.dart';
import 'package:tracking_app/features/location_tracking/domain/use_cases/open_location_settings_use_case.dart';
import 'package:tracking_app/features/location_tracking/presentation/view/location_tracking_view_model/location_tracking_view_model.dart';

/// Location repo for screens that only need a [LocationTrackingViewModel]
/// in the widget tree and never trigger tracking events.
class UnusedLocationRepo implements LocationRepo {
  const UnusedLocationRepo();

  @override
  Future<BaseResponse<bool>> isLocationServiceEnabled() async {
    return const SuccessResponse(true);
  }

  @override
  Future<BaseResponse<LocationPermissionStatus>>
  checkAndRequestPermission() async {
    return const SuccessResponse(LocationPermissionStatus.whileInUse);
  }

  @override
  Future<BaseResponse<LocationPermissionStatus>> checkPermission() async {
    return const SuccessResponse(LocationPermissionStatus.whileInUse);
  }

  @override
  Future<BaseResponse<LocationPermissionStatus>> requestPermission() async {
    return const SuccessResponse(LocationPermissionStatus.whileInUse);
  }

  @override
  Future<BaseResponse<bool>> openLocationSettings() async {
    return const SuccessResponse(true);
  }

  @override
  Future<BaseResponse<bool>> openAppSettings() async {
    return const SuccessResponse(true);
  }

  @override
  Stream<LocationEntity> getPositionStream() => const Stream.empty();

  @override
  void setDemoRoutePoints(List<RoutePointEntity> points) {}

  @override
  Future<BaseResponse<GeoPoint>> getCurrentPosition() async {
    return const SuccessResponse(GeoPoint(latitude: 0, longitude: 0));
  }

  @override
  Future<BaseResponse<GeoPoint?>> getLastKnownPosition() async {
    return const SuccessResponse<GeoPoint?>(null);
  }

  @override
  Future<BaseResponse<LocationReportEntity>> reportLocation(
    LocationEntity location,
  ) {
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
}

LocationTrackingViewModel createTestLocationTrackingViewModel() {
  const repo = UnusedLocationRepo();
  return LocationTrackingViewModel(
    LocationTrackingUseCase(repo),
    LocationReportingUseCase(repo, DistanceService()),
    CheckAndRequestLocationPermissionUseCase(repo),
    IsLocationServiceEnabledUseCase(repo),
    OpenAppSettingsUseCase(repo),
    OpenLocationSettingsUseCase(repo),
    GetRouteUseCase(repo),
  );
}
