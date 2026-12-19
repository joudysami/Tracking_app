import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/core/base/base_response.dart';
import 'package:tracking_app/core/localization/local_key.dart';
import 'package:tracking_app/features/home/domain/entity/avaliable_order_entity.dart';
import 'package:tracking_app/features/home/domain/entity/claim_order_entity.dart';
import 'package:tracking_app/features/home/domain/entity/pagenation_entity.dart';
import 'package:tracking_app/features/home/domain/repo/home_repo.dart';
import 'package:tracking_app/features/home/domain/use_case/get_assigned_order_usecase.dart';
import 'package:tracking_app/features/order/domain/enitiy/confirm_delivery_entity.dart';
import 'package:tracking_app/features/order/domain/enitiy/order_details_entity.dart';
import 'package:tracking_app/features/order/domain/repo/order_repo.dart';
import 'package:tracking_app/features/order/domain/use_case/confirm_delivery_usecase.dart';
import 'package:tracking_app/features/order/domain/use_case/order_status_use_case.dart';
import 'package:tracking_app/features/order/presentation/order_details/view/screen/order_details_screen.dart';
import 'package:tracking_app/features/order/presentation/order_details/view/widgets/order_progress_bar.dart';
import 'package:tracking_app/features/order/presentation/view_model/order_event.dart';
import 'package:tracking_app/features/order/presentation/view_model/order_view_model.dart';

import '../../../../../../support/test_localization.dart';

void main() {
  setUp(() async {
    await loadEnglishTranslations();
  });

  testWidgets('shows the selected order and all sections matching design', (
    tester,
  ) async {
    await _pumpDetails(tester, _order(status: 'Picked'));

    expect(find.text(LocaleKeys.orderDetailsTitle.tr()), findsWidgets);
    expect(find.textContaining(LocaleKeys.statusPicked.tr()), findsOneWidget);
    expect(find.textContaining('order-42'), findsOneWidget);
    expect(find.text('Flowery store'), findsOneWidget);
    expect(find.text('20th st, Sheikh Zayed, Giza'), findsWidgets);
    expect(find.text('Nour mohamed'), findsOneWidget);
    expect(find.text(LocaleKeys.orderDetailsTotal.tr()), findsOneWidget);
    expect(find.textContaining('3000'), findsOneWidget);
    expect(
      tester.widget<OrderProgressBar>(find.byType(OrderProgressBar)).completed,
      2,
    );

    expect(find.byIcon(Icons.phone_outlined), findsNWidgets(2));
    expect(find.byIcon(Icons.chat_bubble_outline), findsNWidgets(2));
    expect(find.text(LocaleKeys.orderDetailsStartDeliver.tr()), findsOneWidget);
    expect(
      find.text(LocaleKeys.orderDetailsPaymentMethod.tr()),
      findsOneWidget,
    );
    expect(find.text('Red roses,15 Pink Rose Bouquet'), findsWidgets);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });

  testWidgets('shows arrived at pickup button for accepted status', (
    tester,
  ) async {
    await _pumpDetails(tester, _order(status: 'Accepted'));

    expect(
      find.text(LocaleKeys.orderDetailsArrivedAtPickup.tr()),
      findsOneWidget,
    );
    expect(
      tester.widget<OrderProgressBar>(find.byType(OrderProgressBar)).completed,
      1,
    );
  });

  testWidgets('shows arrived to user button for out_for_delivery status', (
    tester,
  ) async {
    await _pumpDetails(tester, _order(status: 'out_for_delivery'));

    expect(
      find.text(LocaleKeys.orderDetailsArrivedToUser.tr()),
      findsOneWidget,
    );
    expect(
      tester.widget<OrderProgressBar>(find.byType(OrderProgressBar)).completed,
      3,
    );
  });

  testWidgets('uses fallbacks for blank store and address fields', (
    tester,
  ) async {
    await _pumpDetails(
      tester,
      _order(storeName: '  ', storeAddress: '', customerAddress: ''),
    );

    expect(find.text(LocaleKeys.orderDetailsUnknownStore.tr()), findsOneWidget);
    expect(find.text(LocaleKeys.orderDetailsNoAddress.tr()), findsNWidgets(2));
  });

  testWidgets('shows an error when no order was passed', (tester) async {
    await _pumpDetails(tester, null);

    expect(find.text(LocaleKeys.orderDetailsUnavailable.tr()), findsOneWidget);
    expect(find.byType(OrderProgressBar), findsNothing);
  });

  testWidgets('localizes a documented status and the created time', (
    tester,
  ) async {
    final arabic = jsonDecode(
      await rootBundle.loadString('assets/translations/ar.json'),
    );
    Localization.load(
      const Locale('ar'),
      translations: Translations(Map<String, dynamic>.from(arabic as Map)),
    );
    await _pumpDetails(
      tester,
      _order(status: 'AWAITING_DELIVERY_CONFIRMATION'),
    );

    expect(find.textContaining('بانتظار تأكيد التسليم'), findsOneWidget);
    expect(
      find.textContaining('الثلاثاء, 03 سبتمبر 2024, 11:00 ص'),
      findsOneWidget,
    );
    expect(
      tester.widget<OrderProgressBar>(find.byType(OrderProgressBar)).completed,
      4,
    );
  });

  testWidgets('keeps an unrecognized status read-only', (tester) async {
    await _pumpDetails(tester, _order(status: 'available'));

    expect(find.textContaining('available'), findsOneWidget);
    expect(
      tester.widget<OrderProgressBar>(find.byType(OrderProgressBar)).completed,
      0,
    );
    expect(find.byType(ElevatedButton), findsNothing);
  });
}

AvailableOrderEntity _order({
  String status = 'Accepted',
  String storeName = 'Flowery store',
  String storeAddress = '20th st, Sheikh Zayed, Giza',
  String customerAddress = '20th st, Sheikh Zayed, Giza',
}) {
  return AvailableOrderEntity(
    orderId: 'order-42',
    customerName: 'Nour mohamed',
    customerAddress: customerAddress,
    storeId: 'store-1',
    storeName: storeName,
    storeAddress: storeAddress,
    totalAmount: 3000,
    status: status,
    createdAt: DateTime(2024, 9, 3, 11),
  );
}

Future<void> _pumpDetails(
  WidgetTester tester,
  AvailableOrderEntity? order,
) async {
  tester.view.physicalSize = const Size(500, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, _) => MaterialApp(
        home: BlocProvider(
          create: (_) => _viewModel()..doEvent(InitializeOrderEvent(order)),
          child: OrderDetailsScreen(order: order),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

OrderViewModel _viewModel() {
  return OrderViewModel(
    updateOrderStatusUseCase: UpdateOrderStatusUseCase(const _UnusedOrderRepo()),
    confirmDeliveryUseCase: ConfirmDeliveryUseCase(const _UnusedOrderRepo()),
    getAssignedOrderUseCase: GetAssignedOrderUseCase(const _UnusedHomeRepo()),
  );
}

class _UnusedHomeRepo implements HomeRepo {
  const _UnusedHomeRepo();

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
  const _UnusedOrderRepo();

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
