import 'dart:convert';

import 'package:abaad_flutter/features/estate/controller/estate_controller.dart';
import 'package:abaad_flutter/shared/widgets/details_dilog.dart';
import 'package:abaad_flutter/shared/controllers/splash_controller.dart';
import 'package:abaad_flutter/features/notification/data/models/notification_body.dart';
import 'package:abaad_flutter/shared/data/models/estate_model.dart';
import 'package:abaad_flutter/features/profile/data/models/userinfo_model.dart';
import 'package:abaad_flutter/features/zones/data/models/zone_model.dart';
import 'package:abaad_flutter/shared/utils/html_type.dart';
import 'package:abaad_flutter/shared/widgets/custom_dialog_box.dart';
import 'package:abaad_flutter/shared/widgets/not_found.dart';
import 'package:abaad_flutter/features/map/view/screens/access_location_screen.dart';
import 'package:abaad_flutter/features/profile/view/screens/agent_profile_screen.dart';
import 'package:abaad_flutter/features/auth/view/screens/agent_registration_screen.dart';
import 'package:abaad_flutter/features/auth/view/screens/sign_in_screen.dart';
import 'package:abaad_flutter/features/auth/view/screens/sign_up_screen.dart';
import 'package:abaad_flutter/features/auth/view/screens/verification_screen.dart';
import 'package:abaad_flutter/features/chat/view/screens/chat_screen.dart';
import 'package:abaad_flutter/features/dashboard/view/screens/dashboard_screen.dart';
import 'package:abaad_flutter/features/estate/view/screens/UploadScreen.dart';
import 'package:abaad_flutter/features/estate/view/screens/ad_license_screen.dart';
import 'package:abaad_flutter/features/estate/view/screens/add_estate_screen.dart';
import 'package:abaad_flutter/features/estate/view/screens/business_plan/business_plan.dart';
import 'package:abaad_flutter/features/estate/view/screens/confiram_screen.dart';
import 'package:abaad_flutter/features/estate/view/screens/estate_details.dart';
import 'package:abaad_flutter/features/estate/view/screens/success_screen2.dart';
import 'package:abaad_flutter/features/estate/view/screens/web_view_screen.dart';
import 'package:abaad_flutter/features/estate/view/widgets/feature_item_view.dart';
import 'package:abaad_flutter/features/html/view/screens/html_viewer_screen.dart';
import 'package:abaad_flutter/features/language/view/screens/language_screen.dart';
import 'package:abaad_flutter/features/map/view/screens/map_screen.dart';
import 'package:abaad_flutter/features/map/view/screens/pick_map_screen.dart';
import 'package:abaad_flutter/features/notification/view/screens/notification_screen.dart';
import 'package:abaad_flutter/features/onboarding/view/screens/on_boarding_page.dart';
import 'package:abaad_flutter/features/profile/view/screens/edit_dilog.dart';
import 'package:abaad_flutter/features/profile/view/screens/profile_screen.dart';
import 'package:abaad_flutter/features/settings/view/screens/settings_screen.dart';
import 'package:abaad_flutter/features/profile/view/screens/update_profile_screen.dart';
import 'package:abaad_flutter/features/profile/controller/user_controller.dart';
import 'package:abaad_flutter/core/routes/middlewares/auth_guard_middleware.dart';
import 'package:abaad_flutter/features/provider/view/screens/add_property_service_offer_screen.dart';
import 'package:abaad_flutter/features/provider/view/screens/provider_upgrade_screen.dart';
import 'package:abaad_flutter/features/provider/view/screens/service_offer_payment_screen.dart';
import 'package:abaad_flutter/features/services/view/screens/my_services_screen.dart';
import 'package:abaad_flutter/features/services/view/screens/provider_statistics_screen.dart';
import 'package:abaad_flutter/features/services/view/screens/services_catalog_screen.dart';
import 'package:abaad_flutter/features/onboarding/view/screens/splash_screen.dart';
import 'package:abaad_flutter/features/support/view/screens/support_screen.dart';
import 'package:abaad_flutter/features/update/view/screens/update_screen.dart';
import 'package:abaad_flutter/features/wallet/view/screens/wallet_screen.dart';
import 'package:abaad_flutter/features/referrals/view/screens/referral_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:abaad_flutter/shared/utils/referral_code_storage.dart';

