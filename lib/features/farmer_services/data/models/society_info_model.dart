import 'package:equatable/equatable.dart';
import 'package:wua_mobile/core/utils/json_parse_utils.dart';

/// Maps `SocietyDTO` from `/api/societies/{id}`.
class SocietyInfoModel extends Equatable {
  const SocietyInfoModel({
    required this.id,
    required this.name,
    this.registrationNo,
    this.village,
    this.address,
    this.pincode,
    this.email,
    this.mobile,
    this.status,
  });

  factory SocietyInfoModel.fromJson(Map<String, dynamic> json) {
    return SocietyInfoModel(
      id: JsonParseUtils.parseInt(json['id']),
      name: JsonParseUtils.parseString(
        json['sName'] ?? json['name'],
        defaultValue: 'WUA Society',
      ),
      registrationNo: JsonParseUtils.parseStringOrNull(json['sRegistrationNo']),
      village: JsonParseUtils.parseStringOrNull(json['sVillage']),
      address: JsonParseUtils.parseStringOrNull(json['sAddress']),
      pincode: JsonParseUtils.parseStringOrNull(json['sPincode']),
      email: JsonParseUtils.parseStringOrNull(json['sEmail']),
      mobile: JsonParseUtils.parseStringOrNull(json['sMobile']),
      status: JsonParseUtils.parseStringOrNull(json['sStatus']),
    );
  }

  final int id;
  final String name;
  final String? registrationNo;
  final String? village;
  final String? address;
  final String? pincode;
  final String? email;
  final String? mobile;
  final String? status;

  @override
  List<Object?> get props => [
    id,
    name,
    registrationNo,
    village,
    address,
    pincode,
    email,
    mobile,
    status,
  ];
}

/// Maps `SocietyEXEBodyDTO` from `/api/society-exe-bodies`.
class ExecutiveMemberModel extends Equatable {
  const ExecutiveMemberModel({
    required this.id,
    required this.name,
    this.designation,
    this.mobile,
    this.email,
    this.village,
    this.status,
  });

  factory ExecutiveMemberModel.fromJson(Map<String, dynamic> json) {
    return ExecutiveMemberModel(
      id: JsonParseUtils.parseInt(json['id']),
      name: JsonParseUtils.parseString(
        json['sName'] ?? json['name'],
        defaultValue: 'Member',
      ),
      designation: JsonParseUtils.parseStringOrNull(
        json['designation'] ?? json['sDesignation'],
      ),
      mobile: JsonParseUtils.parseStringOrNull(json['sMobile']),
      email: JsonParseUtils.parseStringOrNull(json['sEmail']),
      village: JsonParseUtils.parseStringOrNull(json['sVillage']),
      status: JsonParseUtils.parseStringOrNull(json['sStatus']),
    );
  }

  final int id;
  final String name;
  final String? designation;
  final String? mobile;
  final String? email;
  final String? village;
  final String? status;

  @override
  List<Object?> get props => [
    id,
    name,
    designation,
    mobile,
    email,
    village,
    status,
  ];
}

/// Maps `BankDetailsDTO` from `/api/bank-details`.
class BankAccountModel extends Equatable {
  const BankAccountModel({
    required this.id,
    required this.bankName,
    this.branchName,
    this.ifscCode,
    this.accountNo,
    this.status,
  });

  factory BankAccountModel.fromJson(Map<String, dynamic> json) {
    return BankAccountModel(
      id: JsonParseUtils.parseInt(json['id']),
      bankName: JsonParseUtils.parseString(
        json['name'],
        defaultValue: 'Bank Account',
      ),
      branchName: JsonParseUtils.parseStringOrNull(json['branchName']),
      ifscCode: JsonParseUtils.parseStringOrNull(json['ifscCode']),
      accountNo: JsonParseUtils.parseStringOrNull(json['accountNo']),
      status: JsonParseUtils.parseStringOrNull(json['status']),
    );
  }

  final int id;
  final String bankName;
  final String? branchName;
  final String? ifscCode;
  final String? accountNo;
  final String? status;

  @override
  List<Object?> get props => [
    id,
    bankName,
    branchName,
    ifscCode,
    accountNo,
    status,
  ];
}
