import 'dart:async';

import 'package:comics_db_app/domain/api_client/movie_and_tv_api_client.dart';
import 'package:comics_db_app/domain/blocs/movie/movie_keywords_list_bloc.dart';
import 'package:comics_db_app/domain/blocs/movie/movie_popular_list_bloc.dart';
import 'package:comics_db_app/domain/entity/movie.dart';
import 'package:comics_db_app/domain/entity/movie_response.dart';
import 'package:comics_db_app/ui/widgets/movie_keyword_list/movie_keyword_list_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _FakeApiClient extends MovieAndTvApiClient {
  final List<int> keywordIds = [];
  final List<int> pages = [];

  @override
  Future<MovieResponse> discoverKeywordMovies(
    int page,
    String locale,
    String apiKey,
    bool includeAdult,
    int keywordId,
  ) async {
    keywordIds.add(keywordId);
    pages.add(page);
    return MovieResponse(
      page: page,
      movies: [
        Movie(
          posterPath: null,
          adult: false,
          overview: '',
          genreIds: const [],
          id: keywordId * 100 + page,
          originalTitle: 'Movie $page',
          originalLanguage: 'en',
          title: 'Movie $page',
          popularity: 1,
          voteCount: 1,
          video: false,
          voteAverage: 5,
        ),
      ],
      totalResults: 10,
      totalPages: 3,
    );
  }
}

Future<void> _waitFor(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 2));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      throw TimeoutException('Condition not met before deadline');
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  test('MovieKeywordsListCubit passes its keywordId to bloc requests and pagination', () async {
    final api = _FakeApiClient();
    final bloc = MovieKeywordsListBloc(const MovieListState.initial(), keywordId: 42, apiClient: api);
    final cubit = MovieKeywordsListCubit(movieKeywordsListBloc: bloc, keywordId: 42);
    await Future<void>.delayed(Duration.zero);

    cubit.setupMovieKeywordLocale('en');
    await _waitFor(() => bloc.state.movieContainer.currentPage == 1);

    cubit.showedMovieKeywordMovieAtIndex(0);
    await _waitFor(() => bloc.state.movieContainer.currentPage == 2);

    expect(api.keywordIds, [42, 42]);
    expect(api.pages, [1, 2]);
    expect(bloc.state.movies.map((m) => m.id), [4201, 4202]);

    await cubit.close();
    await bloc.close();
  });
}
