import 'dart:convert';

import 'package:abaad_flutter/features/category/controller/category_controller.dart';
import 'package:abaad_flutter/core/api/api_checker.dart';
import 'package:abaad_flutter/core/api/api_client.dart';
import 'package:abaad_flutter/features/estate/controller/estate_share_helper.dart';
import 'package:abaad_flutter/features/estate/data/bodies/estate_body.dart';
import 'package:abaad_flutter/shared/data/models/category_model.dart';
import 'package:abaad_flutter/shared/data/models/estate_model.dart';
import 'package:abaad_flutter/features/estate/data/repositories/estate_repo.dart';
import 'package:abaad_flutter/core/routes/route_helper.dart';
import 'package:abaad_flutter/shared/utils/app_constants.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
class EstateController extends GetxController implements GetxService {
  final EstateRepo estateRepo;

  EstateController({required this.estateRepo});

  var currentStep = 0.obs;
  EstateModel? _estateModel;
  EstateModel? _estateModel1;
  List<Estate>? _estateList;
  Estate? _restaurant;
  Estate? _estate;
  int _categoryIndex = 0;
  int _categoryPostion = 0;

  int _categoryName = 0;

  List<CategoryModel>? _categoryList;
  bool _isLoading = false;
  String _estateType = 'all';
  final String _type = 'all';
  final String _searchType = 'all';
  final String _searchText = '';
  int _foodOffset = 1;
  final List<int> _foodOffsetList = [];
  int? _foodPageSize;
  bool _foodPaginate = false;
  XFile? _pickedLogo;
  XFile? _pickedCover;
  List<Property>? _categoryRestList;
  XFile? _pickedImage;
  XFile? _pickedPlanedImage;
  List<XFile> _pickedIdentities = [];

  List<XFile> _pickPlaned = [];
  int _currentIndex = 0;
  String? _address;

  List<int> _categoryIds = [];

  final List<String> _tagList = [];
  List<String> options = [
    "ممرات مكيفة",
    "التحكم بالستائر",
    "التحكم باإنارة",
    "اطلالة بحرية",
    "الدخول الزكي",
    "التحكم بالتكيف"
  ];
  final List<String> _reportList = ['مالك عقار', 'وسيط عقاري'];

  Rx<List<String>> selectedOptionList = Rx<List<String>>([]);
  var selectedOption = ''.obs;
  List<bool>? _advantagesSelectedList;

  int _reportIndex = 0;

  EstateModel? get estateModel => _estateModel;
  EstateModel? get estateModel1 => _estateModel1;

  List<Estate>? get estateList => _estateList;

  Estate? get estate => _estate;

  int get categoryIndex => _categoryIndex;

  List<CategoryModel>? get categoryList => _categoryList;

  bool get isLoading => _isLoading;

  String get estateType => _estateType;

  String get type => _type;

  String get searchType => _searchType;

  String get searchText => _searchText;

  XFile? get pickedLogo => _pickedLogo;

  XFile? get pickedCover => _pickedCover;

  List<Property>? get categoryRestList => _categoryRestList;

  List<String> get tagList => _tagList;

  int get categoryPostion => _categoryPostion;

  int get categoryName => _categoryName;

  XFile? get pickedImage => _pickedImage;
  XFile? get pickedPlanedImage => _pickedPlanedImage;

  List<XFile> get pickedIdentities => _pickedIdentities;
  List<XFile> get pickPlaned => _pickPlaned;

  int get currentIndex => _currentIndex;

  String? get address => _address;
  List<bool>? get advantagesSelectedList => _advantagesSelectedList;
  List<int> get categoryIds => _categoryIds;
  Estate? get restaurant => _restaurant;
  List<String> get reportList => _reportList;
  RxBool isLoading2 = false.obs;

  // 🔹 حالة البحث الشامل عن العقارات
  List<Estate>? _searchResults;
  bool _isSearchingEstates = false;
  String _lastSearchQuery = '';

  List<Estate>? get searchResults => _searchResults;
  bool get isSearchingEstates => _isSearchingEstates;
  String get lastSearchQuery => _lastSearchQuery;




  int advertiserType = 0; // القيمة الافتراضية 0

