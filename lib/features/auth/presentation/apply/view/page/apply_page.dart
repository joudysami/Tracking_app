import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:tracking_app/app/router/app_routes.dart';
import 'package:tracking_app/core/localization/local_key.dart';
import 'package:tracking_app/features/auth/presentation/apply/view/apply_view_model/apply_state.dart';
import 'package:tracking_app/features/auth/presentation/apply/view/apply_view_model/apply_view_model.dart';
import 'package:tracking_app/features/auth/presentation/apply/view/widgets/apply_body.dart';

class ApplyPage extends StatelessWidget {
  const ApplyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<ApplyViewModel, ApplyState>(
      listenWhen: (previous, current) =>
          previous.applyState != current.applyState,
      listener: (context, state) {
        final applyState = state.applyState;

        if (applyState.data != null) {
          context.go(AppRoutes.successApply);
        } else if (applyState.errorMessage.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(applyState.errorMessage),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
     child: Scaffold(
  appBar: AppBar(
    centerTitle: false,
    leadingWidth: 48.w,
    titleSpacing: 8.w,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_ios_new, size: 20),
      onPressed: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.login);
        }
      },
    ),
    title: Text(LocaleKeys.applyTitle.tr()),
  ),
  body: const ApplyBody(),
),
    );
  }
}