import 'package:abaad_flutter/features/map/controller/location_controller.dart';
import 'package:abaad_flutter/shared/utils/app_constants.dart';
import 'package:abaad_flutter/features/estate/view/screens/success_screen.dart';

class RouteHelper {
  static const String initial = '/';
  static const String splash = '/splash';
  static const String language = '/language';
  static const String onBoarding = '/on-boarding';
  static const String signIn = '/sign-in';
  static const String signUp = '/sign-up';
  static const String verification = '/verification';
  static const String accessLocation = '/access-location';
  static const String update = '/update';
  static const String pickMap = '/pick-map';
  static const String interest = '/interest';
  static const String main = '/main';
  static const String profile = '/profile';
  static const String updateProfile = '/update-profile';
  static const String categories = '/categories';
  static const String notification = '/notification';
  static const String estate = '/estate';
  static const String detailsDeepLink = '/details/:id';
  static const String referralDeepLink = '/ref/:code';
  static const String addEstate = '/add-estate';
  static const String addEstateTow = '/add-estate-tow';
  static const String agent = '/agent';
  static const String businessPlan = '/business-plan';
  static const String success = '/success';
  static const String messages = '/messages';
  static const String conversation = '/conversation';
  static const String wallet = '/wallet';
  static const String referrals = '/referrals';
  static const String feature = '/feature';
  static const String marketer = '/profile-agent';
  static const String html = '/html';
  static const String webview = '/webview';
  static const String support = '/help-and-support';
  static const String payment = '/payment';
  static const String upload_screen = '/upload_screen';
  static const String sucess2 = '/success';
  static const String addLicense = '/add-license';
  static const String editEstate = '/edite-estate';
  static const String serviceProvider = '/service-provider';
  static const String addServiceOffer = '/add-service-offer';
  static const String serviceOfferPayment = '/service-offer-payment';
  static const String servicesCatalog = '/services-catalog';
  static const String myServices = '/my-services';
  static const String providerStatistics = '/provider-statistics';
  static const String settings = '/settings';

  static String getSettingsRoute() => settings;
  static String getServiceProviderRoute() => serviceProvider;
  static String getAddServiceOfferRoute() => addServiceOffer;
  static String getServiceOfferPaymentRoute() => serviceOfferPayment;

  static String getHtmlRoute(String page) => '$html?page=$page';
  static String getProfileRoute() => profile;
  static String getInitialRoute() => initial;
  static String getCategoryRoute(int id, String longitude, String latitude) =>
      '$categories?id=$id&latitude=$latitude&longitude=$longitude';
  static String getNotificationRoute() => notification;
  static String getUpdateProfileRoute() => updateProfile;
  static String getConversationRoute(int id) => conversation;
  static String getWalletRoute(bool fromWallet) =>
      '$wallet?page=${fromWallet ? 'wallet' : 'loyalty_points'}';
  static String getReferralsRoute() => referrals;
  static String getPickMapRoute(String page, bool canRoute) =>
      '$pickMap?page=$page&route=${canRoute.toString()}';
  static String getSupportRoute() => support;
  static String getSuccess() => success;

  static String getSplashRoute(NotificationBody? body) {
    String data = 'null';
    List<int> encoded = utf8.encode(jsonEncode(body?.toJson()));
    data = base64Encode(encoded);
    return '$splash?data=$data';
  }

  static String getLanguageRoute(String page) => '$language?page=$page';
  static String getOnBoardingRoute() => onBoarding;
  static String getSignInRoute(String page) => '$signIn?page=$page';
  static String getSignUpRoute() => signUp;

  static String getVerificationRoute(
      String number,
      String token,
      String page,
      String pass,
      ) {
    return '$verification?page=$page&number=$number&token=$token&pass=$pass';
  }

  static String getDetailsRoute(int id) => '$estate?id=$id';
  static String getWebViewRoute(String page) => '$webview?url=$page';

  static String getFeatureRoute(
      int id,
      String featureId,
      String path,
      String videoPath,
      String latitude,
      String longitude,
      String skyView,
      ) =>
      '$feature?id=$id&feature_id=$featureId&path=$path&path_video=$videoPath&latitude=$latitude&longitude=$longitude&sky_view=$skyView';

