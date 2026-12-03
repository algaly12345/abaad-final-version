import 'dart:async';

import 'package:abaad_flutter/features/auth/controller/auth_controller.dart';
import 'package:abaad_flutter/features/estate/controller/estate_controller.dart';
import 'package:abaad_flutter/core/api/api_checker.dart';
import 'package:abaad_flutter/shared/data/models/estate_model.dart';
import 'package:abaad_flutter/shared/data/models/response_model.dart';
import 'package:abaad_flutter/features/profile/data/models/userinfo_model.dart';
import 'package:abaad_flutter/features/profile/data/repositories/user_repo.dart';
import 'package:abaad_flutter/core/routes/route_helper.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
//import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

class UserController extends GetxController implements GetxService {
  final UserRepo userRepo;
  UserController({required this.userRepo});

  UserInfoModel? _userInfoModel;
  UserInfoModel? _agentInfoModel;
  XFile? _pickedFile;
  XFile? get pickedFile => _pickedFile;
  bool _isLoading = false;
  EstateModel? _estateModel;
  final String _estateType = 'all';

  UserInfoModel? get userInfoModel => _userInfoModel;
  UserInfoModel? get agentInfoModel => _agentInfoModel;

  bool get isLoading => _isLoading;
  EstateModel? get estateModel => _estateModel;
  String get estateType => _estateType;

  var latitude = '0'.obs;
  var longitude = '0'.obs;
  var address = 'Getting Address..'.obs;
  StreamSubscription<Position>? streamSubscription;

  Future<ResponseModel> getUserInfo() async {
    _pickedFile = null;
    ResponseModel responseModel;
    _isLoading = true;
    //update();

    try {
      Response? response = await userRepo.getUserInfo();

      // طباعة استجابة السيرفر للتأكد من وصول البيانات
      debugPrint(
        "==================== 📥 [USER INFO RESPONSE] 📥 ====================",
      );
      debugPrint("كود الحالة: ${response?.statusCode}");
      debugPrint("محتوى البيانات: ${response?.body}");
      debugPrint(
        "=================================================================",
      );

      if (response?.statusCode == 200) {
        _userInfoModel = UserInfoModel.fromJson(response?.body);
        responseModel = ResponseModel(true, 'successful');
      } else {
        responseModel = ResponseModel(
          false,
          response?.statusText.toString() ?? "",
        );
        ApiChecker.checkApi(response!, showToaster: true);
      }
    } catch (e, stackTrace) {
      // 🛠️ في حال حدوث أي مشكلة أثناء معالجة البيانات، سيتم طباعتها هنا فوراً دون تعليق التطبيق
      debugPrint("❌ [USER INFO ERROR] ❌: $e");
      debugPrint(stackTrace.toString());
      responseModel = ResponseModel(false, e.toString());
    }

    _isLoading = false;
    update();
    return responseModel;
  }

  Future<ResponseModel> getUserInfoByID(int id) async {
    //print("mohammed  =====================>");
    _pickedFile = null;
    ResponseModel responseModel;
    Response? response = await userRepo?.getUserInfoById(id);
    //print("mohammed  =====================>${response?.body}");
    if (response?.statusCode == 200) {
      _agentInfoModel = UserInfoModel.fromJson(response?.body);
      responseModel = ResponseModel(true, 'successful');
    } else {
      responseModel = ResponseModel(false, response!.statusText.toString());
      // ApiChecker.checkApi(response, showToaster: true);
    }
    update();
    return responseModel;
  }

  /*Future<ResponseModel> updateUserInfo(UserInfoModel updateUserModel, String password) async {
    _isLoading = true;
    update();
    ResponseModel _responseModel;
    Response response = await userRepo.updateProfile(updateUserModel, password, _pickedFile);
    _isLoading = false;
    if (response.statusCode == 200) {
      Map map = jsonDecode(await response.body);
      String message = map["message"];
      _userInfoModel = updateUserModel;
      _responseModel = ResponseModel(true, message);
    } else {
      _responseModel = ResponseModel(false, response.statusText);
      //print('${response.statusCode} ${response.statusText}');
    }
    update();
    return _responseModel;
  }*/
  //
  // Future<ResponseModel> updateUserInfo(UserInfoModel updateUserModel, String token) async {
  //   _isLoading = true;
  //   update();
  //   ResponseModel responseModel;
  //   Response? response = await userRepo.updateProfile(updateUserModel, _pickedFile!, token);
  //   _isLoading = false;
  //   if (response.statusCode == 200) {
  //     _userInfoModel = updateUserModel;
  //     responseModel = ResponseModel(true, response.bodyString!);
  //     _pickedFile = null;
  //     getUserInfo();
  //     //print(response.bodyString);
  //   } else {
  //     responseModel = ResponseModel(false, response.statusText!);
  //     //print(response.statusText);
  //   }
  //   update();
  //   return responseModel;
  // }

