import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:wua_mobile/core/errors/exceptions.dart';
import 'package:wua_mobile/core/logger/app_logger.dart';
import 'package:wua_mobile/core/network/api_client.dart';
import 'package:wua_mobile/core/network/api_endpoints.dart';
import 'package:wua_mobile/features/farmer_services/data/models/farm_details_model.dart';
import 'package:wua_mobile/features/farmer_services/data/models/farmer_document_model.dart';
import 'package:wua_mobile/features/farmer_services/data/models/society_info_model.dart';
import 'package:wua_mobile/features/farmer_services/data/models/water_rate_model.dart';

/// Remote data source for farmer farm/family, society directory, water rates,
/// documents, and PDF report downloads.
abstract class FarmerServicesRemoteDataSource {
  Future<SocietyFarmerProfileModel?> getFarmerProfile(int memberId);
  Future<List<FarmDetailsModel>> getFarmDetails(int memberId);
  Future<List<FamilyMemberModel>> getFamilyDetails(int memberId);

  Future<SocietyInfoModel?> getSociety(int societyId);
  Future<List<ExecutiveMemberModel>> getExecutiveBody(int societyId);
  Future<List<BankAccountModel>> getSocietyBankDetails(int societyId);

  Future<List<WaterRateModel>> getWaterRates({
    required int societyId,
    String? fiscalYear,
  });
  Future<List<SeasonMasterModel>> getSeasons(int societyId);

  Future<List<FarmerDocumentModel>> getDocuments({
    int? refTableId,
    int? societyId,
  });
  Future<Uint8List> downloadDocumentBytes(String fileUuid);
  Future<FarmerDocumentModel> uploadDocument({
    required String filePath,
    required String fileName,
    required String docType,
    required int refTableId,
    required int societyId,
    String? description,
  });

  Future<Uint8List> downloadReportPdf({
    required String name,
    required int societyId,
    required String fiscalYear,
    int? accountId,
  });
}