  void setAdvertiserType(String type) {
    if (type == 'فرد') {
      advertiserType = 1;
    } else if (type == 'منشأة') {
      advertiserType = 2;
    } else {
      advertiserType = 0; // قيمة افتراضية إذا لم يتم تحديد النوع
    }
    update(); // تحديث واجهة المستخدم
  }


  Future<void> getEstateList(int offset, bool reload ,int categoryId) async {
    if (reload) {
      _estateModel = null;
      update();
    }
    Response response = await estateRepo.getEstateList(offset, _estateType,0,0);
    if (response.statusCode == 200) {
      if (offset == 1) {
        _estateModel = EstateModel.fromJson(response.body);
        // //print("estate response ...............${response.body}");
      } else {
        _estateModel?.totalSize = EstateModel.fromJson(response.body).totalSize;
        _estateModel?.offset = EstateModel.fromJson(response.body).offset;
        _estateModel?.estates?.addAll(EstateModel.fromJson(response.body).estates as Iterable<Estate>);
      }
      update();
    } else {
      ApiChecker.checkApi(response, showToaster: true);
    }
  }

  /// بحث شامل عن العقارات بالاسم — لكل نداء رقم تسلسلي خاص به (Request
  /// Token) يمنع أي رد متأخر من نداء قديم من الكتابة فوق نتيجة نداء أحدث
  /// (حالة تسابق شائعة في البحث الفوري أثناء الكتابة).
  int _searchRequestId = 0;

  Future<void> searchEstateByName(String name) async {
    final String query = name.trim();
    final int currentRequestId = ++_searchRequestId;

    if (query.isEmpty) {
      _searchResults = null;
      _lastSearchQuery = '';
      _isSearchingEstates = false;
      update();
      return;
    }

    _isSearchingEstates = true;
    _lastSearchQuery = query;
    update();

    try {
      final Response response = await estateRepo.searchEstates(query);

      // 🔹 طباعة تشخيصية مؤقتة — هنشيلها بعد ما نحل المشكلة.
      print('🔍 SEARCH URL/STATUS: ${response.statusCode} for query "$query"');
      print('🔍 SEARCH RAW BODY: ${response.body}');

      if (currentRequestId != _searchRequestId) {
        return;
      }

      if (response.statusCode == 200) {
        final EstateModel model = EstateModel.fromJson(response.body);
        print('🔍 PARSED estates COUNT: ${model.estates?.length}');
        _searchResults = model.estates ?? [];
      } else {
        _searchResults = [];
        ApiChecker.checkApi(response, showToaster: true);
      }
    } catch (e, stackTrace) {
      print('🔍 SEARCH EXCEPTION: $e');
      print('🔍 SEARCH STACK TRACE:');
      print(stackTrace);
      if (currentRequestId == _searchRequestId) {
        _searchResults = [];
      }
    } finally {
      if (currentRequestId == _searchRequestId) {
        _isSearchingEstates = false;
        update();
      }
    }
  }

  void clearEstateSearch() {
    _searchRequestId++;
    _searchResults = null;
    _lastSearchQuery = '';
    _isSearchingEstates = false;
    update();
  }


  void setReportIndex(String dmType, bool notify) {
    _reportIndex = _reportList.indexOf(dmType);
    if(notify) {
      update();
    }
  }

  void setRestaurantType(String type) {
    _estateType = type;
    update();
  }



  void setCategoryList() {
    _categoryList = [];
    _categoryList?.add(CategoryModel(id: 0, name: 'all'.tr, nameAr: '', slug: '', position: '', statusHome: '', image: '', createdAt: '', updatedAt: ''));
    Get.find<CategoryController>().categoryList?.forEach((category) {
      _categoryList?.add(category);

    });
  }


  void showBottomLoader() {
    _isLoading = true;
    update();
  }


  void setCategoryIndex(int index) {

    _categoryIndex = index;
    getEstateList(1, false, 1);
    update();
    //    estateList.clear();
  }

  void setCategoryPostion(int index) {
    _categoryPostion = index;
    update();
  }


  void setCategoryName(int index) {
    _categoryName = index;
    update();
  }


  int getCategoryIndex() {
    return _categoryIndex;
  }

  int getCategoryPostion() {
    return _categoryPostion;
  }


  int getCategoryName() {
    return _categoryPostion;
  }