  // Future<ResponseModel> updateUserInfo(UserInfoModel updateUserModel, String token) async {
  //   _isLoading = true;
  //   update();
  //   ResponseModel responseModel;
  //
  //   // تمرير الصورة فقط إذا كانت موجودة، وإلا null
  //   Response? response = await userRepo.updateProfile(updateUserModel, _pickedFile!, token);
  //
  //   _isLoading = false;
  //   if (response.statusCode == 200) {
  //     _userInfoModel = updateUserModel;
  //     responseModel = ResponseModel(true, response.bodyString!);
  //     _pickedFile = null;
  //     getUserInfo();
  //   } else {
  //     responseModel = ResponseModel(false, response.statusText!);
  //   }
  //
  //   update();
  //   return responseModel;
  // }

  Future<ResponseModel> updateUserInfo(
      UserInfoModel updateUserModel,
      String token,
      ) async {
    _isLoading = true;
    update();

    ResponseModel responseModel;

    // استدعاء الدالة بناءً على وجود صورة أو لا
    Response? response;
    if (_pickedFile != null) {
      response = await userRepo.updateProfile(
        updateUserModel,
        _pickedFile,
        token,
      );
    } else {
      response = await userRepo.updateProfile(updateUserModel, null, token);
    }

    _isLoading = false;

    if (response.statusCode == 200) {
      _userInfoModel = updateUserModel;
      responseModel = ResponseModel(true, response.bodyString!);
      _pickedFile = null;
      getUserInfo();
    } else {
      responseModel = ResponseModel(false, response.statusText!);
    }

    update();
    return responseModel;
  }

  void pickImage() async {
    _pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
    update();
  }

  void initData() {
    _pickedFile = null;
  }


  Future removeUser() async {
    _isLoading = true;
    update();

    Response response = await userRepo.removeAccount();

    _isLoading = false;
    update();

    if (response.statusCode == 200) {
      showCustomSnackBar('your_account_remove_successfully'.tr, isError: false);
      Get.find<AuthController>().clearSharedData();
      Get.offAllNamed(RouteHelper.getSignInRoute(RouteHelper.splash));
    } else {
      Get.back();
      // 409 = للحساب عقارات أو عروض، فنعرض رسالة السيرفر كما هي.
      String message = 'something_went_wrong'.tr;
      final body = response.body;
      if (body is Map && body['errors'] is List && (body['errors'] as List).isNotEmpty) {
        message = (body['errors'][0]['message'] ?? message).toString();
      }
      showCustomSnackBar(message);
    }
  }
  // Future removeUser() async {
  //   _isLoading = true;
  //   update();
  //   Response? response;
  //
  //   if (response?.statusCode == 200) {
  //     showCustomSnackBar('your_account_remove_successfully'.tr);
  //     Get.find<AuthController>().clearSharedData();
  //     Get.offAllNamed(RouteHelper.getSignInRoute(RouteHelper.splash));
  //   } else {
  //     Get.back();
  //     ApiChecker.checkApi(response ?? Response(), showToaster: true);
  //   }
  // }

  void updateUserWithNewData(Userinfo user) {
    _userInfoModel?.userinfo = user;
  }

  /// يمسح بيانات المستخدم المخزّنة بالذاكرة عند تسجيل الخروج — بدونها تبقى
  /// آخر قيمة لـ userType (مثلاً "provider") عالقة لأن UserController
  /// Singleton، فتظهر عناصر خاصة بمزوّد الخدمة لزائر/حساب مختلف بعد الخروج.
  void clearUserInfo() {
    _userInfoModel = null;
    _agentInfoModel = null;
    update();
  }

