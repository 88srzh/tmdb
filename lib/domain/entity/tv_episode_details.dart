// Package imports:
import 'package:json_annotation/json_annotation.dart';

// Project imports:
import 'package:comics_db_app/domain/entity/data_parser.dart';
import 'package:comics_db_app/domain/entity/tv_season_details_crew.dart';
import 'package:comics_db_app/domain/entity/tv_season_details_guest_stars.dart';

part 'tv_episode_details.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class TvEpisodeDetails {
  @JsonKey(fromJson: parseDateFromString)
  final DateTime? airDate;
  final int episodeNumber;
  @JsonKey(defaultValue: '')
  final String episodeType;
  final int id;
  final String name;
  @JsonKey(defaultValue: '')
  final String overview;
  @JsonKey(defaultValue: '')
  final String productionCode;
  @JsonKey(defaultValue: 0)
  final int runtime;
  final int seasonNumber;
  final int showId;
  final String? stillPath;
  final double voteAverage;
  final int voteCount;
  @JsonKey(defaultValue: <TvSeasonDetailsCrew>[])
  final List<TvSeasonDetailsCrew> crew;
  @JsonKey(defaultValue: <TvSeasonDetailsGuestStars>[])
  final List<TvSeasonDetailsGuestStars> guestStars;

  const TvEpisodeDetails({
    required this.airDate,
    required this.episodeNumber,
    required this.episodeType,
    required this.id,
    required this.name,
    required this.overview,
    required this.productionCode,
    required this.runtime,
    required this.seasonNumber,
    required this.showId,
    this.stillPath,
    required this.voteAverage,
    required this.voteCount,
    required this.crew,
    required this.guestStars,
  });

  factory TvEpisodeDetails.fromJson(Map<String, dynamic> json) => _$TvEpisodeDetailsFromJson(json);

  Map<String, dynamic> toJson() => _$TvEpisodeDetailsToJson(this);
}
