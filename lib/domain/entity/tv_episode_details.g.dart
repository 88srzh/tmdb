// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tv_episode_details.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TvEpisodeDetails _$TvEpisodeDetailsFromJson(Map<String, dynamic> json) => TvEpisodeDetails(
      airDate: parseDateFromString(json['air_date'] as String?),
      episodeNumber: (json['episode_number'] as num).toInt(),
      episodeType: json['episode_type'] as String? ?? '',
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      overview: json['overview'] as String? ?? '',
      productionCode: json['production_code'] as String? ?? '',
      runtime: (json['runtime'] as num?)?.toInt() ?? 0,
      seasonNumber: (json['season_number'] as num).toInt(),
      showId: (json['show_id'] as num).toInt(),
      stillPath: json['still_path'] as String?,
      voteAverage: (json['vote_average'] as num).toDouble(),
      voteCount: (json['vote_count'] as num).toInt(),
      crew: (json['crew'] as List<dynamic>?)
              ?.map((e) => TvSeasonDetailsCrew.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      guestStars: (json['guest_stars'] as List<dynamic>?)
              ?.map((e) => TvSeasonDetailsGuestStars.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );

Map<String, dynamic> _$TvEpisodeDetailsToJson(TvEpisodeDetails instance) => <String, dynamic>{
      'air_date': instance.airDate?.toIso8601String(),
      'episode_number': instance.episodeNumber,
      'episode_type': instance.episodeType,
      'id': instance.id,
      'name': instance.name,
      'overview': instance.overview,
      'production_code': instance.productionCode,
      'runtime': instance.runtime,
      'season_number': instance.seasonNumber,
      'show_id': instance.showId,
      'still_path': instance.stillPath,
      'vote_average': instance.voteAverage,
      'vote_count': instance.voteCount,
      'crew': instance.crew.map((e) => e.toJson()).toList(),
      'guest_stars': instance.guestStars.map((e) => e.toJson()).toList(),
    };
