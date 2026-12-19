import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/app/router/app_routes.dart';
import 'package:tracking_app/core/base/base_response.dart';
import 'package:tracking_app/core/base/base_state.dart';
import 'package:tracking_app/features/home/domain/entity/avaliable_order_entity.dart';
import 'package:tracking_app/features/home/domain/entity/claim_order_entity.dart';
import 'package:tracking_app/features/home/domain/entity/pagenation_entity.dart';
import 'package:tracking_app/features/home/domain/repo/home_repo.dart';
import 'package:tracking_app/features/home/domain/use_case/claim_order_usecase.dart';
import 'package:tracking_app/features/home/domain/use_case/get_assigned_order_usecase.dart';
import 'package:tracking_app/features/home/domain/use_case/get_available_order_usecase.dart';
import 'package:tracking_app/features/home/presentation/view/screen/home_screen.dart';
import 'package:tracking_app/features/home/presentation/view/widgets/accept_button.dart';
import 'package:tracking_app/features/home/presentation/view_model/home_event.dart';
import 'package:tracking_app/features/home/presentation/view_model/home_view_model.dart';
import 'package:tracking_app/features/order/domain/enitiy/confirm_delivery_entity.dart';
import 'package:tracking_app/features/order/domain/enitiy/order_details_entity.dart';
import 'package:tracking_app/features/order/domain/repo/order_repo.dart';
import 'package:tracking_app/features/order/domain/use_case/confirm_delivery_usecase.dart';
import 'package:tracking_app/features/order/domain/use_case/order_status_use_case.dart';
import 'package:tracking_app/features/order/presentation/order_details/view/screen/order_details_screen.dart';
import 'package:tracking_app/features/order/presentation/view_model/order_event.dart';
import 'package:tracking_app/features/order/presentation/view_model/order_view_model.dart';

import '../../../support/home_test_support.dart';
import '../../../support/test_localization.dart';

void main() {
  setUpAll(loadEnglishTranslations);

  testWidgets(
    'accepting an order claims it, refreshes the list, and opens its details',
    (tester) async {
      final cubit = _RecordingHomeCubit()..show([_order('a'), _order('b')]);
      addTearDown(cubit.close);

      await tester.pumpWidget(_app(cubit));
      await tester.pumpAndSettle();

      expect(find.text('Store a'), findsOneWidget);
      expect(find.text('Store b'), findsOneWidget);

      await tester.tap(find.byType(AcceptButton).first);
      await tester.pumpAndSettle();

      expect(find.byType(OrderDetailsScreen), findsOneWidget);
      expect(find.text('Store a'), findsOneWidget);
      expect(find.text('Store b'), findsNothing);
      expect(cubit.events, hasLength(2));
      expect(cubit.events[0], isA<ClaimOrderEvent>());
      expect((cubit.events[0] as ClaimOrderEvent).orderId, 'a');
      expect(cubit.events[1], isA<GetAvailableOrdersEvent>());

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(OrderDetailsScreen), findsNothing);
      expect(find.text('Store a'), findsOneWidget);
      expect(find.text('Store b'), findsOneWidget);
    },
  );
}

Widget _app(HomeCubit cubit) {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.orderDetails,
        builder: (context, state) {
          return BlocProvider(
            create: (_) => OrderViewModel(
              updateOrderStatusUseCase: UpdateOrderStatusUseCase(
                _UnusedOrderRepo(),
              ),
              confirmDeliveryUseCase: ConfirmDeliveryUseCase(_UnusedOrderRepo()),
              getAssignedOrderUseCase: GetAssignedOrderUseCase(
                _UnusedHomeRepo(),
              ),
            )..doEvent(InitializeOrderEvent(state.extra)),
            child: OrderDetailsScreen(order: state.extra),
          );
        },
      ),
    ],
  );

  return MultiBlocProvider(
    providers: [
      BlocProvider.value(value: cubit),
      BlocProvider(create: (_) => createTestLocationTrackingViewModel()),
    ],
    child: ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, _) => MaterialApp.router(routerConfig: router),
    ),
  );
}

class _RecordingHomeCubit extends HomeCubit {
  _RecordingHomeCubit()
    : super(
        getAvailableOrdersUseCase: GetAvailableOrdersUseCase(_UnusedHomeRepo()),
        claimOrderUseCase: ClaimOrderUseCase(_UnusedHomeRepo()),
        getAssignedOrderUseCase: GetAssignedOrderUseCase(_UnusedHomeRepo()),
      );

  final List<HomeEvent> events = [];

  @override
  void doEvent(HomeEvent event) => events.add(event);

  void show(List<AvailableOrderEntity> orders) {
    emit(state.copyWith(ordersState: BaseState(data: orders)));
  }
}

class _UnusedHomeRepo implements HomeRepo {
  @override
  Future<
    BaseResponse<
      ({List<AvailableOrderEntity> orders, PaginationEntity pagination})
    >
  >
  getAvailableOrders({required int page, required int pageSize}) {
    throw UnimplementedError();
  }

  @override
  Future<BaseResponse<ClaimedOrderEntity>> claimOrder({
    required String orderId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<BaseResponse<ClaimedOrderEntity?>> getAssignedOrder() async {
    return const SuccessResponse(null);
  }
}

class _UnusedOrderRepo implements OrderRepo {
  @override
  Future<BaseResponse<OrderDetailsEntity>> updateStatus({
    required String orderId,
    required String status,
    required String note,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<BaseResponse<ConfirmDeliveryEntity>> confirmDelivery({
    required String orderId,
  }) {
    throw UnimplementedError();
  }
}

AvailableOrderEntity _order(String id) {
  return AvailableOrderEntity(
    orderId: id,
    customerName: 'Customer $id',
    customerAddress: 'User $id',
    storeId: 'store-$id',
    storeName: 'Store $id',
    storeAddress: 'Pickup $id',
    totalAmount: 10,
    status: 'pending',
    createdAt: DateTime(2024, 9, 3, 11),
  );
}