  static String getAccessLocationRoute(String page) =>
      '$accessLocation?page=$page';
  static String getAddEstateRoute() => addEstate;
  static String getAddLicenseRoute() => addLicense;
  static String getAddEstateRouteTow() => addEstateTow;
  static String getAgentRegister() => agent;

  static String getBusinessPlanRoute(int restaurantId) =>
      '$businessPlan?id=$restaurantId';

  static String getPaymentRoute(int id) => '$payment?id=$id';
  static String getUploadRoute(int id) => '$upload_screen?id=$id';
  static String getSuccesstRoute(int id) => '$sucess2?id=$id';

  static String getEditEstatRoute(Estate? estate) {
    String data = base64Url.encode(utf8.encode(jsonEncode(estate!.toJson())));
    return '$editEstate?item=$data';
  }

  static String getChatRoute({
    NotificationBody? notificationBody,
    Userinfo? user,
    int? conversationID,
    int? index,
    int? estate_id,
    String? link,
    Estate? estate,
  }) {
    String notificationBody0 = 'null';
    notificationBody0 = base64Encode(
      utf8.encode(jsonEncode(notificationBody!.toJson())),
    );

    String user0 = 'null';
    user0 = base64Encode(utf8.encode(jsonEncode(user?.toJson())));

    String estate0 = 'null';
    estate0 = base64Encode(utf8.encode(jsonEncode(estate?.toJson())));

    return '$messages?notification=$notificationBody0&user=$user0&conversation_id=$conversationID&index=$index&estate_id=$estate_id&link=$link&estate=$estate0';
  }

  static String getProfileAgentRoute(int id, int isMyProfile) =>
      '$marketer?id=$id&isMyProfile=$isMyProfile';