  @override
  void onInit() async {
    super.onInit();
    //getLocation();
  }

  @override
  void onClose() {
    streamSubscription?.cancel();
  }

  // getLocation() async {
  //   bool serviceEnabled;
  //
  //   LocationPermission permission;
  //   // Test if location services are enabled.
  //   serviceEnabled = await Geolocator.isLocationServiceEnabled();
  //   if (!serviceEnabled) {
  //     // Location services are not enabled don't continue
  //     // accessing the position and request users of the
  //     // App to enable the location services.
  //     await Geolocator.openLocationSettings();
  //     return Future.error('Location services are disabled.');
  //   }
  //   permission = await Geolocator.checkPermission();
  //   if (permission == LocationPermission.denied) {
  //     permission = await Geolocator.requestPermission();
  //     if (permission == LocationPermission.denied) {
  //       // Permissions are denied, next time you could try
  //       // requesting permissions again (this is also where
  //       // Android's shouldShowRequestPermissionRationale
  //       // returned true. According to Android guidelines
  //       // your App should show an explanatory UI now.
  //       return Future.error('Location permissions are denied');
  //     }
  //   }
  //   if (permission == LocationPermission.deniedForever) {
  //     // Permissions are denied forever, handle appropriately.
  //     return Future.error(
  //         'Location permissions are permanently denied, we cannot request permissions.');
  //   }
  //   // When we reach here, permissions are granted and we can
  //   // continue accessing the position of the device.
  //   streamSubscription =
  //       Geolocator.getPositionStream().listen((Position position) {
  //         latitude.value = '${position.latitude}';
  //         longitude.value = '${position.longitude}';
  //         //print("addressssssssssss");
  //         // getAddressFromLatLang(position);
  //       });
  //   //print("addressssssssssss");
  // }

  // Future<void> getAddressFromLatLang(Position position) async {
  //   List<Placemark> placemark =
  //   await placemarkFromCoordinates(position.latitude, position.longitude);
  //   Placemark place = placemark[0];
  //   address.value = ' ${place.subLocality}, ${place.locality},${place.country}';
  //   //print("adress-------------------------------------${place.locality},${place.country}");
  // }

  Future<void> getEstateByUser(int offset, bool reload, int userId) async {
    if (reload) {
      _estateModel = null;
      update();
    }
    Response? response = await userRepo?.getEstateList(
      offset,
      _estateType,
      userId,
    );
    if (response?.statusCode == 200) {
      if (offset == 1) {
        _estateModel = EstateModel.fromJson(response?.body);
        //print("estate response ...............${response?.body}");
      } else {
        _estateModel?.totalSize = EstateModel.fromJson(
          response?.body,
        ).totalSize;
        _estateModel?.offset = EstateModel.fromJson(response?.body).offset;
        _estateModel?.estates?.addAll(
          EstateModel.fromJson(response?.body).estates as Iterable<Estate>,
        );
        Get.find<EstateController>().getCategoryList(response?.body);
      }
      update();
    } else {
      ApiChecker.checkApi(response!, showToaster: true);
    }
  }

  String? transId;
  var random = ''.obs;
  int? codeStatus;

  /// يمنع تداخل طلبات فحص حالة نفاذ (المؤقت كل 5 ثوانٍ قد يسبق رد الطلب السابق).
  bool _checkingNafath = false;

  // ---------------------------------------------------------------------
  // رقم رخصة فال
  // ---------------------------------------------------------------------

  /// رقم رخصة فال من الحساب: users ثم userinfo ثم agent (السيرفر قد يملأ أحدها فقط).
  String get falLicenseNumber {
    final m = _userInfoModel;
    for (final v in [m?.falLicenseNumber, m?.userinfo?.falLicenseNumber, m?.agent?.falLicenseNumber]) {
      final t = (v ?? '').trim();
      if (t.isNotEmpty && t != 'null') return t;
    }
    return '';
  }

