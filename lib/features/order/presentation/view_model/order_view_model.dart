import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:tracking_app/core/base/base_response.dart';
import 'package:tracking_app/core/error/app_error.dart';
import 'package:tracking_app/features/home/domain/entity/avaliable_order_entity.dart';
import 'package:tracking_app/features/home/domain/entity/claim_order_entity.dart';
import 'package:tracking_app/features/location_tracking/presentation/view/location_tracking_view_model/location_tracking_event.dart';
import 'package:tracking_app/features/location_tracking/presentation/view/location_tracking_view_model/location_tracking_view_model.dart';
import 'package:tracking_app/features/order/core/order_status_progress.dart';
import 'package:tracking_app/features/order/domain/enitiy/order_details_entity.dart';
import 'package:tracking_app/features/order/domain/use_case/confirm_delivery_usecase.dart';
import 'package:tracking_app/features/order/domain/use_case/order_status_use_case.dart';
import 'package:tracking_app/features/home/domain/use_case/get_assigned_order_usecase.dart';
import 'package:tracking_app/features/order/presentation/view_model/order_event.dart';
import 'package:tracking_app/features/order/presentation/view_model/order_state.dart';

@injectable
class OrderViewModel extends Cubit<OrderState> {
  final UpdateOrderStatusUseCase updateOrderStatusUseCase;
  final ConfirmDeliveryUseCase confirmDeliveryUseCase;
  final GetAssignedOrderUseCase getAssignedOrderUseCase;
  final LocationTrackingViewModel? locationTrackingViewModel;

  OrderViewModel({
    required this.updateOrderStatusUseCase,
    required this.confirmDeliveryUseCase,
    required this.getAssignedOrderUseCase,
    this.locationTrackingViewModel,
  }) : super(const OrderState());

  void doEvent(OrderEvent event) {
    switch (event) {
      case InitializeOrderEvent():
        _initializeOrder(event.order);
      case UpdateOrderStatusEvent():
        _updateStatus(
          orderId: event.orderId,
          status: event.status,
          note: event.note,
        );
      case ConfirmOrderDeliveryEvent():
        _confirmDelivery(event.orderId);
      case NextStatus():
        _nextStatus();
    }
  }

  Future<({bool finished, String? errorMessage})>
  checkFinishedOnBackend() async {
    final result = await getAssignedOrderUseCase();

    switch (result) {
      case SuccessResponse(data: final assignedOrder):
        final finished =
            assignedOrder == null ||
            normalizeOrderStatus(assignedOrder.status) == 'delivered';
        return (finished: finished, errorMessage: null);
      case ErrorResponse(appError: final appError):
        return (finished: false, errorMessage: appError.message);
    }
  }

  /// Converts the raw route extra (any order entity type) into
  /// [OrderDetailsEntity] and stores it in [state.order] so that
  /// [_nextStatus] always has a non-null order to work with.
  void _initializeOrder(Object? raw) {
    OrderDetailsEntity? initializedOrder;

    if (raw is OrderDetailsEntity) {
      initializedOrder = raw;
    } else if (raw is AvailableOrderEntity) {
      initializedOrder = OrderDetailsEntity.fromAvailableOrder(raw);
    } else if (raw is ClaimedOrderEntity) {
      initializedOrder = OrderDetailsEntity.fromClaimedOrder(raw);
    }

    if (initializedOrder != null) {
      emit(state.copyWith(order: initializedOrder));
      _syncLocationTracking(initializedOrder.status);
    }
  }

  Future<void> _nextStatus() async {
    final currentOrder = state.order;
    if (currentOrder == null || state.isActionLoading) return;

    // Every driver stage, the last one included, goes through the status
    // endpoint: the backend's confirm-delivery endpoint is the customer's.
    final nextStatus = getNextOrderStatus(currentOrder.status);
    if (nextStatus == null) return;

    await _updateStatus(
      orderId: currentOrder.orderId,
      status: nextStatus,
      note: 'Status updated to $nextStatus',
    );
  }

  Future<void> _syncLocationTracking(String? status) async {
    final normalizedStatus = normalizeOrderStatus(status ?? '');

    if (normalizedStatus == 'out_for_delivery') {
      final trackingViewModel = locationTrackingViewModel;
      if (trackingViewModel == null) return;

      await trackingViewModel.doEvent(LocationTrackingStarted());
      await trackingViewModel.doEvent(LocationReportingStarted());
      return;
    }

    if (normalizedStatus == 'delivered' || normalizedStatus == 'cancelled') {
      final trackingViewModel = locationTrackingViewModel;
      if (trackingViewModel == null) return;

      await trackingViewModel.doEvent(LocationReportingStopped());
      await trackingViewModel.doEvent(LocationTrackingStopped());
    }
  }

  Future<void> _updateStatus({
    required String orderId,
    required String status,
    required String note,
  }) async {
    if (state.isActionLoading) return;

    emit(
      state.copyWith(
        updateStatusState: state.updateStatusState.copyWith(
          isLoading: true,
          errorMessage: '',
        ),
      ),
    );
    final result = await updateOrderStatusUseCase(
      orderId: orderId,
      status: status,
      note: note,
    );

    switch (result) {
      case SuccessResponse():
        final current = state.order;
        final updated =
            (current ??
                    OrderDetailsEntity(
                      orderId: orderId,
                      orderNumber: orderId,
                      status: status,
                      createdAt: DateTime.now().toIso8601String(),
                      customerName: '',
                      customerAddress: '',
                      storeName: '',
                      storeAddress: '',
                      totalAmount: 0,
                      paymentMethod: '',
                      items: const [],
                    ))
                .copyWith(status: status);

        emit(
          state.copyWith(
            order: updated,
            updateStatusState: state.updateStatusState.copyWith(
              isLoading: false,
              errorMessage: '',
              data: updated,
            ),
          ),
        );
        _syncLocationTracking(updated.status);

      case ErrorResponse(appError: final appError):
        emit(
          state.copyWith(
            activeOrderMissing: appError is NotFoundError,
            updateStatusState: state.updateStatusState.copyWith(
              isLoading: false,
              errorMessage: appError.message,
            ),
          ),
        );
    }
  }

  Future<void> _confirmDelivery(String orderId) async {
    if (state.isActionLoading) return;

    emit(
      state.copyWith(
        confirmDeliveryState: state.confirmDeliveryState.copyWith(
          isLoading: true,
          errorMessage: '',
        ),
      ),
    );

    final result = await confirmDeliveryUseCase(orderId: orderId);

    switch (result) {
      case SuccessResponse(data: final data):
        final updated = state.order?.copyWith(status: 'delivered');
        emit(
          state.copyWith(
            order: updated,
            confirmDeliveryState: state.confirmDeliveryState.copyWith(
              isLoading: false,
              errorMessage: '',
              data: data,
            ),
          ),
        );
        _syncLocationTracking(updated?.status);

      case ErrorResponse(appError: final appError):
        emit(
          state.copyWith(
            confirmDeliveryState: state.confirmDeliveryState.copyWith(
              isLoading: false,
              errorMessage: appError.message,
            ),
          ),
        );
    }
  }

  @override
  Future<void> close() async {
    final trackingViewModel = locationTrackingViewModel;
    if (trackingViewModel != null) {
      await trackingViewModel.doEvent(LocationReportingStopped());
      await trackingViewModel.doEvent(LocationTrackingStopped());
    }
    return super.close();
  }
}