  void setFoodOffset(int offset) {
    _foodOffset = offset;
  }


  void showFoodBottomLoader() {
    _foodPaginate = true;
    update();
  }

  // Future<EstateModel?> getEstateDetails(Estate estate) async {
  //   _estate = estate;
  //
  //   //print("--------------------${_estateModel!.estates!.length}");
  //     return _estateModel;
  // }



  // Future<EstateModel> getEstateDetails(Estate estate) async {
  //   if (estate.shortDescription != null) {
  //     _estate = estate;
  //   } else {
  //     _isLoading = true;
  //     _estate = null;
  //     Response response = await estateRepo.getEstateDetails(estate.id.toString());
  //     if (response.statusCode == 200) {
  //       _estate = Estate.fromJson(response.body);
  //     } else {
  //       // ApiChecker.checkApi(response);
  //       ApiChecker.checkApi(response, showToaster: true);
  //     }
  //     _isLoading = false;
  //     update();
  //   }
  //   return _estateModel!;
  // }

  Future<Estate> getEstateDetails(Estate estate) async {
    if (estate.shortDescription != null) {
      _estate = estate;
    } else {
      _isLoading = true;
      _estate = null;

      Response response = await estateRepo.getEstateDetails(estate.id.toString());

      // 🔹 طباعة تشخيصية مؤقتة
      print('📍 DETAILS STATUS: ${response.statusCode}');
      print('📍 DETAILS RAW BODY: ${response.body}');

      if (response.statusCode == 200) {
        _estate = Estate.fromJson(response.body);
        // رابط المشاركة يأتي داخل الرد — نخزّنه فورًا فيصير زرّ المشاركة فوريًا.
        if (response.body is Map) {
          seedEstateShareLink(estate.id ?? 0, response.body['share_link']);
        }
        print('📍 PARSED lat/lng: ${_estate?.latitude} / ${_estate?.longitude}');
      } else {
        ApiChecker.checkApi(response, showToaster: true);
      }

      _isLoading = false;
      update();
    }

    return _estate!;
  }


  void pickImage(bool isLogo, bool isRemove) async {
    if (isRemove) {
      _pickedLogo = null;
      _pickedCover = null;
    } else {
      if (isLogo) {
        _pickedLogo =
        await ImagePicker().pickImage(source: ImageSource.gallery);
      } else {
        _pickedCover =
        await ImagePicker().pickImage(source: ImageSource.gallery);
      }
      update();
    }
  }



  void pickDmImage(bool isLogo, bool isRemove) async {
    if (isRemove) {
      _pickedImage = null;
      _pickedIdentities = [];
    } else {
      if (isLogo) {
        _pickedImage =
        await ImagePicker().pickImage(source: ImageSource.gallery);
      } else {
        XFile? xFile = await ImagePicker().pickImage(
            source: ImageSource.gallery);
        _pickedIdentities.add(xFile!);
      }
      update();
    }
  }


  void pickPlanedImage(bool isLogo, bool isRemove) async {
    if (isRemove) {
      _pickedPlanedImage = null;
      _pickPlaned = [];
    } else {
      if (isLogo) {
        _pickedPlanedImage =
        await ImagePicker().pickImage(source: ImageSource.gallery);
      } else {
        XFile? xFile = await ImagePicker().pickImage(
            source: ImageSource.gallery);
        _pickPlaned.add(xFile!);
      }
      update();
    }
  }

  void removeIdentityImage(int index) {
    _pickedIdentities.removeAt(index);
    update();
  }



  void removePlanedImage(int index) {
    _pickPlaned.removeAt(index);
    update();
  }





  Future<void> addEstate(EstateBody estateBody) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    _isLoading = true;
    update();

    try {
      Response response = await estateRepo.addEstate(estateBody);

      _pickPlaned.clear();

      if (response.statusCode == 200) {
        final String estateIdStr = (response.body?["estate_id"] ?? "0").toString();
        await prefs.setString('estate_id', estateIdStr);

        _isLoading = false;
        _pickPlaned.clear();
        _pickedIdentities.clear();
        _categoryIndex = 0;

        int estateId = int.tryParse(estateIdStr) ?? 0;
        Get.offNamed(RouteHelper.getUploadRoute(estateId));
      } else {
        _logAddEstateError(response, estateBody);

        // رسالة الخادم الحقيقية للمستخدم إن وُجدت
        final String? serverMessage = _serverErrorMessage(response.body);
        if (serverMessage != null && serverMessage.isNotEmpty) {
          showCustomSnackBar(serverMessage);
        } else {
          ApiChecker.checkApi(response, showToaster: true);
        }
      }
    } catch (e, stackTrace) {
      debugPrint('🔴 addEstate exception: $e');
      debugPrint('$stackTrace');
      showCustomSnackBar(e.toString());
    }

