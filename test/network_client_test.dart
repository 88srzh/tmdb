import 'dart:convert';
import 'dart:io';

import 'package:comics_db_app/domain/api_client/api_client_exception.dart';
import 'package:comics_db_app/domain/api_client/movie_and_tv_api_client.dart';
import 'package:comics_db_app/domain/api_client/network_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NetworkClient over HTTP', () {
    late HttpServer server;
    late NetworkClient client;
    late int statusCode;
    late Map<String, dynamic> responseBody;

    setUp(() async {
      statusCode = 200;
      responseBody = <String, dynamic>{'value': 42};
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        await utf8.decoder.bind(request).join();
        request.response.statusCode = statusCode;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(responseBody));
        await request.response.close();
      });
      client = NetworkClient(baseUrl: 'http://127.0.0.1:${server.port}');
    });

    tearDown(() async {
      await server.close(force: true);
    });

    test('returns parsed result on 200', () async {
      final result = await client.get('/ok', (json) => (json as Map<String, dynamic>)['value']);
      expect(result, 42);
    });

    test('maps 401 status_code 3 to sessionExpired on get', () async {
      statusCode = 401;
      responseBody = <String, dynamic>{'status_code': 3, 'status_message': 'Session expired'};

      await expectLater(
        client.get('/account', (json) => json),
        throwsA(isA<ApiClientException>().having((e) => e.type, 'type', ApiClientExceptionType.sessionExpired)),
      );
    });

    test('maps 401 status_code 30 to auth on get', () async {
      statusCode = 401;
      responseBody = <String, dynamic>{'status_code': 30, 'status_message': 'Invalid credentials'};

      await expectLater(
        client.get('/authentication/token/validate_with_login', (json) => json),
        throwsA(isA<ApiClientException>().having((e) => e.type, 'type', ApiClientExceptionType.auth)),
      );
    });

    test('throws ApiClientException and skips parser on non-2xx status codes', () async {
      var parserCalled = false;
      for (final code in [400, 404, 422, 500]) {
        statusCode = code;
        responseBody = <String, dynamic>{'status_code': 22, 'status_message': 'Invalid page'};

        await expectLater(
          client.get('/movie/unknown', (json) {
            parserCalled = true;
            return json;
          }),
          throwsA(isA<ApiClientException>().having((e) => e.type, 'type', ApiClientExceptionType.other)),
          reason: 'HTTP $code',
        );
      }
      expect(parserCalled, isFalse);

      statusCode = 400;
      await expectLater(
        client.post('/movie/1/favorite', <String, dynamic>{}, (json) => json),
        throwsA(isA<ApiClientException>().having((e) => e.type, 'type', ApiClientExceptionType.other)),
      );
    });

    test('maps SocketException to network exception in get', () async {
      final closedPort = server.port;
      await server.close(force: true);
      final offlineClient = NetworkClient(baseUrl: 'http://127.0.0.1:$closedPort');

      await expectLater(
        offlineClient.get('/tv/1', (json) => json),
        throwsA(isA<ApiClientException>().having((e) => e.type, 'type', ApiClientExceptionType.network)),
      );
    });
  });

  group('MovieAndTvApiClient person details', () {
    test('requests combined_credits and parses combined_credits payload without credits key', () async {
      final fakeNetwork = _FakeNetworkClient(<String, dynamic>{
        'birthday': '1970-01-01',
        'deathday': null,
        'known_for_department': 'Acting',
        'id': 7,
        'name': 'Jane Doe',
        'also_known_as': <dynamic>[],
        'gender': 1,
        'biography': 'Bio',
        'popularity': 10.5,
        'place_of_birth': 'City',
        'profile_path': '/profile.jpg',
        'adult': false,
        'imdb_id': 'nm123',
        'homepage': null,
        'combined_credits': <String, dynamic>{
          'cast': <dynamic>[
            <String, dynamic>{
              'character': 'Guest',
              'credit_id': 'c1',
              'first_air_date': '2019-02-03',
              'vote_count': 4,
              'adult': false,
              'vote_average': 8.0,
              'name': 'TV Show',
              'genre_ids': <dynamic>[2],
              'original_language': 'en',
              'original_name': 'TV Show',
              'popularity': 3.0,
              'id': 22,
              'backdrop_path': null,
              'overview': 'TV overview',
              'poster_path': null,
              'media_type': 'tv',
            },
          ],
          'crew': <dynamic>[],
        },
      });
      final api = MovieAndTvApiClient(networkClient: fakeNetwork);

      final details = await api.popularPeopleDetails(7, 'en');

      expect(fakeNetwork.lastPath, '/person/7');
      expect(fakeNetwork.lastParameters, containsPair('append_to_response', 'combined_credits'));
      expect(details.id, 7);
      expect(details.credits.cast.single.title, 'TV Show');
      expect(details.credits.cast.single.releaseDate, '2019-02-03');
    });
  });

  group('MovieAndTvApiClient airing today TV', () {
    test('requests /tv/airing_today without air_date range parameters', () async {
      final fakeNetwork = _FakeNetworkClient(<String, dynamic>{
        'page': 2,
        'total_results': 1,
        'total_pages': 1,
        'results': <dynamic>[
          <String, dynamic>{
            'id': 42,
            'name': 'Today Show',
            'original_name': 'Today Show',
            'original_language': 'en',
            'overview': '',
            'popularity': 1.0,
            'vote_count': 1,
            'vote_average': 7.0,
            'genre_ids': <dynamic>[],
            'origin_country': <dynamic>['US'],
          },
        ],
      });
      final api = MovieAndTvApiClient(networkClient: fakeNetwork);

      final response = await api.discoverAiringTodayTV(2, 'en-US', 'key');

      expect(fakeNetwork.lastPath, '/tv/airing_today');
      expect(fakeNetwork.lastParameters, containsPair('page', '2'));
      expect(fakeNetwork.lastParameters, containsPair('language', 'en-US'));
      expect(fakeNetwork.lastParameters!.keys, isNot(contains('air_date.gte')));
      expect(fakeNetwork.lastParameters!.keys, isNot(contains('air_date.lte')));
      expect(response.tvs.single.id, 42);
    });
  });

  group('MovieAndTvApiClient on the air TV', () {
    test('requests /tv/on_the_air without air_date or first_air_date filters', () async {
      final fakeNetwork = _FakeNetworkClient(<String, dynamic>{
        'page': 2,
        'total_results': 1,
        'total_pages': 1,
        'results': <dynamic>[
          <String, dynamic>{
            'id': 43,
            'name': 'On The Air Show',
            'original_name': 'On The Air Show',
            'original_language': 'en',
            'overview': '',
            'popularity': 1.0,
            'vote_count': 1,
            'vote_average': 7.0,
            'genre_ids': <dynamic>[],
            'origin_country': <dynamic>['US'],
          },
        ],
      });
      final api = MovieAndTvApiClient(networkClient: fakeNetwork);

      final response = await api.onTheAirTV(2, 'en-US', 'key');

      expect(fakeNetwork.lastPath, '/tv/on_the_air');
      expect(fakeNetwork.lastParameters, containsPair('page', '2'));
      expect(fakeNetwork.lastParameters, containsPair('language', 'en-US'));
      expect(fakeNetwork.lastParameters!.keys, isNot(contains('air_date.gte')));
      expect(fakeNetwork.lastParameters!.keys, isNot(contains('air_date.lte')));
      expect(fakeNetwork.lastParameters!.keys, isNot(contains('first_air_date_year')));
      expect(response.tvs.single.id, 43);
    });
  });

  group('MovieAndTvApiClient tvEpisodeDetails', () {
    test('parses episode payload instead of TVDetails', () async {
      final fakeNetwork = _FakeNetworkClient(<String, dynamic>{
        'air_date': '2023-03-01',
        'episode_number': 1,
        'episode_type': 'standard',
        'id': 12345,
        'name': 'Episode One',
        'overview': 'Episode overview',
        'production_code': '2X01',
        'runtime': 52,
        'season_number': 2,
        'show_id': 77,
        'still_path': null,
        'vote_average': 8.4,
        'vote_count': 100,
        'crew': <dynamic>[
          <String, dynamic>{
            'department': 'Directing',
            'job': 'Director',
            'credit_id': 'crew-1',
            'adult': false,
            'gender': 2,
            'id': 11,
            'known_for_department': 'Directing',
            'name': 'Jane Director',
            'original_name': 'Jane Director',
            'popularity': 3.5,
            'profile_path': null,
          },
        ],
        'guest_stars': <dynamic>[
          <String, dynamic>{
            'character': 'Guest',
            'credit_id': 'guest-1',
            'order': 0,
            'adult': false,
            'gender': 1,
            'id': 22,
            'known_for_department': 'Acting',
            'name': 'John Guest',
            'original_name': 'John Guest',
            'popularity': 2.0,
            'profile_path': '/guest.jpg',
          },
        ],
        'credits': <String, dynamic>{
          'cast': <dynamic>[],
          'crew': <dynamic>[],
          'guest_stars': <dynamic>[],
        },
      });
      final api = MovieAndTvApiClient(networkClient: fakeNetwork);

      final episode = await api.tvEpisodeDetails(77, 'en-US', 2, 1);

      expect(fakeNetwork.lastPath, '/tv/77/season/2/episode/1');
      expect(fakeNetwork.lastParameters, containsPair('language', 'en-US'));
      expect(episode.id, 12345);
      expect(episode.showId, 77);
      expect(episode.seasonNumber, 2);
      expect(episode.episodeNumber, 1);
      expect(episode.name, 'Episode One');
      expect(episode.stillPath, isNull);
      expect(episode.crew.single.name, 'Jane Director');
      expect(episode.guestStars.single.profilePath, '/guest.jpg');
    });
  });

  group('MovieAndTvApiClient TV account states', () {
    test('isWatchlistTv reads watchlist flag and isFavoriteTv reads favorite flag from account_states', () async {
      final fakeNetwork = _FakeNetworkClient(<String, dynamic>{'favorite': false, 'watchlist': true});
      final api = MovieAndTvApiClient(networkClient: fakeNetwork);

      expect(await api.isWatchlistTv(77, 'session-1'), isTrue);
      expect(fakeNetwork.lastPath, '/tv/77/account_states');
      expect(fakeNetwork.lastParameters, containsPair('session_id', 'session-1'));

      expect(await api.isFavoriteTv(77, 'session-1'), isFalse);
      expect(fakeNetwork.lastPath, '/tv/77/account_states');
    });
  });

  group('MovieAndTvApiClient keyword details', () {
    test('requests /keyword/{id} and parses id and name payload', () async {
      final fakeNetwork = _FakeNetworkClient(<String, dynamic>{
        'id': 123,
        'name': 'space',
      });
      final api = MovieAndTvApiClient(networkClient: fakeNetwork);

      final keyword = await api.keywordDetails(123, 'en-US');

      expect(fakeNetwork.lastPath, '/keyword/123');
      expect(fakeNetwork.lastParameters, containsPair('language', 'en-US'));
      expect(keyword.id, 123);
      expect(keyword.name, 'space');
    });
  });
}

class _FakeNetworkClient extends NetworkClient {
  final dynamic responseJson;
  String? lastPath;
  Map<String, dynamic>? lastParameters;

  _FakeNetworkClient(this.responseJson);

  @override
  Future<T> get<T>(String path, T Function(dynamic json) parser, [Map<String, dynamic>? parameters]) async {
    lastPath = path;
    lastParameters = parameters;
    return parser(responseJson);
  }
}
