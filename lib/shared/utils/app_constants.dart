import 'package:abaad_flutter/features/language/data/models/language_model.dart';
import 'package:abaad_flutter/shared/utils/images.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class AppConstants {
  static final myLocation = LatLng(51.5090214, -0.1982948);

  static const String APP_NAME = 'Baad';
  static const double APP_VERSION = 15.0;
  static const String LOGIN_URI = '/api/v1/auth/login';

  static const String BASE_URL = 'https://app.abaadapp.sa';

  // فعّل هذا للاختبار المحلي فقط (مع إضافة العنوان لـ network_security_config.xml)
  // ⚠️ اختبار محلي فقط — أعِده إلى app.abaadapp.sa أعلاه قبل أي رفع/بناء إنتاج.
  // static const String BASE_URL = 'http://10.108.21.222';


  static const String CUSTOMER_DELETE_ACCOUNT_URI = '/api/v1/customer/account';
  // static const String BASE_URL = 'https://baad.arabengksa.com';
  static const String LAND_SERVICE_URL =
      'https://geoportal-st.gasgi.gov.sa/hosting/rest/services/Hosted/MOT_Layer04_View/FeatureServer/0/query?where=1%3D1&outFields=&outSR=4326&f=json';
  // static const String BASE_URL = 'http://192.168.196.37/abbaadRepo';
  static const String REGISTER_URI = '/api/v1/auth/register';
  static const String THEME = 'theme';
  static const String TOKEN = 'abaad_token';
  static const String STARTUP_PERMISSIONS_REQUESTED =
      'startup_permissions_requested';
  static const String SERVICE_OFFER_TERMS_AGREED = 'service_offer_terms_agreed';
  static const String COUNTRY_CODE = 'country_code';
  static const String LANGUAGE_CODE = 'language_code';
  // static const String ZONE_ID = 'zoneId';
  static const String LOCALIZATION_KEY = 'X-localization';
  static const String LATITUDE = 'latitude';
  static const String LONGITUDE = 'longitude';
  static const String ZONE_ID = 'zoneId';
  static const String TOKEN_URI = '/api/v1/customer/cm-firebase-token';
  static const String TOPIC = 'all_zone_customer';
  static const String USER_PASSWORD = 'user_password';
  static const String USER_NUMBER = 'user_number';
  static const String USER_COUNTRY_CODE = 'user_country_code';
  static const String NOTIFICATION = 'notification';
  static const String VERIFY_TOKEN_URI = '/api/v1/auth/verify-token';
  static const String UPDATE_ZONE_URL = '/api/v1/customer/update-zone';
  static const String ZONE_LIST_URI = '/api/v1/zone/list';
  static const String SEARCH_HISTORY = 'search_history';
  static const String SUGGESTED_FOOD_URI = '/api/v1/customer/suggested-foods';
  static const String SEARCH_URI = '/api/v1/';
  static const String INTRO = 'intro';
  static const String NOTIFICATION_COUNT = 'notification_count';
  static const String CONFIG_URI = '/api/v1/config';
  static const String ADDRESS_LIST_URI = '/api/v1/customer/address/list';
  static const String ZONE_URI = '/api/v1/config/get-zone-id';
  static const String REMOVE_ADDRESS_URI =
      '/api/v1/customer/address/delete?address_id=';
  static const String ADD_ADDRESS_URI = '/api/v1/customer/address/add';
  static const String UPDATE_ADDRESS_URI = '/api/v1/customer/address/update/';
  static const String GEOCODE_URI = '/api/v1/config/geocode-api';
  static const String SEARCH_LOCATION_URI =
      '/api/v1/config/place-api-autocomplete';
  static const String PLACE_DETAILS_URI = '/api/v1/config/place-api-details';
  static const String VERIFY_PHONE_URI = '/api/v1/auth/verify-phone';
  static const String CUSTOMER_SEND_PHONE_OTP_URI =
      '/api/v1/customer/phone/send-otp';
  static const String CUSTOMER_VERIFY_PHONE_OTP_URI =
      '/api/v1/customer/phone/verify-otp';
  static const String CATEGORIES = '/api/v1/categories';
  static const String CATEGORY_ESTATEURI = '/api/v1/estate/get-estate';
  static const String MAP_ESTATE_URI = '/api/v1/estate/map-list';

  static const String ZONE_ALL = '/api/v1/zones';
  static const String UPDATE_PROFILE_URI = '/api/v1/customer/update-profile';
  static const String CUSTOMER_INFO_URI = '/api/v1/customer/info';
  static const String BANNER_URI = '/api/v1/banners';
  static const String NOTIFICATION_URI = '/api/v1/customer/notifications';
  static const String ESTATE_DETAILS_URI = '/api/v1/estate/details/';
  static const String REGISTER_AS_AGENT = '/api/v1/customer/complete-agent';
  static const String RESTAURANT_PACKAGES_URI = '/api/v1/estate/package-view';
  static const String PROPERTIES_URI = '/api/v1/estate/get-properties';
  static const String BUSINESS_PLAN_URI = '/api/v1/auth/vendor/business_plan';

  // Provider subscriptions
  static const String PROVIDER_OFFER_SETUP_DATA_URI =
      '/api/v1/provider-subscriptions/offer-setup-data';
  static const String PROVIDER_CALCULATE_PRICE_URI =
      '/api/v1/provider-subscriptions/calculate-price';
  static const String PROVIDER_STORE_OFFER_URI =
      '/api/v1/provider-subscriptions/store-offer';
  static const String PROVIDER_UPDATE_IDENTITY_URI =
      '/api/v1/provider-subscriptions/update-identity';
  static const String PROVIDER_SUBSCRIPTION_STATUS_PREFIX =
      '/api/v1/provider-subscriptions/';
  static const String PROVIDER_RESUME_PAYMENT_PREFIX =
      '/api/v1/provider-subscriptions/';
  static const String PROVIDER_UPDATE_BUSINESS_INFO_URI =
      '/api/v1/provider-subscriptions/update-business-info';
  static const String PROVIDER_PERMISSIONS_URI = '/api/v1/provider/permissions';

  static const String empty_box = 'assets/image/empty_box.png';
  static const String FACILITIES = "/api/v1/estate/get-facilities";
  static const String CREATE_ESATE_URI = "/api/v1/estate/create";
  static const String UPDATE_ESATE_URI = "/api/v1/estate/update";
  static const String AGENT_INFO = '/api/v1/estate/agent-info';
  static const String CONVERSATION_LIST_URI = '/api/v1/message/list';
  static const String SEARCH_CONVERSATION_LIST_URI =
      '/api/v1/customer/message/search-list';
  static const String MESSAGE_LIST_URI = '/api/v1/message/details';
  static const String SEND_MESSAGE_URI = '/api/v1/message/send';
  static const String WISH_LIST_GET_URI = '/api/v1/wish-list';
  static const String ADD_WISH_LIST_URI = '/api/v1/wish-list/add?';
  static const String REMOVE_WISH_LIST_URI = '/api/v1/wish-list/remove';
  static const String WALLET_TRANSACTION_URL = '/api/v1/wallet/transactions';
  static const String REFERRAL_MY_LINK_URL = '/api/v1/referrals/my-link';
  static const String REFERRAL_LIST_URL = '/api/v1/referrals';
  static const String REFERRAL_SUMMARY_URL = '/api/v1/referrals/summary';
  static const String REFERRAL_WITHDRAWALS_URL =
      '/api/v1/referrals/withdrawals';
  static const String REFERRAL_PAYOUT_METHOD_URL =
      '/api/v1/referrals/payout-method';

  // رابط مشاركة العقار: GET /api/v1/estate/{id}/share-link → رابط ChottuLink
  // قصير وجهته app.abaadapp.sa/details/{id}. **ليس رابط إحالة** — لا كود ولا
  // مكافأة؛ فقط فتح التطبيق + deferred deep link + بطاقة معاينة بصورة العقار.
  static const String ESTATE_SHARE_LINK_URI = '/api/v1/estate/';

  // وجهة رابط تفاصيل العقار (نطاق الإنتاج دائمًا) — احتياط يُشارَك مباشرةً حين
  // يفشل/يبطئ إنشاء الرابط القصير. نفس ما يعالجه ReferralLinkManager الحالة (1).
  static const String ESTATE_DETAILS_DEEPLINK_BASE =
      'https://app.abaadapp.sa/details/';

  // ChottuLink (بديل Firebase Dynamic Links): مفتاح SDK للجوال + النطاق
  // يصلان من الباكند ضمن /api/v1/config (جدول business_settings:
  // chottulink_mobile_sdk_key / chottulink_domain)، ويُخزَّنان في
  // SharedPreferences ليُقرآ مبكرًا في main() عند الفتح البارد. النطاق
  // الافتراضي أدناه احتياط لحين أول مزامنة إعدادات — يجب أن يطابق مضيف
  // intent-filter في AndroidManifest.xml وapplinks في Runner.entitlements
  // (كلاهما لا يمكن ضبطه وقت التشغيل).
  static const String CHOTTULINK_SDK_KEY_PREF = 'chottulink_sdk_key';
  static const String CHOTTULINK_DOMAIN_PREF = 'chottulink_domain';
  static String chottulinkDomain = 'abaadapp.chottu.link';

  // مفتاح SDK مُضمَّن كاحتياط: في **أول تشغيل بعد التثبيت** — وهي الحالة
  // الوحيدة المهمة للرابط المؤجَّل (deferred deep link) — لا يكون المفتاح
  // القادم من /api/v1/config قد خُزِّن في SharedPreferences بعد، فتتأخّر
  // تهيئة ChottuLink SDK لِما بعد نداء الإعدادات، وتُهدر الطلقة الوحيدة
  // التي يفحص فيها الـ SDK الأصلي رابط التثبيت المؤجَّل (يمهل 6s للتهيئة
  // ثم يضبط deferred_check_done نهائيًا). هذا مفتاح عميل عام (c_app_…)
  // مشحون أصلًا داخل الحزمة ومكشوف في رد /api/v1/config — تضمينه هنا لا
  // يكشف سرًّا، لكنه يتيح تهيئة الـ SDK فورًا قبل أي فحص. القيمة القادمة
  // من الباكند تظل لها الأولوية (تدوير المفتاح — انظر onConfigChottuLink).
  // **يجب أن يطابق `chottulink_mobile_sdk_key` في business_settings على
  // الإنتاج** (BASE_URL أعلاه = app.abaadapp.sa دائمًا). آخر تحقّق من
  // https://app.abaadapp.sa/api/v1/config : 2026-09-07.
  static const String CHOTTULINK_SDK_KEY_FALLBACK =
      'c_app_YKYjoD4DZYS5Uka8KVxUmajPWmrcowhl';
  static const String LOYALTY_TRANSACTION_URL =
      '/api/v1/loyalty-point/transactions';
  static const String LOYALTY_POINT_TRANSFER_URL =
      '/api/v1/customer/loyalty-point/point-transfer';
  static const String ADVANTAGES = "/api/v1/estate/get-advantages";
  static const String REGIONS = '/api/v1/zones/get-regions';
  static const String DISTRICT_BY_CITY =
      '/api/v1/zones/get-districts-by-cities/';
  static const String CITIES_BY_REGIONS =
      '/api/v1/zones/get-cities-by-regions/';
  static const String DELETE_ESTATE_URI = '/api/v1/customer/delete';
  static const String countryCode = 'country_code';
  static const String languageCode = 'language_code';
  static const String userAddress = 'user_address';
  static const String userNumber = 'user_number';
  static const String userCountryCode = 'user_country_code';
  static const String zoneId = 'zoneId';
  static const String localizationKey = 'X-localization';
  static const String latitude = 'latitude';
  static const String longitude = 'longitude';
  static const String createReport = 'estate/create-report';
  static const String nafath = '/api/v1/customer/nafath-validation';
  static const String check_request_status =
      '/api/v1/customer/check-request-status';
  static const googleMapKey = 'AIzaSyAwM15LYUky7qqVuXdBQc9zavA39y487jQ';
  // static const String token = 'multivendor_token';

  static const String verifyLicense = '/api/v1/estate/check-license';

  static const String PROVIDER_UPDATE_LOGO_URI =
      '/api/v1/provider-subscriptions/update-logo';

  static List<int> tips = [0, 5, 10, 15, 20, 30, 50];

  /// Languages
  static List<LanguageModel> languages = [
    LanguageModel(
      imageUrl: Images.english,
      languageName: 'English',
      countryCode: 'US',
      languageCode: 'en',
    ),
    LanguageModel(
      imageUrl: Images.arabic,
      languageName: 'عربى',
      countryCode: 'SA',
      languageCode: 'ar',
    ),
  ];
}