    _isLoading = false;
    update();
  }

  /// يطبع كل ما يلزم لمعرفة سبب فشل إضافة العقار.
  void _logAddEstateError(Response response, EstateBody body) {
    debugPrint('════════════ 🔴 addEstate failed ════════════');
    debugPrint('🔴 Status code : ${response.statusCode}');
    debugPrint('🔴 Status text : ${response.statusText}');
    debugPrint('🔴 URL         : ${response.request?.url}');

    // رد الخادم كاملًا، منسّقًا إن كان JSON
    String bodyText;
    try {
      bodyText = const JsonEncoder.withIndent('  ').convert(response.body);
    } catch (_) {
      bodyText = response.bodyString ?? '${response.body}';
    }
    debugPrint('🔴 Response body:');
    _printLong(bodyText);

    // البيانات التي أُرسلت
    try {
      debugPrint('🔴 Sent body:');
      _printLong(const JsonEncoder.withIndent('  ').convert(body.toJson()));
    } catch (_) {}
    debugPrint('═════════════════════════════════════════════');
  }

  /// يستخرج رسالة الخطأ من الأشكال التي يرجعها الخادم:
  /// {message, error} أو {errors: [{code, message}]} أو {errors: {field: [..]}}
  String? _serverErrorMessage(dynamic body) {
    if (body is! Map) return null;
    final errors = body['errors'];
    if (errors is List && errors.isNotEmpty) {
      final first = errors.first;
      if (first is Map && first['message'] != null) return first['message'].toString();
    }
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      return first is List && first.isNotEmpty ? first.first.toString() : first.toString();
    }
    final error = body['error'];
    final message = body['message'];
    if (message != null && error != null) return '$message: $error';
    return (message ?? error)?.toString();
  }

  /// debugPrint يقطع النصوص الطويلة، فنطبعها على أجزاء.
  void _printLong(String text) {
    const int chunk = 800;
    for (int i = 0; i < text.length; i += chunk) {
      debugPrint(text.substring(i, i + chunk > text.length ? text.length : i + chunk));
    }
  }


  Future<void> updatEstate(EstateBody estatetBody) async {
    _isLoading = true;
    //  update();
    // List<MultipartBody> _multiParts = [];
    // _multiParts.add(MultipartBody('image', _pickedImage));
    // for (XFile file in _pickedIdentities) {
    //   _multiParts.add(MultipartBody('identity_image[]', file));
    // }
    //
    // _multiParts.add(MultipartBody('image', _pickedPlanedImage));
    // for (XFile file in _pickPlaned) {
    //   _multiParts.add(MultipartBody('planed_image[]', file));
    // }
    Response response = await estateRepo.updateEstate(estatetBody);
    update();
    if (response.statusCode == 200) {
      Get.offAllNamed(RouteHelper.getProfileRoute());
      showCustomSnackBar('update_successful'.tr, isError: false);


    } else {
      ApiChecker.checkApi(response, showToaster: true);
      //print("error estate---------------------------------------------------${response.body}");
    }
    _isLoading = false;
    update();
  }




  Future<void> deleteEstate(int estateId) async {
    _isLoading = true;
    update();
    Response response = await estateRepo.deleteEstate(estateId);
    if(response.statusCode == 200) {
      Get.back();
      showCustomSnackBar('estate deleted successfully'.tr, isError: false);
      Get.toNamed(RouteHelper.getProfileRoute());

    }else {
      ApiChecker.checkApi(response, showToaster: true);
    }
    _isLoading = false;
    update();
  }


  @override
  void onClose() {}

  void setCurrentIndex(int index, bool notify) {
    _currentIndex = index;
    if (notify) {
      update();
    }
  }


  void addInterestSelection(int index) {
    _advantagesSelectedList?[index] = !_advantagesSelectedList![index];
    update();
  }


  Future<void> getCategoryList(Estate product) async {
    _categoryIds = [];
    //  _subCategoryIds = [];
    _categoryIds.add(0);
    //   _subCategoryIds.add(0);
    _isLoading = true;
    Response response = await estateRepo.getCategoryList();
    if (response.statusCode == 200) {
      _categoryList = [];
      _isLoading = false;
      response.body.forEach((category) => _categoryList?.add(CategoryModel.fromJson(category)));
      for(int index=0; index<_categoryList!.length; index++) {
        _categoryIds.add(_categoryList![index].id ?? 0);
      }
      setCategoryIndex(_categoryIds.indexOf(product.categoryId ?? 0));
      //  await getSubCategoryList(int.parse(product.categoryIds[0].id), product);
    } else {
      ApiChecker.checkApi(response, showToaster: true);
    }
    update();
  }



  Future<void> insertEstate(String title, String description, int estateId ,BuildContext ctx) async {
    _isLoading = true;

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.BASE_URL}/api/v1/estate/create-report'), // Replace with your Laravel API endpoint
        body: {
          'title': title,
          'description': description,
          'estate_id': estateId.toString(),
        },
      );



      if (response.statusCode == 200) {
        _isLoading = false;
        Get.snackbar(
          'Thanks'.tr,
          'operation_accomplished_successfully'.tr,
          backgroundColor: Colors.green, // Customize snackbar color
          colorText: Colors.white, // Customize text color
          duration: Duration(seconds: 3), // Set duration in seconds
          snackPosition: SnackPosition.BOTTOM, // Set snackbar position
          margin: EdgeInsets.all(10), // Set margin around the snackbar
          isDismissible: true, // Allow dismissing the snackbar with a tap// Dismiss direction
        );
        Navigator.pop(ctx);// Show success snackbar
      } else {
        Get.snackbar('Error', 'Error inserting estate'); // Show error snackbar
      }
      // Handle response here

    } catch (error) {
      //print("--------------------------------$error");
    } finally {
      _isLoading = false;
    }
  }


  Map<String, dynamic> licenseData = {};

  void setIsLoading(bool loading) {
    _isLoading = loading;
    update();
  }


  // Future<bool> verifyLicense(String licenseNumber, String advertiserNumber, int type) async {
  //   try {
  //     final response = await estateRepo.verifyLicense(licenseNumber, advertiserNumber, type);
  //
  //     if (response.statusCode == 200) {
  //       //print("📦 Raw API response body:");
  //       ////print(jsonEncode(response.body)); // هذا يطبع كل شيء كـ JSON
  //
  //       if (response.body['success'] == true) {
  //         // طباعة البيانات المتداخلة بشكل منسق
  //         //print("✅ Success: License verified");
  //
  //         // طباعة كل المفاتيح مع القيم
  //         //print("🔍 Full parsed response:");
  //         Map<String, dynamic> fullResponse = response.body;
  //         fullResponse.forEach((key, value) {
  //           //print("------------------------------------------------------------------------------------------$key: ${jsonEncode(value)}");
  //         });
  //
  //         licenseData = response.body['data'];
  //         var licenseBorders = response.body['data2'];
  //
  //         SharedPreferences prefs = await SharedPreferences.getInstance();
  //
  //         // تخزين البيانات
  //         String licenseJson = jsonEncode(licenseData);
  //         await prefs.setString('license_data', licenseJson);
  //
  //         String data2Json = jsonEncode(response.body['data2']);
  //         await prefs.setString('license_data2', data2Json);
  //
  //         String bordersJson = jsonEncode(licenseBorders);
  //         await prefs.setString('license_borders', bordersJson);
  //
  //         // يمكنك أيضًا تخزين data3 إذا أردت:
  //         String data3Json = jsonEncode(response.body['data3']);
  //         await prefs.setString('license_data3', data3Json);
  //
  //         ////print('✅ Stored data2: $data2Json');
  //         ////print('✅ Stored data3: $data3Json');
  //
  //         return true;
  //       } else {
  //         ////print('❌ Error: ${response.body['message']}');
  //         return false;
  //       }
  //     } else {
  //       ////print('❌ API error: ${response.statusCode} - ${response.statusText}');
  //       return false;
  //     }
  //   } catch (e) {
  //     //print('⚠️ Exception: $e');
  //     return false;
  //   }
  // }
  String licenseVerificationMessage = '';

  /// يتحقق من رخصة الإعلان عبر /api/v1/estate/check-license.
  /// يرجع true عند النجاح، وعند الفشل يضع سبب الرفض في licenseVerificationMessage:
  ///   409 إعلان مكرر · 422 رفض الهيئة (رسالتها كما هي) · 502/503 مشكلة في خدمة الهيئة.
  Future<bool> verifyLicense(String licenseNumber, String advertiserNumber, int type) async {
    licenseVerificationMessage = '';
    try {
      final Response response = await estateRepo.verifyLicense(licenseNumber, advertiserNumber, type);
      final dynamic body = response.body;
      final Map<String, dynamic> json =
      body is Map ? Map<String, dynamic>.from(body) : <String, dynamic>{};
      final String serverMessage = (json['message'] ?? '').toString().trim();

      if (response.statusCode == 200 && json['success'] == true) {
        licenseData = json['data'] is Map ? Map<String, dynamic>.from(json['data']) : {};

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('license_data', jsonEncode(licenseData));
        await prefs.setString('license_data2', jsonEncode(json['data2']));
        await prefs.setString('license_borders', jsonEncode(json['data2']));
        await prefs.setString('license_data3', jsonEncode(json['data3']));

        licenseVerificationMessage =
        serverMessage.isNotEmpty ? serverMessage : 'تم التحقق من الترخيص بنجاح';
        return true;
      }

      switch (response.statusCode) {
        case 409: // إعلان مكرر
          licenseVerificationMessage =
          serverMessage.isNotEmpty ? serverMessage : 'الإعلان موجود مسبقاً برقم الترخيص هذا.';
          break;
        case 401: // انتهت الجلسة
          ApiChecker.checkApi(response, showToaster: false);
          licenseVerificationMessage = 'انتهت الجلسة، سجّل الدخول مرة أخرى.';
          break;
        case 502:
        case 503:
          licenseVerificationMessage = serverMessage.isNotEmpty
              ? serverMessage
              : 'تعذّر الاتصال بخدمة الهيئة العامة للعقار. حاول بعد قليل.';
          break;
        default: // 400/422 رفض الهيئة، أو أي خطأ آخر
          licenseVerificationMessage =
          serverMessage.isNotEmpty ? serverMessage : 'رقم الترخيص غير صالح أو لا يطابق رقم المعلن.';
      }
      debugPrint('🔴 verifyLicense [${response.statusCode}]: $licenseVerificationMessage');
      return false;
    } catch (e) {
      debugPrint('🔴 verifyLicense exception: $e');
      licenseVerificationMessage = 'تعذّر التحقق من الرخصة، تحقق من الاتصال وحاول مرة أخرى.';
      return false;
    }
  }

  Future<bool> validateAdvertisement({
    required String adLicenseNumber,
    required String advertiserId,
    required String idType,
  }) async {

    try {

      final response = await http.post(
        Uri.parse(
          '${AppConstants.BASE_URL}/api/v1/banners/advertisement/validate',
        ),

        body: {
          'adLicenseNumber': adLicenseNumber,
          'advertiserId': advertiserId,
          'idType': idType,
        },
      );

      final body = jsonDecode(response.body);

      print("STATUS CODE: ${response.statusCode}");
      print("FULL RESPONSE: $body");

      if (response.statusCode == 200 &&
          body['success'] == true) {

        print("✅ الترخيص صالح");

        return true;

      } else {

        print("❌ الترخيص غير صالح");
        print("MESSAGE: ${body['message']}");

        return false;
      }

    } catch (e) {

      print("ERROR: $e");

      return false;
    }
  }


// void addToWishList(Estate restaurant, bool isRestaurant) async {
//   Response response = await wishListRepo.addWishList( restaurant.id, isRestaurant);
//   if (response.statusCode == 200) {
//     _wishRestIdList.add(restaurant.id);
//     _wishRestList.add(restaurant);
//
//     showCustomSnackBar(response.body['message'], isError: false);
//   } else {
//     ApiChecker.checkApi(response, showToaster: true);
//   }
//   update();
// }

}