  /// يحفظ رقم فال في الحساب (users + agents) عبر POST /api/v1/customer/update-fal.
  /// يرجع null عند النجاح، أو رسالة الخطأ.
  Future<String?> updateFalLicense(String fal) async {
    try {
      final response = await userRepo.apiClient.postData(
        '/api/v1/customer/update-fal',
        {'fal_license_number': fal},
      );
      if (response.statusCode == 200) {
        await getUserInfo();
        return null;
      }
      final body = response.body;
      if (body is Map && body['errors'] is List && (body['errors'] as List).isNotEmpty) {
        return (body['errors'][0]['message'] ?? 'fal_save_failed'.tr).toString();
      }
      return 'fal_save_failed'.tr;
    } catch (_) {
      return 'fal_save_failed'.tr;
    }
  }

  /// إن لم يكن للحساب رقم رخصة فال تظهر نافذة إجبارية لإدخاله.
  /// تُستدعى بعد نجاح نفاذ، وقبل فتح شاشة الترخيص عند "أضف إعلان عقاري".
  /// ترجع true إذا أصبح للحساب رقم فال.
  /// [alreadyChecked]: البيانات جُلبت للتو من السيرفر (لا حاجة لطلب آخر).
  Future<bool> ensureFalLicense({bool refresh = true, bool alreadyChecked = false}) async {
    if (!alreadyChecked) {
      if (refresh || _userInfoModel == null) await getUserInfo();
      // البيانات المخزّنة قد تكون قديمة: تأكد من السيرفر قبل إظهار النافذة
      if (falLicenseNumber.isEmpty && !refresh) await getUserInfo();
    }
    if (falLicenseNumber.isNotEmpty) return true;
    if (Get.isDialogOpen ?? false) return false; // نافذة أخرى مفتوحة بالفعل
    await Get.dialog(const _FalRequiredDialog(), barrierDismissible: false);
    return falLicenseNumber.isNotEmpty;
  }

  // void validateNafath(String idNumber,BuildContext context) async {
  //   _isLoading = true;
  //   update();
  //   try {
  //     final response = await userRepo?.validateNafath(idNumber);
  //
  //     codeStatus=response?.statusCode;
  //     if (response?.statusCode != 200) {
  //       final errorMessage = response?.body['message']['message'].toString();
  //       Get.snackbar('Error', errorMessage!);
  //     } else {
  //       transId = response?.body['transId'];
  //       random.value = response?.body['random'];
  //       // Handle the successful response
  //       //print("----------$transId");
  //       //print("----------${random.value}");
  //
  //
  //       // AwesomeDialog(
  //       //   context: context,
  //       //   btnCancelColor:Theme.of(context).primaryColor ,
  //       //   btnOkColor: Theme.of(context).primaryColor,
  //       //   barrierColor: Theme.of(context).primaryColor,
  //       //   dialogType: DialogType.success,
  //       //   borderSide:  BorderSide(
  //       //     color:Theme.of(context).primaryColor,
  //       //     width: 2,
  //       //   ),
  //       //
  //       //   buttonsBorderRadius: const BorderRadius.all(
  //       //     Radius.circular(2),
  //       //   ),
  //       //   dismissOnTouchOutside: true,
  //       //   dismissOnBackKeyPress: false,
  //       //   onDismissCallback: (type) {
  //       //     ScaffoldMessenger.of(context).showSnackBar(
  //       //       SnackBar(
  //       //         content: Text('Dismissed by $type'),
  //       //       ),
  //       //     );
  //       //   },
  //       //   headerAnimationLoop: false,
  //       //   animType: AnimType.bottomSlide,
  //       //   title: '$random',
  //       //   desc: 'click_on_confirm_the_authentication_process'.tr,
  //       //   showCloseIcon: true,
  //       //   btnOkOnPress: () {
  //       //     //print("--------------------------------------------idNumber-${idNumber}random  $random transId$transId ");
  //       //     checkRequestStatus(idNumber,transId!,random.toString());
  //       //   },
  //       // ).show();
  //
  //     }
  //   } catch (e) {
  //
  //     Get.snackbar('Error', e.toString());
  //   } finally {
  //     _isLoading = false;
  //   }
  // }
  //
  //

