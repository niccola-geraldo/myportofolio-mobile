import 'package:json_annotation/json_annotation.dart';

part 'education.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake, checked: true)
class Education {
  const Education({
    this.id,
    required this.institution,
    required this.degree,
    required this.major,
    required this.description,
    required this.startYear,
    this.endYear,
    this.gpa,
    this.degreeDisplay = '',
    this.isOngoing = false,
    this.starCount = 0,
    this.isStarred = false,
  });

  factory Education.fromJson(Map<String, dynamic> json) =>
      _$EducationFromJson(json);

  @JsonKey(includeToJson: false)
  final String? id;

  final String institution;
  final String degree;
  final String major;
  final String description;
  final int startYear;
  final int? endYear;
  final String? gpa;

  @JsonKey(includeToJson: false)
  final String degreeDisplay;

  @JsonKey(includeToJson: false)
  final bool isOngoing;

  @JsonKey(includeToJson: false)
  final int starCount;

  @JsonKey(includeToJson: false)
  final bool isStarred;

  Map<String, dynamic> toJson() => _$EducationToJson(this);
}
