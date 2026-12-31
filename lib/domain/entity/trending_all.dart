// Package imports:
import 'package:freezed_annotation/freezed_annotation.dart';

// Project imports:
import 'package:comics_db_app/domain/entity/data_parser.dart';

part 'trending_all.freezed.dart';

part 'trending_all.g.dart';

String? _readPosterOrProfilePath(Map<dynamic, dynamic> json, String key) =>
    (json[key] ?? json['profile_path']) as String?;

enum MediaType { movie, tv, person }

extension MediaTypeAsString on MediaType {
  String asString() {
    switch (this) {
      case MediaType.movie:
        return 'movie';
      case MediaType.tv:
        return 'tv';
      case MediaType.person:
        return 'person';
    }
  }
}

@freezed
class TrendingAll with _$TrendingAll {
  @JsonSerializable(explicitToJson: true, fieldRename: FieldRename.snake)
  factory TrendingAll({
    @JsonKey(readValue: _readPosterOrProfilePath) String? posterPath,
    required bool adult,
    @JsonKey(defaultValue: '') required String overview,
    @JsonKey(fromJson: parseDateFromString) DateTime? releaseDate,
    @JsonKey(defaultValue: <int>[]) required List<int> genreIds,
    required int id,
    required String? originalTitle,
    required String? originalName,
    @JsonKey(defaultValue: '') required String originalLanguage,
    required String? title,
    String? backdropPath,
    required double popularity,
    @JsonKey(defaultValue: 0) required int voteCount,
    required bool? video,
    @JsonKey(defaultValue: 0.0) required double voteAverage,
    required String mediaType,
    required String? name,
    @JsonKey(fromJson: parseDateFromString) DateTime? firstAirDate,
  }) = _TrendingAll;

  factory TrendingAll.fromJson(Map<String, dynamic> json) => _$TrendingAllFromJson(json);
}