  Future<void> validateNafath(
      String idNumber,
      BuildContext context, {
        VoidCallback? onVerified,
      }) async {
    _isLoading = true;
    update();
    try {
      final response = await userRepo?.validateNafath(idNumber);

      codeStatus = response?.statusCode;

      if (response?.statusCode == 200) {
        // نجاح العملية
        transId = response?.body['transId'];
        random.value = response?.body['random'];

        Get.snackbar('Success', 'تم إنشاء طلب التحقق بنجاح');

        // عرض الديالوج المخصص مع إرسال الطلب تلقائيًا
        showVerificationDialogAuto(
          context,
          idNumber,
          transId!,
          random.value,
          onVerified: onVerified,
        );
      } else if (response?.statusCode == 400) {
        final errorMessage = response?.body['message']['message'].toString();
        if (errorMessage != null &&
            errorMessage.contains("There Is Active Trx")) {
          Get.snackbar(
            'تنبيه',
            'يوجد عملية تحقق سابقة لم تنته بعد. حاول لاحقًا.',
          );
        } else {
          Get.snackbar('خطأ', errorMessage ?? 'حدث خطأ غير معروف');
        }
      } else {
        final errorMessage = response?.body['message']['message'].toString();
        Get.snackbar('خطأ', errorMessage ?? 'حدث خطأ غير معروف');
      }
    } catch (e) {
      Get.snackbar('خطأ', e.toString());
    } finally {
      _isLoading = false;
      update();
    }
  }

  // تعديل checkRequestStatus لإرجاع bool
  Future<bool> checkRequestStatus(
      String nationalId,
      String transId,
      String random, {
        VoidCallback? onVerified,
      }) async {
    if (_checkingNafath) return false; // طلب سابق ما زال قيد التنفيذ
    _checkingNafath = true;
    final Response? response;
    try {
      response = await userRepo?.checkRequestStatus(
        nationalId,
        transId,
        random,
      );
    } finally {
      _checkingNafath = false;
    }

    if (response?.statusCode == 200) {
      if (onVerified != null) {
        // استدعاء مخصص (مثلاً من شاشة ترقية مزود الخدمة) بدل التنقل الافتراضي
        // للشاشة الرئيسية، حتى يكمل المستخدم نفس التدفق الذي بدأ منه.
        onVerified();
      } else {
        Get.offAllNamed(RouteHelper.getInitialRoute());
        showCustomSnackBar('registration_successful'.tr, isError: false);
      }
      // بعد إغلاق نافذة نفاذ والانتقال: تحقق من رقم رخصة فال (إجباري إن كان ناقصًا)
      Future.delayed(const Duration(milliseconds: 900), ensureFalLicense);
      return true;
    } else {
      // أثناء الانتظار (لم يوافق المستخدم بعد) لا نعرض رسالة خطأ كل 5 ثوانٍ
      if (response?.statusCode != 400) {
        final body = response?.body;
        final errorMessage = (body is Map && body['message'] is Map) ? body['message']['message']?.toString() : null;
        showCustomSnackBar(errorMessage ?? 'حدث خطأ');
      }
      return false;
    }
  }

  // Future<ResponseModel?> checkRequestStatus(String nationalId, String transId, String random) async {
  //   final response = await userRepo?.checkRequestStatus(nationalId,transId,random);
  //
  //   if (response?.statusCode == 200) {
  //     Get.offAllNamed(RouteHelper.getInitialRoute() );
  //     showCustomSnackBar('registration_successful'.tr, isError: false);
  //
  //   } else {
  //     final errorMessage = response?.body['message']['message'].toString();
  //   //  Get.snackbar('Error', errorMessage);
  //     showCustomSnackBar(errorMessage!);
  //     //print("=============================================$errorMessage");
  //     //print("=============================================${response?.body}");
  //     //throw Exception('Failed to check status: ${response.body}');
  //   }
  //   return null;
  // }
  //

