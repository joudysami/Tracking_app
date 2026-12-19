import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:latlong2/latlong.dart';
import 'package:tracking_app/core/constant/app_constants.dart';
import 'package:tracking_app/core/localization/local_key.dart';
import 'package:tracking_app/core/theme/app_color.dart';
import 'package:tracking_app/features/location_tracking/data/models/map_party_model.dart';
import 'package:tracking_app/features/location_tracking/domain/entities/location_entity.dart';
import 'package:tracking_app/features/location_tracking/domain/entities/route_entity.dart';
import 'package:tracking_app/features/location_tracking/presentation/view/location_tracking_view_model/location_tracking_state.dart';
import 'package:tracking_app/features/location_tracking/presentation/view/location_tracking_view_model/location_tracking_view_model.dart';
import 'package:tracking_app/features/location_tracking/presentation/view/widgets/map_pill.dart';

class OrderMapMapView extends StatefulWidget {
  final LatLng initialDriverPoint;
  final MapPartyModel target;
  final bool isPickup;

  const OrderMapMapView({
    super.key,
    required this.initialDriverPoint,
    required this.target,
    required this.isPickup,
  });

  @override
  State<OrderMapMapView> createState() => _OrderMapMapViewState();
}

class _OrderMapMapViewState extends State<OrderMapMapView> {
  final MapController _mapController = MapController();
  bool _isMapReady = false;

  void _moveToLocation(LocationEntity? location) {
    if (!_isMapReady || location == null) return;

    _mapController.move(
      LatLng(location.lat, location.lng),
      _mapController.camera.zoom,
    );
  }

  void _fitRoute(BuildContext context, List<RoutePointEntity> routePoints) {
    final points = [
      LatLng(
        widget.initialDriverPoint.latitude,
        widget.initialDriverPoint.longitude,
      ),
      widget.target.location,
      ...routePoints.map((point) => LatLng(point.latitude, point.longitude)),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: EdgeInsets.fromLTRB(
            48.w,
            80.h,
            48.w,
            MediaQuery.sizeOf(context).height * .35 + 32.h,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final cameraPoints = [widget.initialDriverPoint, widget.target.location];

    return BlocListener<LocationTrackingViewModel, LocationTrackingState>(
      listenWhen: (previous, current) =>
          previous.routePoints != current.routePoints,
      listener: (context, state) => _fitRoute(context, state.routePoints),
      child: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          onMapReady: () {
            _isMapReady = true;
            _moveToLocation(
              context.read<LocationTrackingViewModel>().state.currentLocation,
            );
          },
          initialCameraFit: CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(cameraPoints),
            padding: EdgeInsets.fromLTRB(
              48.w,
              80.h,
              48.w,
              MediaQuery.sizeOf(context).height * .35 + 32.h,
            ),
          ),
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
          ),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: AppConstants.packageName,
          ),
          BlocListener<LocationTrackingViewModel, LocationTrackingState>(
            listenWhen: (previous, current) =>
                previous.currentLocation != current.currentLocation,
            listener: (context, state) =>
                _moveToLocation(state.currentLocation),
            child: const SizedBox.shrink(),
          ),

          // Rebuild the route layer only when route points change.
          BlocSelector<
            LocationTrackingViewModel,
            LocationTrackingState,
            List<RoutePointEntity>
          >(
            selector: (state) => state.routePoints,
            builder: (context, routePoints) {
              if (routePoints.length < 2) {
                return const SizedBox.shrink();
              }

              final points = routePoints
                  .map((point) => LatLng(point.latitude, point.longitude))
                  .toList();

              return PolylineLayer(
                polylines: [
                  Polyline(
                    points: points,
                    strokeWidth: 3,
                    color: context.colors.pink,
                  ),
                ],
              );
            },
          ),

          // Rebuild the markers only when the driver's location changes.
          BlocSelector<
            LocationTrackingViewModel,
            LocationTrackingState,
            LocationEntity?
          >(
            selector: (state) => state.currentLocation,
            builder: (context, currentLocation) {
              final driverPoint = currentLocation == null
                  ? widget.initialDriverPoint
                  : LatLng(currentLocation.lat, currentLocation.lng);
              print(
                'LOC marker lat=${driverPoint.latitude}, '
                'lng=${driverPoint.longitude}',
              );

              return MarkerLayer(
                markers: [
                  Marker(
                    point: driverPoint,
                    width: 110.w,
                    height: 30.h,
                    child: Center(
                      child: MapPill(
                        label: LocaleKeys.orderMapYourLocation.tr(),
                        icon: Icons.my_location,
                      ),
                    ),
                  ),
                  Marker(
                    point: widget.target.location,
                    width: 110.w,
                    height: 30.h,
                    child: Center(
                      child: MapPill(
                        label: widget.isPickup
                            ? widget.target.name
                            : LocaleKeys.orderMapUser.tr(),
                        icon: widget.isPickup
                            ? Icons.local_florist
                            : Icons.home,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