  static List<GetPage> routes = [
    GetPage(
      name: initial,
      page: () => getRoute(const DashboardScreen(pageIndex: 0)),
    ),
    GetPage(
      name: splash,
      page: () {
        NotificationBody data = NotificationBody(
          notificationType: null,
          orderId: null,
          adminId: 0,
          deliverymanId: null,
          restaurantId: 0,
          type: null,
          conversationId: 0,
        );
        if (Get.parameters['data'] != 'null') {
          List<int> decode = base64Decode(
            Get.parameters['data']!.replaceAll(' ', '+'),
          );
          data = NotificationBody.fromJson(jsonDecode(utf8.decode(decode)));
        }
        return SplashScreen(body: data);
      },
    ),
    GetPage(
      name: language,
      page: () =>
          ChooseLanguageScreen(fromMenu: Get.parameters['page'] == 'menu'),
    ),
    GetPage(name: onBoarding, page: () => getRoute(OnboardingScreen())),
    GetPage(name: addEstate, page: () => getRoute(AddEstateScreen())),
    GetPage(name: addLicense, page: () => getRoute(AdLicenseScreen())),
    GetPage(name: addEstateTow, page: () => AddEstateScreenTow()),
    GetPage(name: agent, page: () => AgentRegistrationScreen()),
    GetPage(
      name: serviceProvider,
      middlewares: [AuthGuardMiddleware()],
      page: () {
        final userType = Get.find<UserController>().userInfoModel?.userType;
        return userType == 'provider'
            ? const AddPropertyServiceOfferScreen()
            : const ProviderUpgradeScreen();
      },
    ),
    GetPage(
      name: addServiceOffer,
      middlewares: [AuthGuardMiddleware()],
      page: () => const AddPropertyServiceOfferScreen(),
    ),
    GetPage(
      name: serviceOfferPayment,
      middlewares: [AuthGuardMiddleware()],
      page: () {
        final args = Get.arguments as Map?;
        return ServiceOfferPaymentScreen(
          paymentUrl: args?['url'] ?? '',
          subscriptionNumber: args?['number'] ?? '',
          serviceId: (args?['serviceId'] as num?)?.toInt() ?? 0,
        );
      },
    ),
    GetPage(name: servicesCatalog, page: () => ServicesCatalogScreen()),
    GetPage(
      name: myServices,
      middlewares: [AuthGuardMiddleware()],
      page: () => MyServicesScreen(),
    ),
    GetPage(
      name: providerStatistics,
      middlewares: [AuthGuardMiddleware()],
      page: () => const ProviderStatisticsScreen(),
    ),
    GetPage(name: success, page: () => ScreenSuccess()),
    GetPage(
      name: wallet,
      page: () => WalletScreen(
        fromWallet: Get.parameters['page'] == 'wallet',
        key: null,
      ),
    ),
    GetPage(
      name: referrals,
      page: () => const ReferralScreen(),
    ),
    GetPage(
      name: signIn,
      page: () => SignInScreen(
        exitFromApp:
        Get.parameters['page'] == signUp ||
            Get.parameters['page'] == splash ||
            Get.parameters['page'] == onBoarding,
      ),
    ),
    GetPage(name: signUp, page: () => SignUpScreen()),
    GetPage(
      name: verification,
      page: () {
        List<int> decode = base64Decode(
          Get.parameters['pass']!.replaceAll(' ', '+'),
        );
        String data = utf8.decode(decode);
        return VerificationScreen(
          number: Get.parameters['number']!,
          fromSignUp: Get.parameters['page'] == signUp,
          token: Get.parameters['token']!,
          password: data,
        );
      },
    ),
    GetPage(
      name: accessLocation,
      page: () => DashboardScreen(
        fromSignUp: Get.parameters['page'] == signUp,
        fromHome: Get.parameters['page'] == 'home',
        route: "null",
        pageIndex: 0,


      ),
    ),
    GetPage(name: support, page: () => SupportScreen()),
    GetPage(name: notification, page: () => NotificationScreen()),
    GetPage(
      name: update,
      page: () => UpdateScreen(isUpdate: Get.parameters['update'] == 'true'),
    ),
    GetPage(name: profile, page: () => ProfileScreen()),
    GetPage(name: settings, page: () => const SettingsScreen()),
    GetPage(name: updateProfile, page: () => UpdateProfileScreen()),
    GetPage(
      name: categories,
      page: () {
        final args = Get.arguments;
        final MapScreen? pickMapScreen = args is MapScreen ? args : null;
        final bool fromAddress = Get.parameters['page'] == 'add-address';

        return (fromAddress && pickMapScreen == null)
            ? NotFound()
            : pickMapScreen ??
            MapScreen(
              mainCategory: ZoneModel(
                id: int.parse(Get.parameters['id']!),
                latitude: Get.parameters['latitude']!,
                longitude: Get.parameters['longitude']!,
                name: '',
                nameAr: '',
                coordinates: null,
                status: '',
                createdAt: '',
                updatedAt: '',
                image: '',
              ),
              fromSignUp: Get.parameters['page'] == signUp,
              fromAddAddress: fromAddress,
              route: Get.parameters['page'] ?? estate,
              canRoute: Get.parameters['route'] == 'true',
            );
      },
    ),
    GetPage(
      name: html,
      page: () => HtmlViewerScreen(
        htmlType: Get.parameters['page'] == 'terms-and-condition'
            ? HtmlType.TERMS_AND_CONDITION
            : Get.parameters['page'] == 'privacy-policy'
            ? HtmlType.PRIVACY_POLICY
            : Get.parameters['page'] == 'shipping-policy'
            ? HtmlType.SHIPPING_POLICY
            : Get.parameters['page'] == 'cancellation-policy'
            ? HtmlType.CANCELLATION_POLICY
            : Get.parameters['page'] == 'refund-policy'
            ? HtmlType.REFUND_POLICY
            : HtmlType.ABOUT_US,
      ),
    ),
    GetPage(
      name: webview,
      page: () => WebViewScreen(url: Get.parameters['url']!),
    ),
    GetPage(
      name: pickMap,
      page: () {
        PickMapScreen pickMapScreen = Get.arguments;
        bool fromAddress = Get.parameters['page'] == 'add-address';
        return (fromAddress && pickMapScreen == null)
            ? NotFound()
            : pickMapScreen ??
            PickMapScreen(
              fromSignUp: Get.parameters['page'] == signUp,
              fromAddAddress: fromAddress,
              route: Get.parameters['page']!,
              canRoute: Get.parameters['route'] == 'true',
            );
      },
    ),
    GetPage(
      name: messages,
      page: () {
        NotificationBody notificationBody = NotificationBody(
          notificationType: NotificationType.general,
          orderId: null,
          adminId: null,
          deliverymanId: null,
          restaurantId: null,
          type: '',
          conversationId: null,
        );
        if (Get.parameters['notification'] != 'null') {
          notificationBody = NotificationBody.fromJson(
            jsonDecode(
              utf8.decode(
                base64Url.decode(
                  Get.parameters['notification']!.replaceAll(' ', '+'),
                ),
              ),
            ),
          );
        }

        Userinfo user = Userinfo(
          id: 0,
          name: "",
          phone: "",
          identity: "",
          image: "",
          commercialRegisterionNo: "",
          userId: "",
          advertiserNo: "",
          membershipType: "",
          identityType: "",
          createdAt: "",
          updatedAt: "",
          falLicenseNumber: "",
        );

        Estate estate;

        if (Get.parameters['user'] != 'null') {
          user = Userinfo.fromJson(
            jsonDecode(
              utf8.decode(
                base64Url.decode(Get.parameters['user']!.replaceAll(' ', '+')),
              ),
            ),
          );
        }

        return ChatScreen(
          notificationBody: notificationBody,
          user: user,
          index: Get.parameters['index']! != 'null'
              ? int.parse(Get.parameters['index']!)
              : 0,
          conversationID:
          (Get.parameters['conversation_id'] != null &&
              Get.parameters['conversation_id'] != 'null')
              ? int.parse(Get.parameters['conversation_id']!)
              : 0,
          estate_id: Get.parameters['estate_id'] != null
              ? Get.parameters['estate_id']
              : null,
          link: Get.parameters['like'] != null ? Get.parameters['link'] : null,
          estate: null,
        );
      },
    ),
    GetPage(
      name: estate,
      page: () {
        return Get.arguments ??
            EstateDetails(estate: Estate(id: int.parse(Get.parameters['id']!)));
      },
    ),
    // رابط تفاصيل عقار من App Links/Universal Links: /details/{id}
    // يفتح شاشة شفافة تعرض DettailsDilog فوراً عند البناء، لأن GetPage
    // تتطلب Widget كصفحة، بينما DettailsDilog مصمَّم كـ Dialog.
    GetPage(
      name: detailsDeepLink,
      opaque: false,
      page: () {
        final int estateId = int.parse(Get.parameters['id']!);
        return _DetailsDeepLinkOpener(estateId: estateId);
      },
    ),
    // رابط إحالة من App Links/Universal Links: /ref/{code}
    // GetX أحيانًا يفتح هذا المسار تلقائيًا استجابة لتسليم نظام التشغيل
    // لرابط Universal Link، بالتوازي مع المعالجة اليدوية في
    // main.dart._handleReferralLink — فبدل ما يهبط على مسار غير مسجَّل
    // لو "كسب" هذا التسابق، نسجّله هنا ليعرض نفس شاشة التسجيل مباشرة،
    // ويحفظ كود الإحالة بنفسه أيضًا احتياطًا (تحسبًا لأن يسبق حفظ
    // main.dart لنفس الكود).
    GetPage(
      name: referralDeepLink,
      page: () {
        final String? code = Get.parameters['code'];
        if (code != null && code.isNotEmpty) {
          ReferralCodeStorage.save(code);
        }
        return SignUpScreen();
      },
    ),
    GetPage(
      name: editEstate,
      page: () => EditDialog(
        estate: Estate.fromJson(
          jsonDecode(
            utf8.decode(
              base64Url.decode(Get.parameters['item']!.replaceAll(' ', '+')),
            ),
          ),
        ),
      ),
    ),
    GetPage(
      name: feature,
      page: () {
        return Get.arguments ??
            FeatureScreen(
              estate: Estate(
                id: int.parse(Get.parameters['id']!),
                latitude: Get.parameters['latitude'],
                longitude: Get.parameters['longitude'],
              ),
              featureId: Get.parameters['feature_id'],
              path: Get.parameters['path']!,
              pathVideo: Get.parameters['path_video']!,
              skyView: Get.parameters['sky_view']!,
            );
      },
    ),
    GetPage(
      name: businessPlan,
      page: () =>
          BusinessPlanScreen(estateId: int.parse(Get.parameters['id']!)),
    ),
    GetPage(
      name: marketer,
      page: () {
        return Get.arguments ??
            AgentProfileScreen(
              userInfo: Userinfo(id: int.parse(Get.parameters['id']!)),
              isMyProfile: int.parse(Get.parameters['isMyProfile']!),
            );
      },
    ),
    GetPage(
      name: payment,
      page: () => SuccessScreen(estate_id: int.parse(Get.parameters['id']!)),
    ),
    GetPage(
      name: upload_screen,
      page: () => UploadScreen(estateId: int.parse(Get.parameters['id']!)),
    ),
    GetPage(
      name: sucess2,
      page: () => SuccessScreen2(estate_id: int.parse(Get.parameters['id']!)),
    ),
  ];

