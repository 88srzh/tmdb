// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'people_details.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PeopleDetails _$PeopleDetailsFromJson(Map<String, dynamic> json) =>
    PeopleDetails(
      birthday: parseDateFromString(json['birthday'] as String?),
      knownForDepartment: json['known_for_department'] as String,
      dateOfDeath: json['deathday'] as String?,
      id: json['id'] as int,
      name: json['name'] as String,
      alsoKnownAs: (json['also_known_as'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      gender: json['gender'] as int,
      biography: json['biography'] as String,
      popularity: (json['popularity'] as num).toDouble(),
      placeOfBirth: json['place_of_birth'] as String?,
      profilePath: json['profile_path'] as String?,
      adult: json['adult'] as bool,
      imdbId: json['imdb_id'] as String?,
      homepage: json['homepage'] as String?,
      credits: PeopleDetailsCredits.fromJson(
          _readCredits(json, 'combined_credits') as Map<String, dynamic>),
    );

Map<String, dynamic> _$PeopleDetailsToJson(PeopleDetails instance) =>
    <String, dynamic>{
      'birthday': instance.birthday?.toIso8601String(),
      'known_for_department': instance.knownForDepartment,
      'date_of_death': instance.dateOfDeath,
      'id': instance.id,
      'name': instance.name,
      'also_known_as': instance.alsoKnownAs,
      'gender': instance.gender,
      'biography': instance.biography,
      'popularity': instance.popularity,
      'place_of_birth': instance.placeOfBirth,
      'profile_path': instance.profilePath,
      'adult': instance.adult,
      'imdb_id': instance.imdbId,
      'homepage': instance.homepage,
      'combined_credits': instance.credits.toJson(),
    };
