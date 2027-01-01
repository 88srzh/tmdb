import 'package:comics_db_app/domain/entity/people_details.dart';
import 'package:comics_db_app/domain/entity/trending_all_response.dart';
import 'package:comics_db_app/domain/entity/upcoming_movie_response.dart';
import 'package:comics_db_app/domain/entity/tv_details.dart';
import 'package:comics_db_app/domain/entity/tv_season_response.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fixtures.dart';

void main() {
  group('PeopleDetails.fromJson', () {
    test('parses deathday key and combined movie + TV credits', () {
      final json = <String, dynamic>{
        'birthday': '1970-01-01',
        'deathday': '2022-08-15',
        'known_for_department': 'Acting',
        'id': 7,
        'name': 'Jane Doe',
        'also_known_as': <dynamic>[],
        'gender': 1,
        'biography': 'Bio',
        'popularity': 10.5,
        'place_of_birth': 'City',
        'profile_path': null,
        'adult': false,
        'imdb_id': null,
        'homepage': null,
        'credits': <String, dynamic>{
          'cast': <dynamic>[
            <String, dynamic>{
              'character': 'Hero',
              'credit_id': 'c1',
              'release_date': '2020-06-01',
              'vote_count': 10,
              'video': false,
              'adult': false,
              'vote_average': 7.0,
              'title': 'Movie Title',
              'genre_ids': <dynamic>[1],
              'original_language': 'en',
              'original_title': 'Movie Title',
              'popularity': 5.0,
              'id': 11,
              'backdrop_path': null,
              'overview': 'Movie overview',
              'poster_path': null,
            },
            <String, dynamic>{
              // TV combined-credit entry: has name/first_air_date, no title/release_date/video.
              'character': 'Guest Star',
              'credit_id': 'c2',
              'vote_count': 4,
              'adult': false,
              'vote_average': 8.0,
              'name': 'TV Show Title',
              'genre_ids': <dynamic>[2],
              'original_language': 'en',
              'original_name': 'TV Original Name',
              'popularity': 3.0,
              'id': 22,
              'backdrop_path': null,
              'overview': 'TV overview',
              'poster_path': null,
              'first_air_date': '2019-02-03',
              'media_type': 'tv',
            },
          ],
          'crew': <dynamic>[
            <String, dynamic>{
              'id': 33,
              'department': 'Production',
              'original_language': 'en',
              'original_name': 'TV Crew Show',
              'job': 'Producer',
              'overview': '',
              'vote_count': 1,
              'name': 'TV Crew Show',
              'popularity': 2.0,
              'genre_ids': <dynamic>[],
              'vote_average': 6.0,
              'adult': false,
              'first_air_date': '',
              'credit_id': 'c3',
              'media_type': 'tv',
            },
          ],
        },
      };

      final details = PeopleDetails.fromJson(json);

      expect(details.dateOfDeath, '2022-08-15');
      expect(details.credits.cast, hasLength(2));
      expect(details.credits.cast[0].title, 'Movie Title');
      expect(details.credits.cast[0].mediaType, 'movie');
      expect(details.credits.cast[1].title, 'TV Show Title');
      expect(details.credits.cast[1].mediaType, 'tv');
      expect(details.credits.cast[1].toJson()['media_type'], 'tv');
      expect(details.credits.cast[1].originalTitle, 'TV Original Name');
      expect(details.credits.cast[1].releaseDate, '2019-02-03');
      expect(details.credits.cast[1].video, isFalse);
      expect(details.credits.crew.single.title, 'TV Crew Show');
      expect(details.credits.crew.single.releaseDate, '');
      expect(details.credits.crew.single.video, isFalse);
    });
  });

  test('TrendingAllResponse.fromJson parses person items with profile_path and no movie fields', () {
    final response = TrendingAllResponse.fromJson(<String, dynamic>{
      'page': 1,
      'total_results': 20,
      'total_pages': 2,
      'results': <dynamic>[
        <String, dynamic>{
          'id': 1,
          'media_type': 'person',
          'name': 'Popular Actor',
          'original_name': 'Popular Actor',
          'adult': false,
          'profile_path': '/actor.jpg',
          'popularity': 42.0,
        },
        <String, dynamic>{
          'id': 2,
          'media_type': 'movie',
          'title': 'A Movie',
          'overview': 'Overview',
          'genre_ids': <dynamic>[28],
          'original_language': 'en',
          'vote_count': 10,
          'vote_average': 7.5,
          'poster_path': '/poster.jpg',
          'popularity': 100.0,
          'adult': false,
        },
      ],
    });

    expect(response.trendingAll, hasLength(2));
    final person = response.trendingAll.first;
    expect(person.posterPath, '/actor.jpg');
    expect(person.overview, '');
    expect(person.genreIds, isEmpty);
    expect(person.originalLanguage, '');
    expect(person.voteCount, 0);
    expect(person.voteAverage, 0.0);
    expect(response.trendingAll[1].posterPath, '/poster.jpg');
  });

  test('TVDetails.fromJson handles empty-string dates and nullable episode fields', () {
    final details = TVDetails.fromJson(
      buildTvDetailsJson(
        firstAirDate: '',
        lastAirDate: '',
        seasonAirDate: '',
        lastEpisodeToAir: <String, dynamic>{
          'air_date': '',
          'episode_number': 1,
          'id': 5,
          'name': 'Pilot',
          'overview': null,
          'production_code': null,
          'season_number': 1,
          'still_path': null,
          'vote_average': 7.0,
          'vote_count': 3,
          'episode_type': 'standard',
        },
      ),
    );

    expect(details.firstAirDate, isNull);
    expect(details.lastAirDate, isNull);
    expect(details.seasons.single.airDate, isNull);
    expect(details.lastEpisodeToAir!.overview, '');
    expect(details.lastEpisodeToAir!.productionCode, '');
    expect(details.popularity, 1234.5);

    final validDates = TVDetails.fromJson(buildTvDetailsJson());
    expect(validDates.firstAirDate, DateTime(2021, 3, 1));
  });

  test('TvSeasonResponse.fromJson tolerates null air_date/poster_path and episode fields', () {
    final response = TvSeasonResponse.fromJson(<String, dynamic>{
      'id': 900,
      'name': 'Specials',
      'overview': '',
      'season_number': 0,
      'vote_average': 0.0,
      'air_date': null,
      'poster_path': null,
      'episodes': <dynamic>[
        <String, dynamic>{
          'air_date': '',
          'episode_number': 1,
          'episode_type': 'standard',
          'id': 123,
          'name': 'Unaired Special',
          'overview': null,
          'production_code': null,
          'runtime': null,
          'season_number': 0,
          'show_id': 55,
          'still_path': null,
          'vote_average': 0.0,
          'vote_count': 0,
          'crew': <dynamic>[],
          'guest_stars': <dynamic>[],
        },
      ],
    });

    expect(response.airDate, isNull);
    expect(response.posterPath, isNull);
    expect(response.seasonDetails.single.runtime, 0);
    expect(response.seasonDetails.single.overview, '');
    expect(response.seasonDetails.single.productionCode, '');
    expect(response.seasonDetails.single.airDate, isNull);
  });

  test('UpcomingMovieResponse.fromJson parses dates object and round-trips toJson', () {
    final response = UpcomingMovieResponse.fromJson(<String, dynamic>{
      'page': 1,
      'results': <dynamic>[],
      'dates': <String, dynamic>{
        'minimum': '2027-01-01',
        'maximum': '2027-01-31',
      },
      'total_results': 0,
      'total_pages': 1,
    });

    expect(response.dates.minimum, '2027-01-01');
    expect(response.dates.maximum, '2027-01-31');
    expect(response.toJson()['dates'], <String, dynamic>{
      'maximum': '2027-01-31',
      'minimum': '2027-01-01',
    });
  });
}
