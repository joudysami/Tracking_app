# tracking_app
[Flutter](https://flutter.dev/) [Dart](https://dart.dev/)

tracking_app (Flowery rider) is a Flutter delivery-driver application for the Flowery flower delivery service. Riders can apply to join as a delivery man, log in, browse and accept available orders, move an order through its delivery stages, review order details and order history, view pickup and customer locations on a map, and manage their profile, vehicle information, password and language (English/Arabic).

![App mockup](screenshots/flowery_rider_mockup.png)

## Features
**Onboarding** — Single welcome screen with a looping Lottie delivery animation, welcome text and two actions: Login and Apply.

**Login & Session** — Email/password login form with validation, a remember-me checkbox and a forgot-password link. On success the access and refresh tokens are stored with flutter_secure_storage through TokenStorage, and the app navigates to home. GoRouter applies session-aware redirects, AuthInterceptors attach `Authorization: Bearer <accessToken>` to requests, transparently refresh the token on 401 through `POST /api/identity/auth/refresh-token` (single-flight, with request retry), and clear the session and notify the router when authentication fails.

**Apply as a delivery man** — Driver application form with first and last legal name, vehicle type loaded from the API, vehicle plate number, license photo, email, phone, 14-digit national ID, ID photo, password/confirm password and gender. Images are picked from the gallery and the application is submitted as a multipart `POST /api/identity/drivers/apply`; success opens a success page that returns to login.

**Forgot Password** — Three-step flow: enter email to receive a reset code, verify the 6-digit OTP with resend support, then set a new password. Errors are shown in snackbars and a successful reset returns to login.

**Home & Available Orders** — Paginated list of available delivery orders (page and page size) with pull-to-refresh, infinite scroll, loading/empty/error states, and order cards showing store, customer, addresses and total amount. Accepting an order claims it via `POST /api/orders/{orderId}/claim`; only one active order is allowed at a time, the active order is restored from `GET /api/orders/drivers/me/assigned-order`, and claim/order errors are reported in snackbars.

**Order Details & Delivery Stages** — Details screen with a 5-segment progress bar, status card, pickup and customer address cards (tapping either opens the map), item list, total and payment method. The bottom action advances the order through `PATCH /api/orders/{orderId}/status` (`PICKED_UP` → `OUT_FOR_DELIVERY` → `ARRIVED` → `AWAITING_DELIVERY_CONFIRMATION`), handles the awaiting-customer-confirmation stage, checks the assigned order from the backend on back navigation in the final stage, and exposes `confirmDelivery` (`POST /api/orders/{orderId}/confirm-delivery`) in the data/domain layer.

**Order History** — Order history with delivered/completed and cancelled count cards, paginated recent orders (page size 10) filtered to delivered and cancelled statuses, pull-to-refresh, load-more, shimmer loading and retry states. Tapping an order opens the order-details history route; that screen is currently an empty placeholder scaffold.

**Order Tracking Map** — Map screen built with flutter_map and OpenStreetMap tiles, showing driver and target markers (pickup store or user), a route polyline fetched from the OSRM routing service, a draggable bottom sheet with pickup and user cards, a route loading indicator, and permission/location-settings dialogs that can open the system settings. LocationTrackingViewModel streams the driver position with geolocator, reports it via `POST /api/orders/drivers/me/location` when reporting is enabled, and starts/stops tracking and reporting around the `out_for_delivery` order stage. LocationService currently ships with a demo route-point stream enabled (`useDemoLocation = true`).

**Profile** — Shows the driver's avatar, full name, email and phone, a vehicle card with vehicle type and plate number, a language toggle (English/Arabic), logout with a confirmation dialog, and the app version/build label. The user card opens Edit Profile, the vehicle card opens Edit Vehicle, and logout calls the logout endpoint with the refresh token, clears stored tokens and returns to login.

**Edit Profile** — Edit first name, last name, phone and gender, pick a profile photo from the gallery, and open the change-password screen from the read-only password row; email is read-only. Changes are saved with a multipart `PUT /api/identity/users/profile`, and update-button rules gate submission.

**Vehicle Info** — Edit vehicle type (options loaded from the API), vehicle number and license photo; loads current vehicle info and vehicle types, validates changes and saves with a multipart `PUT /api/identity/vehicles/info`.

**Change Password** — Current, new and confirm password fields with validation rules (at least 8 characters and an uppercase letter, matching confirmation) and a gated update button. Submits `POST /api/identity/users/change-password`, keeps invalid-current-password errors on the field, and on success clears tokens and navigates to login.

**Localization & Theme** — English and Arabic translations from `assets/translations/en.json` and `ar.json` via easy_localization, with localized validation and UI strings; light and dark themes from AppTheme/AppColors, and screen scaling with flutter_screenutil (design size 375×812).

## Tech Stack
| Area | Packages |
| --- | --- |
| Framework | Flutter (Dart SDK ^3.12.2) |
| State management | flutter_bloc, equatable, freezed_annotation (+ freezed) |
| Dependency injection | get_it, injectable (+ injectable_generator) |
| Networking | dio, retrofit, pretty_dio_logger, json_annotation |
| Local storage | flutter_secure_storage (access/refresh tokens) |
| Routing | go_router |
| Code generation | build_runner, retrofit_generator, json_serializable, injectable_generator, freezed |
| Localization | easy_localization (assets/translations/en.json, ar.json; LocaleKeys constants) |
| Maps / location | flutter_map, latlong2, geolocator |
| Fonts / assets | flutter_native_splash, lottie, flutter_svg, cached_network_image, shimmer, bundled assets (assets/images, assets/animations, assets/translations); no custom font assets |
| Utilities | flutter_screenutil, pinput, flutter_dotenv, image_picker, cupertino_icons, material_ui |
| Testing | flutter_test, bloc_test, mockito, flutter_lints |

## Architecture
The app follows a feature-first Clean Architecture layout. Each feature under `lib/features/<feature>` is split into layers:

**Data** — Retrofit/Dio API clients (`AuthApiClient`, `HomeApiClient`, `OrderApiClient`, `ProfileApiClient`, `LocationApiClient`, `RoutingApiClient`) with generated `*.g.dart` implementations, DTO models generated with json_serializable, remote data sources, mappers and repository implementations. Repository implementations call the injected `SafeCall.safeApiCall`, which wraps results in the sealed `BaseResponse<T>` (`SuccessResponse<T>` / `ErrorResponse<T>`); `errorParser` converts `ApiException` and `DioException` into the sealed `AppError` types (`TimeOutError`, `NoInternetError`, `BadCertificateError`, `UnauthorizedError`, `IgnoreError`, `ForceLogin`, `BadResponseError`, `NotFoundError`). Order history repositories use the `ApiResponse<T>` envelope with `dataOrThrow()`. Tokens are persisted through `TokenStorage`/`SecureTokenStorage`, and auth/refresh requests are handled by `AuthInterceptors`, `TokenRefresher`/`ApiTokenRefresher` and `AuthSessionNotifier`.

**Domain** — Framework-free entities, repository interfaces (`AuthRepo`, `HomeRepo`, `OrderRepo`, `ProfileRepo`, `LocationRepo`) and thin use cases such as `LoginUseCase`, `ApplyUseCase`, `ClaimOrderUseCase`, `GetOrdersHistoryUseCase`, `UpdateOrderStatusUseCase`, `GetRouteUseCase` and `ChangePasswordUseCase`, registered with injectable. The order feature currently contains both singular and plural folders (`entity`/`entities`, `repo`/`repos`, `use_case`/`use_cases`) and keeps its entity folder named `enitiy`; all existing paths are shown in the tree below.

**Presentation** — Screens, widgets and view models built on `Cubit` from flutter_bloc. Events are sealed classes dispatched through `doEvent`/`onEvent`. States are `Equatable` or Freezed (`ApplyState`, `LocationTrackingState`), and per-operation results are wrapped in `BaseState<T>` (`isLoading`, `errorMessage`, `data`) or `BaseCubit`-style layers. `OrderHistoryViewModel` extends `BaseViewModel<State, E extends BaseUiEvent>`, which exposes an `eventStream` handled by `UiEventMixin` for sealed `CommonUiEvent` types (`NavigateEvent`, `NavigateReplacementEvent`, `PopEvent`, `ShowErrorSnackBarEvent`); the profile, edit-profile, edit-vehicle, change-password and forgot-password view models expose their own `uiEvents` streams with sealed UI events, while other screens emit loading/error/data states directly.

Shared code lives in `lib/core/` (base, constant, di, domain, error, extensions, helpers, localization, mixin, modules, network, services, theme, utils, widgets) and `lib/app/router/` (`app_router.dart`, `app_routes.dart`).

## Project Structure
```
lib/
├── main.dart                          # entry point: dotenv, base URL, DI, EasyLocalization, ScreenUtil, MaterialApp.router
├── app/
│   └── router/
│       ├── app_router.dart            # GoRouter setup, session-aware redirect, route → BlocProvider wiring
│       └── app_routes.dart            # route path constants
├── core/
│   ├── base/                          # BaseViewModel, BaseState, BaseResponse, BaseUiEvent, ApiResponse, AppErrorMessage
│   ├── constant/                      # ApiEndpoints, ApiRequestParams, AppAssets, AppConstants, RoutingConstants, WidgetKeys
│   ├── di/                            # get_it + injectable setup (di.dart, generated di.config.dart)
│   ├── domain/entities/               # GeoPoint, LocationPermissionStatus
│   ├── error/                         # AppError types, ApiException, errorParser
│   ├── extensions/                    # String.fileName extension
│   ├── helpers/                       # AppValidators (email, phone, password, OTP, national ID, vehicle number, ...)
│   ├── localization/                  # LocaleKeys constants
│   ├── mixin/                         # UiEventMixin
│   ├── modules/                       # ApiModule, DioModule, ServicesModule (injectable modules)
│   ├── network/                       # AuthInterceptors, TokenRefresher, TokenStorage, SafeCall
│   ├── services/                      # LocationService, GeolocatorDistanceService, DistanceService, ImagePickerService
│   ├── theme/                         # AppColors, AppTheme (light/dark)
│   ├── utils/pagination/              # PaginationStatus, PaginatedResult
│   └── widgets/                       # AppButton, AppTextField, AppOtpField, CustomButton, CustomAppBar, OrderHistoryShimmer
└── features/
    ├── auth/
    │   ├── api/                       # AuthApiClient (+ generated .g.dart)
    │   ├── data/                      # data_sources, models, mapper, repos (AuthRepoImpl)
    │   ├── domain/                    # entities, repos, use_cases
    │   └── presentation/              # login, apply (apply page, success page), forget_password (email, OTP, reset steps)
    ├── home/
    │   ├── data/                      # api, data_source, models, repo
    │   ├── domain/                    # entity, repo, use_case
    │   └── presentation/              # home screen, order card/navigation widgets, HomeCubit
    ├── location_tracking/
    │   ├── api/                       # LocationApiClient, RoutingApiClient (+ generated .g.dart)
    │   ├── data/                      # data_sources, models, repos
    │   ├── domain/                    # entities, repos, use_cases
    │   └── presentation/              # order map page, map widgets/dialogs, LocationTrackingViewModel
    ├── on_bording/
    │   └── presentation/page/         # on_bording_page (Lottie welcome screen)
    ├── order/
    │   ├── core/                      # order_status_progress, order_history_status
    │   ├── data/                      # api, data_source(s), models, mappers, repo(s)
    │   ├── domain/                    # entity/enitiy, entities, repo(s), use_case(s)
    │   └── presentation/              # order_history, order_details, order_details_history, order_screen, view_model
    └── profile/
        ├── api/                       # ProfileApiClient (+ generated .g.dart)
        ├── data/                      # data_sources, models, mapper, repos (ProfileRepoImpl)
        ├── domain/                    # entities, repos, use_cases
        └── presentation/              # profile, edit_profile, edit_vehicle, change_password, shared widgets
```
Generated files (`*.g.dart`, `*.freezed.dart`, `di.config.dart`) sit next to their source files.

## Testing
Tests exist under `test/` and mirror the `lib/` structure — 59 `*_test.dart` files in total (plus 12 generated `*.mocks.dart` files and 6 shared helpers/fixtures).

Covered — core networking (AuthInterceptors, ApiTokenRefresher) and the AppOtpField widget; auth (login API client, login failure handling, login navigation flow, forget-password mapper, AuthRepoImpl, apply/forget-password/vehicle-types use cases, apply view model and pages, forget-password page/widgets/view model); home (API client, home screen flow, order-details navigation); location tracking (LocationRepoImpl, six domain use cases, LocationTrackingViewModel, OrderMapPage); onboarding page; order (status progress and history-status helpers, API client, remote data source, mappers, repositories, history/count use cases, order details screen, order history view/widgets/view model, order view model); profile (mapping, repository, profile/edit-profile/reset-password pages, rules, view models).

Not covered — app bootstrap (`main.dart`), dependency injection setup (`di.dart` / `di.config.dart`), GoRouter configuration (`app_router.dart`), core theme/constants/validators, core services (`LocationService`, `DistanceService`, `GeolocatorDistanceService`, `ImagePickerService`), most shared widgets other than AppOtpField, and the presentation screens of edit-profile/edit-vehicle/profile widgets beyond the profile page tests listed above.

Run the tests:

```bash
flutter test
```

To run a single feature, e.g. order:

```bash
flutter test test/features/order
```

Mocks are generated with mockito through build_runner (also regenerates retrofit, json_serializable, freezed and injectable outputs):

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Getting Started
Prerequisites:

- Flutter SDK with Dart `^3.12.2` (a recent Flutter 3.x toolchain is required)
- An Android/iOS emulator or device with location permissions granted
- A running backend API matching the endpoints in `lib/core/constant/api_endpoints.dart`
- Internet access on the device for OpenStreetMap tiles and the OSRM routing service (`https://router.project-osrm.org`)

Setup:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

The app loads environment variables from a local `.env` file at the project root (listed in `pubspec.yaml` assets and read with flutter_dotenv). The code only reads `BASE_URL`; create `.env` with for example `BASE_URL=http://localhost:5000` (the repository has no `.env.example`). Local loopback hosts are rewritten automatically for Android emulator (`10.0.2.2`) and iOS simulator (`127.0.0.1`). Native assets and permissions are configured in `android/app/src/main/AndroidManifest.xml` (internet and fine/coarse location) and `ios/Runner/Info.plist` (when-in-use location description).
