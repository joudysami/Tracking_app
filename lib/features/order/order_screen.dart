import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tracking_app/core/di/di.dart';
import 'package:tracking_app/core/localization/local_key.dart';
import 'package:tracking_app/core/theme/app_color.dart';
import 'package:tracking_app/features/order/presentation/order_details/view/screen/order_details_screen.dart';
import 'package:tracking_app/features/order/presentation/view_model/order_event.dart';
import 'package:tracking_app/features/order/presentation/view_model/order_view_model.dart';

class OrderScreen extends StatelessWidget {
  final Object? order;

  const OrderScreen({super.key, this.order});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.white,
      appBar: AppBar(
        title: Text(
          LocaleKeys.ordersTitle.tr(),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: context.colors.pink,
          ),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: context.colors.pink.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              LocaleKeys.ordersNoOrders.tr(),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Color(0xFF757575),
              ),
            ),
            if (order != null) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => BlocProvider(
                        create: (_) =>
                            getIt<OrderViewModel>()
                              ..doEvent(InitializeOrderEvent(order)),
                        child: OrderDetailsScreen(order: order),
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.colors.pink,
                  foregroundColor: Colors.white,
                ),
                child: Text(LocaleKeys.orderDetailsTitle.tr()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
