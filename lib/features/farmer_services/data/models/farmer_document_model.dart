import 'package:equatable/equatable.dart';
import 'package:wua_mobile/core/utils/json_parse_utils.dart';

/// Maps `DocumentDTO` from `/api/documents`.
class FarmerDocumentModel extends Equatable {
  const FarmerDocumentModel({
    required this.id,
    required this.fileName,
    this.docType,
    this.description,
    this.docStatus,
    this.contentType,
    this.fileUuid,
    this.fiscalYear,
    this.remarks,
    this.expiryDate,
  });

  factory FarmerDocumentModel.fromJson(Map<String, dynamic> json) {
    return FarmerDocumentModel(
      id: JsonParseUtils.parseInt(json['id']),
      fileName: JsonParseUtils.parseString(
        json['fileName'] ?? json['docType'],
        defaultValue: 'Document',
      ),
      docType: JsonParseUtils.parseStringOrNull(json['docType']),
      description: JsonParseUtils.parseStringOrNull(json['description']),
      docStatus: JsonParseUtils.parseStringOrNull(
        json['docStatus'] ?? json['status'],
      ),
      contentType: JsonParseUtils.parseStringOrNull(json['contentType']),
      fileUuid: JsonParseUtils.parseStringOrNull(json['fileUuid']),
      fiscalYear: JsonParseUtils.parseStringOrNull(json['fiscalYear']),
      remarks: JsonParseUtils.parseStringOrNull(json['remarks']),
      expiryDate: json['expiryDate'] != null
          ? DateTime.tryParse(json['expiryDate'].toString())
          : null,
    );
  }

  final int id;
  final String fileName;
  final String? docType;
  final String? description;
  final String? docStatus;
  final String? contentType;
  final String? fileUuid;
  final String? fiscalYear;
  final String? remarks;
  final DateTime? expiryDate;

  @override
  List<Object?> get props => [
    id,
    fileName,
    docType,
    description,
    docStatus,
    contentType,
    fileUuid,
    fiscalYear,
    remarks,
    expiryDate,
  ];
}