class FarmerServicesRemoteDataSourceImpl
    implements FarmerServicesRemoteDataSource {
  FarmerServicesRemoteDataSourceImpl({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<SocietyFarmerProfileModel?> getFarmerProfile(int memberId) async {
    try {
      final res = await apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.societyFarmer(memberId),
      );
      if (res.statusCode == 200 && res.data != null) {
        return SocietyFarmerProfileModel.fromJson(res.data!);
      }
      return null;
    } catch (e) {
      AppLogger.warning('Unable to fetch society farmer $memberId: $e');
      return null;
    }
  }

  @override
  Future<List<FarmDetailsModel>> getFarmDetails(int memberId) async {
    final res = await apiClient.get<dynamic>(
      ApiEndpoints.farmDetails(memberId: memberId),
    );
    return ApiClient.extractListData(
      res.data,
    ).map(FarmDetailsModel.fromJson).toList();
  }

  @override
  Future<List<FamilyMemberModel>> getFamilyDetails(int memberId) async {
    try {
      final res = await apiClient.get<dynamic>(
        ApiEndpoints.familyDetails(memberId: memberId),
      );
      return ApiClient.extractListData(
        res.data,
      ).map(FamilyMemberModel.fromJson).toList();
    } on UnauthorizedException catch (e) {
      AppLogger.warning('Family details restricted for member $memberId: $e');
      return const [];
    }
  }

  @override
  Future<SocietyInfoModel?> getSociety(int societyId) async {
    try {
      final res = await apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.society(societyId),
      );
      if (res.statusCode == 200 && res.data != null) {
        return SocietyInfoModel.fromJson(res.data!);
      }
      return null;
    } catch (e) {
      AppLogger.warning('Unable to fetch society $societyId: $e');
      return null;
    }
  }

  @override
  Future<List<ExecutiveMemberModel>> getExecutiveBody(int societyId) async {
    try {
      final res = await apiClient.get<dynamic>(
        ApiEndpoints.societyExecutiveBody(societyId: societyId),
      );
      return ApiClient.extractListData(
        res.data,
      ).map(ExecutiveMemberModel.fromJson).toList();
    } on UnauthorizedException catch (e) {
      AppLogger.warning('Executive body restricted for society $societyId: $e');
      return const [];
    }
  }

  @override
  Future<List<BankAccountModel>> getSocietyBankDetails(int societyId) async {
    try {
      final res = await apiClient.get<dynamic>(
        ApiEndpoints.societyBankDetails(societyId: societyId),
      );
      return ApiClient.extractListData(
        res.data,
      ).map(BankAccountModel.fromJson).toList();
    } on UnauthorizedException catch (e) {
      AppLogger.warning('Bank details restricted for society $societyId: $e');
      return const [];
    }
  }

  @override
  Future<List<WaterRateModel>> getWaterRates({
    required int societyId,
    String? fiscalYear,
  }) async {
    final res = await apiClient.get<dynamic>(
      ApiEndpoints.rateMasters(societyId: societyId, fiscalYear: fiscalYear),
    );
    return ApiClient.extractListData(
      res.data,
    ).map(WaterRateModel.fromJson).toList();
  }

  @override
  Future<List<SeasonMasterModel>> getSeasons(int societyId) async {
    final res = await apiClient.get<dynamic>(
      ApiEndpoints.seasonMasters(societyId: societyId),
    );
    return ApiClient.extractListData(
      res.data,
    ).map(SeasonMasterModel.fromJson).toList();
  }

  @override
  Future<List<FarmerDocumentModel>> getDocuments({
    int? refTableId,
    int? societyId,
  }) async {
    final res = await apiClient.get<dynamic>(
      ApiEndpoints.documents(refTableId: refTableId, societyId: societyId),
    );
    return ApiClient.extractListData(
      res.data,
    ).map(FarmerDocumentModel.fromJson).toList();
  }

  @override
  Future<Uint8List> downloadDocumentBytes(String fileUuid) async {
    final res = await apiClient.get<List<int>>(
      ApiEndpoints.downloadDocumentByUuid(fileUuid),
      options: Options(responseType: ResponseType.bytes),
    );
    if (res.statusCode == 200 && res.data != null && res.data!.isNotEmpty) {
      return Uint8List.fromList(res.data!);
    }
    throw const ServerException(message: 'Unable to download document file.');
  }

  @override
  Future<FarmerDocumentModel> uploadDocument({
    required String filePath,
    required String fileName,
    required String docType,
    required int refTableId,
    required int societyId,
    String? description,
  }) async {
    final metadata = jsonEncode({
      'docType': docType,
      'refTable': 'society_farmer',
      'refTableId': refTableId,
      'societyId': societyId,
      if (description != null && description.isNotEmpty)
        'description': description,
    });

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
      'fileMetadata': metadata,
    });

    final res = await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.uploadDocument,
      data: formData,
    );
    if ((res.statusCode == 200 || res.statusCode == 201) && res.data != null) {
      return FarmerDocumentModel.fromJson(res.data!);
    }
    throw const ServerException(message: 'Document upload failed.');
  }

  @override
  Future<Uint8List> downloadReportPdf({
    required String name,
    required int societyId,
    required String fiscalYear,
    int? accountId,
  }) async {
    final path = accountId != null
        ? ApiEndpoints.downloadReportByLedger(
            name: name,
            societyId: societyId,
            fiscalYear: fiscalYear,
            accountId: accountId,
          )
        : ApiEndpoints.downloadReportByName(
            name: name,
            societyId: societyId,
            fiscalYear: fiscalYear,
          );

    final res = await apiClient.get<List<int>>(
      path,
      options: Options(responseType: ResponseType.bytes),
    );
    if (res.statusCode == 200 && res.data != null && res.data!.isNotEmpty) {
      return Uint8List.fromList(res.data!);
    }
    throw const ServerException(
      message: 'Official PDF report is not available right now.',
    );
  }
}