  static String getUpdateRoute(bool isUpdate) =>
      '$update?update=${isUpdate.toString()}';

  static String getServicesCatalogRoute() => servicesCatalog;
  static String getMyServicesRoute() => myServices;
  static String getProviderStatisticsRoute() => providerStatistics;

  static getRoute(Widget? navigateTo, {bool byPuss = false}) {
    // Forced update / maintenance check temporarily disabled.
    // final configModel = Get.find<SplashController>().configModel;
    // if (configModel == null) return navigateTo;
    //
    // int minimumVersion = 0;
    // if (GetPlatform.isAndroid) {
    //   minimumVersion = configModel.appMinimumVersionAndroid ?? 0;
    // } else if (GetPlatform.isIOS) {
    //   minimumVersion = configModel.appMinimumVersionIos ?? 0;
    // }
    //
    // if (AppConstants.APP_VERSION < minimumVersion) {
    //   return UpdateScreen(isUpdate: true);
    // }
    // if (configModel.maintenanceMode == true) {
    //   return UpdateScreen(isUpdate: false);
    // }
    return navigateTo;
  }
}


/// شاشة شفافة مؤقتة تفتح [DettailsDilog] فور بنائها، لأن رابط Deep Link
/// يحتاج GetPage (Widget)، بينما التصميم الأصلي لعرض التفاصيل هو Dialog.
class _DetailsDeepLinkOpener extends StatefulWidget {
  final int estateId;
  const _DetailsDeepLinkOpener({required this.estateId});

