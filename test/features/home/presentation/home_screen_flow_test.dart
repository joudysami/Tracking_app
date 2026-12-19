import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/core/base/base_response.dart';
import 'package:tracking_app/core/error/app_error.dart';
import 'package:tracking_app/core/localization/local_key.dart';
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

import '../../../support/home_test_support.dart';
import '../../../support/test_localization.dart';

void main() {
  setUpAll(loadEnglishTranslations);

  testWidgets('shows a loader, then the loaded orders', (tester) async {
    final gate = Completer<void>();
    final repo = _FakeHomeRepo()
      ..delay = gate.future
      ..pages.add([_order('a')]);
    final cubit = _cubit(repo);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit));
    cubit.doEvent(const GetAvailableOrdersEvent());
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();

    expect(find.text('Store a'), findsOneWidget);
    expect(repo.requestedPages, [1]);
  });

  testWidgets('shows the empty state', (tester) async {
    final repo = _FakeHomeRepo()..pages.add([]);
    final cubit = _cubit(repo);
    addTearDown(cubit.close);
    cubit.doEvent(const GetAvailableOrdersEvent());

    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    expect(find.text(LocaleKeys.homeNoPendingOrders.tr()), findsOneWidget);
  });

  testWidgets('shows an error and retries the same request', (tester) async {
    final repo = _FakeHomeRepo()
      ..failures.add(Exception('offline'))
      ..pages.add([_order('a')]);
    final cubit = _cubit(repo);
    addTearDown(cubit.close);
    cubit.doEvent(const GetAvailableOrdersEvent());

    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    expect(find.textContaining('offline'), findsWidgets);
    await tester.tap(find.text(LocaleKeys.commonRetry.tr()));
    await tester.pumpAndSettle();

    expect(find.text('Store a'), findsOneWidget);
    expect(repo.requestedPages, [1, 1]);
  });

  testWidgets('pull to refresh waits for the next page of orders', (
    tester,
  ) async {
    final initial = [
      for (var i = 0; i < 6; i++) _order('initial-$i'),
    ];
    final repo = _FakeHomeRepo()
      ..pages.add(initial)
      ..pages.add([...initial, _order('b')]);
    final cubit = _cubit(repo);
    addTearDown(cubit.close);
    cubit.doEvent(const GetAvailableOrdersEvent());

    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    await tester.fling(find.byType(ListView), const Offset(0, 400), 1200);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(repo.requestedPages, [1, 1]);
    await tester.scrollUntilVisible(
      find.text('Store b'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Store b'), findsOneWidget);
  });

  testWidgets('disables accept buttons while a claim is in flight', (
    tester,
  ) async {
    final gate = Completer<void>();
    addTearDown(() {
      if (!gate.isCompleted) gate.complete();
    });
    final repo = _FakeHomeRepo()
      ..pages.add([_order('a'), _order('b')])
      ..claimDelay = gate.future;
    final cubit = _cubit(repo);
    addTearDown(cubit.close);
    cubit.doEvent(const GetAvailableOrdersEvent());

    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    cubit.doEvent(const ClaimOrderEvent(orderId: 'a'));
    await tester.pump();
    await tester.pump();

    final buttons = tester
        .widgetList<AcceptButton>(find.byType(AcceptButton))
        .toList();
    expect(buttons.map((button) => button.isLoading).toList(), [false, false]);
    expect(buttons.map((button) => button.isDisabled).toList(), [true, true]);

    await tester.tap(find.byType(AcceptButton).at(1));
    await tester.pump();
    gate.complete();
    await tester.pumpAndSettle();

    expect(repo.claimedIds, ['a']);
    expect(find.text('Store a'), findsNothing);
    expect(find.text('Store b'), findsOneWidget);
  });

  testWidgets('a claim snackbar is not repeated by a later refresh', (
    tester,
  ) async {
    final repo = _FakeHomeRepo()
      ..pages.add([_order('a'), _order('b')])
      ..pages.add([_order('b')]);
    final cubit = _cubit(repo);
    addTearDown(cubit.close);
    cubit.doEvent(const GetAvailableOrdersEvent());

    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    cubit.doEvent(const ClaimOrderEvent(orderId: 'a'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(
      find.text(LocaleKeys.homeOrderAccepted.tr(namedArgs: {'id': 'a'})),
      findsOneWidget,
    );

    cubit.doEvent(const GetAvailableOrdersEvent());
    await tester.pump();
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Store a'), findsNothing);
    expect(find.text('Store b'), findsOneWidget);
  });

  testWidgets('a claim error snackbar is not repeated by a later refresh', (
    tester,
  ) async {
    final repo = _FakeHomeRepo()
      ..pages.add([_order('a')])
      ..pages.add([_order('a')])
      ..claimFailure = Exception('claim failed');
    final cubit = _cubit(repo);
    addTearDown(cubit.close);
    cubit.doEvent(const GetAvailableOrdersEvent());

    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    cubit.doEvent(const ClaimOrderEvent(orderId: 'a'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('claim failed'), findsOneWidget);

    cubit.doEvent(const GetAvailableOrdersEvent());
    await tester.pump();
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
  });
}

HomeCubit _cubit(_FakeHomeRepo repo) {
  return HomeCubit(
    getAvailableOrdersUseCase: GetAvailableOrdersUseCase(repo),
    claimOrderUseCase: ClaimOrderUseCase(repo),
    getAssignedOrderUseCase: GetAssignedOrderUseCase(repo),
  );
}

Widget _app(HomeCubit cubit) {
  return MultiBlocProvider(
    providers: [
      BlocProvider.value(value: cubit),
      BlocProvider(create: (_) => createTestLocationTrackingViewModel()),
    ],
    child: const MaterialApp(home: HomeScreen()),
  );
}

class _FakeHomeRepo implements HomeRepo {
  final List<List<AvailableOrderEntity>> pages = [];
  final List<Exception> failures = [];
  final List<int> requestedPages = [];
  final List<String> claimedIds = [];
  Future<void>? delay;
  Future<void>? claimDelay;
  Exception? claimFailure;
  ClaimedOrderEntity? assignedOrder;

  @override
  Future<
    BaseResponse<
      ({List<AvailableOrderEntity> orders, PaginationEntity pagination})
    >
  >
  getAvailableOrders({required int page, required int pageSize}) async {
    final pending = delay;
    delay = null;
    if (pending != null) await pending;
    requestedPages.add(page);
    if (failures.isNotEmpty) {
      final failure = failures.removeAt(0);
      return ErrorResponse(
        appError: BadResponseError(
          failure.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
    final orders = pages.removeAt(0);
    return SuccessResponse((
      orders: orders,
      pagination: PaginationEntity(
        page: page,
        pageSize: pageSize,
        totalCount: orders.length,
        totalPages: 1,
        hasNextPage: false,
        hasPreviousPage: false,
      ),
    ));
  }

  @override
  Future<BaseResponse<ClaimedOrderEntity>> claimOrder({
    required String orderId,
  }) async {
    final pending = claimDelay;
    claimDelay = null;
    if (pending != null) await pending;
    final failure = claimFailure;
    claimFailure = null;
    if (failure != null) {
      return ErrorResponse(
        appError: BadResponseError(
          failure.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
    claimedIds.add(orderId);
    final claimed = ClaimedOrderEntity(
      orderId: orderId,
      orderNumber: 'ORD-$orderId',
      status: 'PLACED',
      assignmentStatus: 'Accepted',
      assignedAt: DateTime.utc(2026, 9, 12),
    );
    assignedOrder = claimed;
    return SuccessResponse(claimed);
  }

  @override
  Future<BaseResponse<ClaimedOrderEntity?>> getAssignedOrder() async {
    return SuccessResponse(assignedOrder);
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
    status: 'Placed',
    createdAt: DateTime(2024, 9, 3, 11),
  );
}
