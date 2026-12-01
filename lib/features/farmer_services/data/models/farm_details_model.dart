import 'package:equatable/equatable.dart';
import 'package:wua_mobile/core/utils/json_parse_utils.dart';

/// Maps `FarmDetailsDTO` from `/api/farm-details`.
class FarmDetailsModel extends Equatable {
  const FarmDetailsModel({
    required this.id,
    this.village,
    this.surveyNo,
    this.area = 0.0,
    this.source,
    this.rateType,
    this.motor,
    this.status,
    this.societyId,
    this.memberId,
  });

  factory FarmDetailsModel.fromJson(Map<String, dynamic> json) {
    return FarmDetailsModel(
      id: JsonParseUtils.parseInt(json['id']),
      village: JsonParseUtils.parseStringOrNull(json['village']),
      surveyNo: JsonParseUtils.parseStringOrNull(json['surveyNo']),
      area: JsonParseUtils.parseDouble(json['area']),
      source: JsonParseUtils.parseStringOrNull(json['source']),
      rateType: JsonParseUtils.parseStringOrNull(json['rateType']),
      motor: JsonParseUtils.parseIntOrNull(json['motor']),
      status: JsonParseUtils.parseStringOrNull(json['status']),
      societyId: JsonParseUtils.parseIntOrNull(json['societyId']),
      memberId: JsonParseUtils.parseIntOrNull(json['memberId']),
    );
  }

  final int id;
  final String? village;
  final String? surveyNo;
  final double area;
  final String? source;
  final String? rateType;
  final int? motor;
  final String? status;
  final int? societyId;
  final int? memberId;

  @override
  List<Object?> get props => [
    id,
    village,
    surveyNo,
    area,
    source,
    rateType,
    motor,
    status,
    societyId,
    memberId,
  ];
}

/// Maps `FamilyDetailsDTO` from `/api/family-details`.
class FamilyMemberModel extends Equatable {
  const FamilyMemberModel({
    required this.id,
    required this.name,
    this.relation,
    this.age,
    this.status,
  });

  factory FamilyMemberModel.fromJson(Map<String, dynamic> json) {
    return FamilyMemberModel(
      id: JsonParseUtils.parseInt(json['id']),
      name: JsonParseUtils.parseString(json['name'], defaultValue: 'Member'),
      relation: JsonParseUtils.parseStringOrNull(json['relation']),
      age: JsonParseUtils.parseIntOrNull(json['age']),
      status: JsonParseUtils.parseStringOrNull(json['status']),
    );
  }

  final int id;
  final String name;
  final String? relation;
  final int? age;
  final String? status;

  @override
  List<Object?> get props => [id, name, relation, age, status];
}

/// Maps `SocietyFarmerDTO` from `/api/society-farmers/{id}`.
class SocietyFarmerProfileModel extends Equatable {
  const SocietyFarmerProfileModel({
    required this.id,
    required this.name,
    this.societyId,
    this.registrationNo,
    this.surveyNo,
    this.village,
    this.address,
    this.mobile,
    this.email,
    this.farmArea = 0.0,
    this.typeOfCrop,
    this.irrigationMethod,
    this.waterSource,
    this.avgWaterUsage = 0.0,
    this.totalDepositAmt = 0.0,
    this.totalBalance = 0.0,
    this.farmerReceivableAc,
    this.bankName,
    this.accountNo,
    this.branchName,
    this.ifscCode,
  });

  factory SocietyFarmerProfileModel.fromJson(Map<String, dynamic> json) {
    return SocietyFarmerProfileModel(
      id: JsonParseUtils.parseInt(json['id']),
      name: JsonParseUtils.parseString(
        json['sName'] ?? json['name'],
        defaultValue: 'Farmer',
      ),
      societyId: JsonParseUtils.parseIntOrNull(json['iSocietyId']),
      registrationNo: JsonParseUtils.parseStringOrNull(json['sRegistrationNo']),
      surveyNo: JsonParseUtils.parseStringOrNull(json['sSurveyNo']),
      village: JsonParseUtils.parseStringOrNull(json['sVillage']),
      address: JsonParseUtils.parseStringOrNull(json['sAddress']),
      mobile: JsonParseUtils.parseStringOrNull(json['sMobile']),
      email: JsonParseUtils.parseStringOrNull(json['sEmail']),
      farmArea: JsonParseUtils.parseDouble(json['nFarmArea']),
      typeOfCrop: JsonParseUtils.parseStringOrNull(json['sTypeOfCrop']),
      irrigationMethod: JsonParseUtils.parseStringOrNull(
        json['sIrrigationMethod'],
      ),
      waterSource: JsonParseUtils.parseStringOrNull(json['sWaterSource']),
      avgWaterUsage: JsonParseUtils.parseDouble(json['nAvgWaterUsage']),
      totalDepositAmt: JsonParseUtils.parseDouble(json['nTotalDepositAmt']),
      totalBalance: JsonParseUtils.parseDouble(json['nTotalBalance']),
      farmerReceivableAc: () {
        final ac = JsonParseUtils.parseIntOrNull(json['iFarmerReceivableAc']);
        return (ac != null && ac > 0) ? ac : null;
      }(),
      bankName: JsonParseUtils.parseStringOrNull(json['bankName']),
      accountNo: JsonParseUtils.parseStringOrNull(json['accountNo']),
      branchName: JsonParseUtils.parseStringOrNull(json['branchName']),
      ifscCode: JsonParseUtils.parseStringOrNull(json['ifscCode']),
    );
  }

  final int id;
  final String name;
  final int? societyId;
  final String? registrationNo;
  final String? surveyNo;
  final String? village;
  final String? address;
  final String? mobile;
  final String? email;
  final double farmArea;
  final String? typeOfCrop;
  final String? irrigationMethod;
  final String? waterSource;
  final double avgWaterUsage;
  final double totalDepositAmt;
  final double totalBalance;
  final int? farmerReceivableAc;
  final String? bankName;
  final String? accountNo;
  final String? branchName;
  final String? ifscCode;

  @override
  List<Object?> get props => [
    id,
    name,
    societyId,
    registrationNo,
    surveyNo,
    village,
    address,
    mobile,
    email,
    farmArea,
    typeOfCrop,
    irrigationMethod,
    waterSource,
    avgWaterUsage,
    totalDepositAmt,
    totalBalance,
    farmerReceivableAc,
    bankName,
    accountNo,
    branchName,
    ifscCode,
  ];
}
