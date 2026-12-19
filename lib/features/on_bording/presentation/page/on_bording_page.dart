import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:tracking_app/app/router/app_routes.dart';
import 'package:tracking_app/core/constant/app_assets.dart';
import 'package:tracking_app/core/localization/local_key.dart';
import 'package:tracking_app/core/widgets/app_button.dart';

class OnBordingPage extends StatelessWidget {
  const OnBordingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Lottie.asset(
                AppAssets.trackingDelivery,
                width: double.infinity,
                height: 280.h,
                fit: BoxFit.contain,
                repeat: true,
              ),
              SizedBox(height: 40.h),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  LocaleKeys.onboardingWelcome.tr(),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w400,
                    height: 1.3,
                  ),
                ),
              ),
              SizedBox(height: 24.h),
              AppButton(
                text: LocaleKeys.authLogin.tr(),
                onPressed: () {
                  context.pushReplacement(AppRoutes.login);
                },
              ),
              SizedBox(height: 16.h),
              AppButton(
                text: LocaleKeys.commonApply.tr(),
                variant: AppButtonVariant.outlined,
                onPressed: () {
                  context.pushReplacement(AppRoutes.apply);
                },
              ),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}