  void showVerificationDialogAuto(
      BuildContext context,
      String idNumber,
      String transId,
      String random, {
        VoidCallback? onVerified,
      }) {
    int countdown = 60; // الوقت بالثواني
    Timer? timerCountdown;
    Timer? timerRequest;

    showDialog(
      context: context,
      barrierDismissible: false, // منع الإغلاق باللمس خارج الديالوج
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            // بدء العد التنازلي
            if (timerCountdown == null) {
              timerCountdown = Timer.periodic(const Duration(seconds: 1), (t) {
                if (countdown == 0) {
                  t.cancel();
                  timerRequest?.cancel(); // إيقاف طلبات التحقق
                  Navigator.of(context).pop(); // اغلاق الديالوج
                } else {
                  setState(() {
                    countdown--;
                  });
                }
              });
            }

            // بدء إرسال الطلب كل 5 ثواني
            if (timerRequest == null) {
              timerRequest = Timer.periodic(const Duration(seconds: 5), (
                  t,
                  ) async {
                bool success = await checkRequestStatus(
                  idNumber,
                  transId,
                  random,
                  onVerified: onVerified,
                );
                if (success) {
                  t.cancel();
                  timerCountdown?.cancel();
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  }
                }
              });
            }

            return Dialog(
              backgroundColor: Colors.white.withOpacity(0.95),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: Theme.of(context).primaryColor,
                  width: 2,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Theme.of(
                        context,
                      ).primaryColor.withOpacity(0.2),
                      child: Text(
                        random,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      'click_on_confirm_the_authentication_process'.tr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      'Time remaining: $countdown s',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            timerCountdown?.cancel();
                            timerRequest?.cancel();
                            Navigator.of(context).pop(); // اغلاق الديالوج
                          },
                          child: Text(
                            'Cancel'.tr,
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).then((_) {
      timerCountdown?.cancel();
      timerRequest?.cancel();
    });
  }




}


// ===========================================================================
// نافذة إجبارية: إدخال رقم رخصة فال بعد التوثيق بنفاذ
// ===========================================================================

class _FalRequiredDialog extends StatefulWidget {
  const _FalRequiredDialog();

  @override
  State<_FalRequiredDialog> createState() => _FalRequiredDialogState();
}

class _FalRequiredDialogState extends State<_FalRequiredDialog> {
  static const Color _brand = Color(0xFF2E6DA4);
  static const Color _danger = Color(0xFFDC2626);
  static const String _font = 'IBMPlexSansArabic';

  final TextEditingController _fal = TextEditingController();
  bool _saving = false;
  String? _error;

  TextStyle _ts(double size, {FontWeight w = FontWeight.w500, Color c = const Color(0xFF1B2433), double h = 1.5}) =>
      TextStyle(fontFamily: _font, fontSize: size, fontWeight: w, color: c, height: h);

  @override
  void dispose() {
    _fal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final v = _fal.text.trim();
    if (v.length < 5) {
      setState(() => _error = 'fal_invalid'.tr);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final err = await Get.find<UserController>().updateFalLicense(v);
    if (!mounted) return;
    if (err == null) {
      Get.back();
      showCustomSnackBar('fal_saved'.tr, isError: false);
    } else {
      setState(() {
        _saving = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // إجباري: لا يُغلق بزر الرجوع
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(color: _brand.withValues(alpha: 0.1), shape: BoxShape.circle),
                  child: const Icon(Icons.workspace_premium_rounded, color: _brand, size: 32),
                ),
              ),
              const SizedBox(height: 12),
              Text('fal_required_title'.tr,
                  textAlign: TextAlign.center, style: _ts(17, w: FontWeight.w700, h: 1.35)),
              const SizedBox(height: 6),
              Text('fal_required_desc'.tr,
                  textAlign: TextAlign.center, style: _ts(13, c: const Color(0xFF6B7280), h: 1.7)),
              const SizedBox(height: 16),
              TextField(
                controller: _fal,
                enabled: !_saving,
                autofocus: true,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(20)],
                style: _ts(18, w: FontWeight.w700, h: 1.2).copyWith(letterSpacing: 1.5),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  hintText: 'fal_hint'.tr,
                  hintStyle: _ts(14, c: const Color(0xFF9CA3AF), h: 1.2),
                  filled: true,
                  fillColor: const Color(0xFFF7F9FC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: _error == null ? const Color(0xFFE3E8EF) : _danger),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: _error == null ? _brand : _danger, width: 1.5),
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE3E8EF)),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(_error!, textAlign: TextAlign.center, style: _ts(12, c: _danger, h: 1.4)),
              ],
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brand,
                    disabledBackgroundColor: _brand.withValues(alpha: 0.6),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _saving
                      ? const SizedBox(
                      width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                      : Text('fal_save'.tr, style: _ts(15, w: FontWeight.w700, c: Colors.white, h: 1.2)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}