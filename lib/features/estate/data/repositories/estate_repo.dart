import 'package:abaad_flutter/core/api/api_client.dart';
import 'package:abaad_flutter/features/estate/data/bodies/estate_body.dart';
import 'package:abaad_flutter/shared/utils/app_constants.dart';
import 'package:get/get_connect/http/src/response/response.dart';

class EstateRepo {
  final ApiClient apiClient;
  EstateRepo({ required this.apiClient});

  Future<Response>  getEstateList(int offset, String filterBy,int userId,categoryId) async {
    return await apiClient.getData('${AppConstants.CATEGORY_ESTATEURI}/all?category_id=$categoryId&offset=$offset&user_id=$userId');
  }


  Future<Response> getLatestEstateList(String type) async {
    return await apiClient.getData('${AppConstants.CATEGORY_ESTATEURI}?type=$type');
  }

  /// بحث شامل عن العقارات بالاسم — يستخدم نقطة النهاية:
  /// GET /api/v1/estate/search?name=<query>
  Future<Response> searchEstates(String name) async {
    return await apiClient.getData(
      '/api/v1/estate/search?name=${Uri.encodeQueryComponent(name)}',
    );
  }


  Future<Response> getCategorisEstateList( int offset, int categoryID, String type) async {
    return await apiClient.getData(
      '${AppConstants.CATEGORY_ESTATEURI}/all?category_id=$categoryID&offset=$offset&limit=10&type=$type',
    );
  }


  Future<Response> getEstateDetails(String estateID) async {
    return await apiClient.getData('${AppConstants.ESTATE_DETAILS_URI}$estateID');
  }

  /// رابط مشاركة العقار (رابط ChottuLink قصير، بلا إحالة/مكافأة).
  /// GET /api/v1/estate/{id}/share-link
  Future<Response> getShareLink(int estateID) async {
    return await apiClient
        .getData('${AppConstants.ESTATE_SHARE_LINK_URI}$estateID/share-link');
  }


  // Future<Response> createEstate(EstateBody estate,List<MultipartBody> multiParts) async {
  //   List<MultipartBody> multipartBody;
  //   Map<String, String> body = {};
  //   body.addAll(<String, String>{
  //     'address': estate.address ?? "",
  //     'property': estate.property ?? "",
  //     'space': estate.space ?? "",
  //     'category_id': estate.categoryId ?? "",
  //     'price': estate.price ?? "",
  //     'long_description':estate.longDescription ?? "",
  //     'national_address':estate.nationalAddress ?? "",
  //     "zone_id":estate.zoneId ?? "",
  //     "districts":estate.districts ?? "",
  //     "network_type":estate.networkType ?? "",
  //     "latitude":estate.latitude ?? "",
  //     "longitude":estate.longitude ?? "",
  //     "short_description":estate.shortDescription ?? "",
  //     "ownership_type":estate.ownershipType ?? "",
  //     "user_id":estate.user_id ?? "",
  //     'price_negotiation':estate.priceNegotiation ?? "",
  //     "facilities":estate.facilities ?? "",
  //     "city":estate.city ?? "",
  //     "other_advantages":estate.otherAdvantages ?? "",
  //     "interface":estate.interface ?? "",
  //     "street_space":estate.streetSpace ?? "",
  //     "build_space":estate.buildSpace ?? "",
  //     "document_number":estate.documentNumber ?? "",
  //     "ad_number":estate.adNumber ?? "",
  //     "feature":estate.feature ?? "",
  //     "ar_path":estate.arPath ?? "",
  //     "age_estate":estate.ageEstate ?? "",
  //     "estate_type":estate.estate_type ?? "",
  //     "authorization_number":estate.authorization_number ?? "",
  //
  //     "license_number": estate.licenseNumber ?? "",
  //     "advertiser_number": estate.advertiserNumber ?? "",
  //     "id_type": estate.idType ?? "",
  //
  //
  //
  //   });
  //   return apiClient.postMultipartData(AppConstants.CREATE_ESATE_URI, body,multiParts);
  //   // return apiClient.postMultipartData(AppConstants.CREATE_ESATE_URI, _body,multiParts);
  // }




  Future<Response> updateEstate(EstateBody estate) async {
    Map<String, String> body = {};
    body.addAll(<String, String>{
      'id': estate.id ?? "",
      'address': estate.address ?? "",
      'property': estate.property ?? "",
      'space': estate.space ?? "",
      'category_id': estate.categoryId ?? "",
      'price': estate.price ?? "",
      'long_description':estate.longDescription ?? "",
      'national_address':estate.nationalAddress ?? "",
      "zone_id":estate.zoneId ?? "",
      "districts":estate.districts ?? "",
      "network_type":estate.networkType ?? "",
      "latitude":estate.latitude ?? "",
      "longitude":estate.longitude ?? "",
      "short_description":estate.shortDescription ?? "",
      "ownership_type":estate.ownershipType ?? "",
      "user_id":estate.user_id ?? "",
      'price_negotiation':estate.priceNegotiation ?? "",
      "facilities":estate.facilities ?? "",
      "city":estate.city ?? "",
      "other_advantages":estate.otherAdvantages ?? "",
      "interface":estate.interface ?? "",
      "street_space":estate.streetSpace ?? "",
      "build_space":estate.buildSpace ?? "",
      "document_number":estate.documentNumber ?? "",
      "ad_number":estate.adNumber ?? "",
      "ar_path":estate.arPath ?? "",
      "age_estate":estate.ageEstate ?? "",
      "estate_type":estate.estate_type ?? "",
      "authorization_number":estate.authorization_number  ?? ""



    });

    return apiClient.postData(AppConstants.UPDATE_ESATE_URI, body);
  }



