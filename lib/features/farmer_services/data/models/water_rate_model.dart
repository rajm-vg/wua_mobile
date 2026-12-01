import 'package:equatable/equatable.dart';
import 'package:wua_mobile/core/utils/json_parse_utils.dart';

/// Maps `RateMasterDTO` from `/api/rate-masters`.
class WaterRateModel extends Equatable {
  const WaterRateModel({
    required this.id,
    this.fiscalYear,
    this.season,
    this.rotation,
    this.crop,
    this.rate = 0.0,
    this.unit,
    this.remarks,
    this.status,
  });

  factory WaterRateModel.fromJson(Map<String, dynamic> json) {
    return WaterRateModel(
      id: JsonParseUtils.parseInt(json['id']),
      fiscalYear: JsonParseUtils.parseStringOrNull(json['sFiscalYear']),
      season: JsonParseUtils.parseStringOrNull(json['sSeason']),
      rotation: JsonParseUtils.parseStringOrNull(json['sRotation']),
      crop: JsonParseUtils.parseStringOrNull(json['sCrop']),
      rate: JsonParseUtils.parseDouble(json['nRate']),
      unit: JsonParseUtils.parseStringOrNull(json['sUnit']),
      remarks: JsonParseUtils.parseStringOrNull(json['sRemarks']),
      status: JsonParseUtils.parseStringOrNull(json['sStatus']),
    );
  }

  final int id;
  final String? fiscalYear;
  final String? season;
  final String? rotation;
  final String? crop;
  final double rate;
  final String? unit;
  final String? remarks;
  final String? status;

  @override
  List<Object?> get props => [
    id,
    fiscalYear,
    season,
    rotation,
    crop,
    rate,
    unit,
    remarks,
    status,
  ];
}

/// Maps `SeasonMasterDTO` from `/api/season-masters`.
class SeasonMasterModel extends Equatable {
  const SeasonMasterModel({
    required this.id,
    required this.season,
    this.startDate,
    this.endDate,
    this.billGenerationDate,
    this.billDueDate,
    this.status,
  });

  factory SeasonMasterModel.fromJson(Map<String, dynamic> json) {
    return SeasonMasterModel(
      id: JsonParseUtils.parseInt(json['id']),
      season: JsonParseUtils.parseString(
        json['sSeason'],
        defaultValue: 'Season',
      ),
      startDate: _parseDate(json['dSeasonStartDate']),
      endDate: _parseDate(json['dSeasonEndDate']),
      billGenerationDate: _parseDate(json['dBillGenerationDate']),
      billDueDate: _parseDate(json['dBillDueDate']),
      status: JsonParseUtils.parseStringOrNull(json['sStatus']),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  final int id;
  final String season;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? billGenerationDate;
  final DateTime? billDueDate;
  final String? status;

  @override
  List<Object?> get props => [
    id,
    season,
    startDate,
    endDate,
    billGenerationDate,
    billDueDate,
    status,
  ];
}
