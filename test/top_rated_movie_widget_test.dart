import 'package:comics_db_app/domain/blocs/movie/movie_popular_list_bloc.dart' show MovieListState;
import 'package:comics_db_app/domain/blocs/movie/top_rated_movie_list_bloc.dart';
import 'package:comics_db_app/resources/resources.dart';
import 'package:comics_db_app/ui/widgets/movie_list/components/movie_list_data.dart';
import 'package:comics_db_app/ui/widgets/movie_list/components/top_rated_movie_widget.dart';
import 'package:comics_db_app/ui/widgets/movie_list/movie_list_cubit_state.dart';
import 'package:comics_db_app/ui/widgets/movie_top_rated/top_rated_movie_list_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTopRatedMovieListCubit extends TopRatedMovieListCubit {
  _FakeTopRatedMovieListCubit()
      : super(topRatedMovieListBloc: TopRatedMovieListBloc(const MovieListState.initial()));

  void emitMovies() {
    emit(MovieListCubitState(
      movies: [
        MovieListData(
          title: 'Test movie',
          posterPath: null,
          backdropPath: '/missing-backdrop.jpg',
          id: 1,
          originalTitle: 'Test movie',
          overview: '',
          releaseDate: '',
        ),
      ],
      localeTag: 'en',
      totalResults: 1,
    ));
  }

  @override
  void setupTopRatedMovieLocale(String localeTag) {}

  @override
  void showedTopRatedMovieAtIndex(int index) {}

  @override
  Future<void> close() async {
    await super.close();
    await topRatedMovieListBloc.close();
  }
}

void main() {
  testWidgets('TopRatedMovieWidget shows placeholder when backdrop fails to load', (tester) async {
    final cubit = _FakeTopRatedMovieListCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<TopRatedMovieListCubit>.value(
            value: cubit,
            child: const SizedBox(width: 400, height: 300, child: TopRatedMovieWidget()),
          ),
        ),
      ),
    );
    await tester.pump();
    cubit.emitMovies();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final fallback = find.image(const AssetImage(AppImages.imageNotAvailableHorizontal));
    expect(fallback, findsOneWidget);
  });
}