  Future<Response> addEstate(EstateBody estate) async {

    Map<String, String> body = {};
    body.addAll(<String, String>{
      'id':estate.id ?? "",
      'address': estate.address ?? "",
      'property': estate.property ?? "",
      'space': estate.space ?? "",
      'category_id': estate.categoryId ?? "",
      'price': estate.price ?? "" ,
      'long_description':estate.longDescription ?? "" ,
      'national_address':estate.nationalAddress ?? "" ,
      "zone_id":estate.zoneId ?? "" ,
      "districts":estate.districts ?? "" ,
      "network_type":estate.networkType ?? "" ,
      "latitude":estate.latitude ?? "" ,
      "longitude":estate.longitude ?? "" ,
      "short_description":estate.shortDescription ?? "" ,
      "ownership_type":estate.ownershipType ?? "" ,
      "user_id":estate.user_id ?? "" ,
      'price_negotiation':estate.priceNegotiation ?? "" ,
      "facilities":estate.facilities ?? "" ,
      "city":estate.city ?? "" ,
      "other_advantages":estate.otherAdvantages ?? "" ,
      "interface":estate.interface ?? "" ,
      "street_space":estate.streetSpace ?? "" ,
      "build_space":estate.buildSpace ?? "" ,
      "document_number":estate.documentNumber ?? "" ,
      "ad_number":estate.adNumber ?? "" ,
      "ar_path":estate.arPath ?? "" ,
      "age_estate":estate.ageEstate ?? "" ,
      "estate_type":estate.estate_type ?? "" ,
      "authorization_number":estate.authorization_number  ?? ""
,

       // ✅ الحقول الجديدة
      "property_face": estate.propertyFace ?? "" ,
      "deed_number": estate.deedNumber ?? "" ,
      "category_name": estate.categoryName ?? "" ,
      "total_price": estate.totalPrice ?? "" ,
      "advertisement_type": estate.advertisementType ?? "" ,
      "postal_code": estate.postalCode ?? "" ,
      "plan_number": estate.planNumber ?? "" ,
      "north_limit": estate.northLimit ?? "" ,
      "east_limit": estate.eastLimit ?? "" ,
      "west_limit": estate.westLimit ?? "" ,
      "south_limit": estate.southLimit ?? "" ,


      "license_number": estate.licenseNumber ?? "" ,
      "advertiser_number": estate.advertiserNumber ?? "" ,
      "idType": estate.idType ?? "" ,







// حقول الخصم بالأسماء التي يتوقعها Laravel
      "discount_percent": estate.discountPercent?.toString() ?? "",
      "price_after_discount": estate.priceAfterDiscount?.toString() ?? "",





    });

    return await apiClient.postData(AppConstants.CREATE_ESATE_URI, body);
   //return apiClient.postMultipartData(AppConstants.CREATE_ESATE_URI, body,null);

  }





  Future<Response> Report( estate) async {
    Map<String, String> body = {};
    body.addAll(<String, String>{
      'id':estate.id,
      'address': estate.address,
      'property': estate.property,
      'space': estate.space,
      'category_id': estate.categoryId,
      'price': estate.price,
      'long_description':estate.longDescription,
      'national_address':estate.nationalAddress,
      "zone_id":estate.zoneId,
      "districts":estate.districts,
      "network_type":estate.networkType,
      "latitude":estate.latitude,
      "longitude":estate.longitude,
      "short_description":estate.shortDescription,
      "ownership_type":estate.ownershipType,
      "user_id":estate.user_id,
      'price_negotiation':estate.priceNegotiation,
      "facilities":estate.facilities,
      "city":estate.city,
      "other_advantages":estate.otherAdvantages,
      "interface":estate.interface,
      "street_space":estate.streetSpace,
      "build_space":estate.buildSpace,
      "document_number":estate.documentNumber,
      "ad_number":estate.adNumber



    });

    return apiClient.postData(AppConstants.UPDATE_ESATE_URI, body,);
  }

  Future<Response> getZoneList() async {
    return await apiClient.getData(AppConstants.ZONE_ALL);
  }




  Future<Response> deleteEstate(int id) async {
    return await apiClient.deleteData('${AppConstants.DELETE_ESTATE_URI}?id=$id');
  }
  Future<Response> getCategoryList() async {
    return await apiClient.getData(AppConstants.CATEGORIES);
  }




  Future<Response> verifyLicense(String licenseNumber,String advertiserId,int entityType) async {

    print("type----------$entityType");
    return await apiClient.postData(AppConstants.verifyLicense,
      {
        'adLicenseNumber': licenseNumber,
        'advertiserId': advertiserId,
        'entityType': entityType

      }, // البيانات المرسلة
    );
  }





  Future<Response> addWishList(int id, bool isRestaurant) async {
    return await apiClient.postData('${AppConstants.ADD_WISH_LIST_URI}estate_id=$id', null);
  }

  Future<Response> verify(
      String adLicenseNumber,
      String advertiserId,
      int idType,
      ) async {
    return await apiClient.postData(
      '/api/v1/banners/advertisement/validate',
      {
        'adLicenseNumber': adLicenseNumber,
        'advertiserId': advertiserId,
        'idType': idType,
      },
    );
  }




}