  @override
  State<_DetailsDeepLinkOpener> createState() =>
      _DetailsDeepLinkOpenerState();
}

class _DetailsDeepLinkOpenerState extends State<_DetailsDeepLinkOpener> {
  @override
  void initState() {
    super.initState();
    final DateTime openerStart = DateTime.now();
    debugPrint('DEEPLINK_TIMING: _DetailsDeepLinkOpener.initState called at $openerStart');
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      debugPrint('DEEPLINK_TIMING: postFrameCallback fired after ${DateTime.now().difference(openerStart).inMilliseconds}ms');
      final estateController = Get.find<EstateController>();
      Estate? estate;
      try {
        final DateTime apiStart = DateTime.now();
        estate = await estateController.getEstateDetails(
          Estate(id: widget.estateId),
        );
        debugPrint('DEEPLINK_TIMING: getEstateDetails took ${DateTime.now().difference(apiStart).inMilliseconds}ms');
      } catch (_) {
        // فشل جلب العقار (مثلاً 404 من السيرفر) — ApiChecker يعرض رسالة
        // الخطأ تلقائياً بالفعل داخل getEstateDetails، فقط لا نتابع فتح الحوار.
        estate = null;
      }

      if (Get.isDialogOpen == true) {
        Get.back();
      }
      if (Get.previousRoute.isNotEmpty) {
        Get.back();
      }

      if (estate == null) {
        Get.snackbar(
          'تنبيه',
          'هذا العقار غير موجود أو تم حذفه',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.all(16),
          borderRadius: 14,
          backgroundColor: const Color(0xFFDC2626),
          colorText: Colors.white,
          icon: const Icon(Icons.error_outline_rounded, color: Colors.white, size: 28),
          shouldIconPulse: false,
          boxShadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
          titleText: const Text(
            'تنبيه',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          messageText: const Text(
            'هذا العقار غير موجود أو تم حذفه',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        );
        return;
      }

      Get.dialog(DettailsDilog(estate: estate), barrierDismissible: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    // شاشة تحميل بدل SizedBox.shrink (كان يظهر كشاشة سوداء أثناء جلب تفاصيل
    // العقار عبر رابط عميق). خلفية بلون سطح التطبيق + مؤشّر تحميل.
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: CircularProgressIndicator(
          color: Theme.of(context).primaryColor,
        ),
      ),
    );
  }
}
