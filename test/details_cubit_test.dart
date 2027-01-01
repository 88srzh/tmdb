import 'package:comics_db_app/domain/blocs/theme/theme_bloc.dart';
import 'package:comics_db_app/domain/entity/movie_details.dart';
import 'package:comics_db_app/domain/entity/people_details.dart';
import 'package:comics_db_app/domain/entity/people_details_credits.dart';
import 'package:comics_db_app/domain/entity/tv_details.dart';
import 'package:comics_db_app/ui/widgets/movie_details/movie_details_cubit.dart';
import 'package:comics_db_app/ui/widgets/people_details/components/people_top_poster_widget.dart';
import 'package:comics_db_app/ui/widgets/people_details/people_details_cubit.dart';
import 'package:comics_db_app/ui/widgets/tv_details/tv_details_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'helpers/fixtures.dart';

void main() {
  test('MovieDetailsCubit formats each review date individually and exposes social ids', () async {
    final cubit = MovieDetailsCubit(42);
    final details = MovieDetails.fromJson(
      buildMovieDetailsJson(
        externalIds: <String, dynamic>{
          'facebook_id': 'fb-page',
          'instagram_id': 'insta-id',
          'twitter_id': 'tw-id',
          'imdb_id': 'tt0000042',
        },
        reviews: <Map<String, dynamic>>[
          <String, dynamic>{
            'author': 'Alice',
            'content': 'First',
            'created_at': '2023-01-02T10:00:00Z',
            'updated_at': '2023-01-02T10:00:00Z',
            'id': 'r1',
            'url': 'https://example.com/r1',
          },
          <String, dynamic>{
            'author': 'Bob',
            'content': 'Second',
            'created_at': '2024-12-25T10:00:00Z',
            'updated_at': '2024-12-25T10:00:00Z',
            'id': 'r2',
            'url': 'https://example.com/r2',
          },
        ],
      ),
    );

    cubit.updateData(details, false, false);

    expect(cubit.state.reviews, hasLength(2));
    expect(cubit.data.reviewsData[0].createdAt, isNot(cubit.data.reviewsData[1].createdAt));
    expect(cubit.state.twitterId, 'tw-id');
    expect(cubit.state.instagramId, 'insta-id');
    expect(cubit.state.facebookId, 'fb-page');
    await cubit.close();
  });

  test('TvDetailsCubit stores real popularity instead of voteAverage in scores data', () async {
    final cubit = TvDetailsCubit(55);
    final details = TVDetails.fromJson(buildTvDetailsJson());

    cubit.updateData(details, false, false);

    expect(cubit.data.tvDetailsScoresData.popularity, 1234.5);
    expect(cubit.data.tvDetailsScoresData.voteAverage, 7.8);
    await cubit.close();
  });

  test('peopleGenderLabel maps TMDB gender values correctly', () {
    expect(peopleGenderLabel(0), 'Not specified');
    expect(peopleGenderLabel(1), 'Female');
    expect(peopleGenderLabel(2), 'Male');
    expect(peopleGenderLabel(3), 'Non-binary');
  });

  test('PeopleDetailsCubit returns null birthday when person has no birthday', () async {
    final cubit = PeopleDetailsCubit(7);
    final details = buildPeopleDetails(birthday: null);

    expect(cubit.makeBirthday(details), isNull);
    await cubit.updateData(details);
    expect(cubit.state.birthday ?? '', isEmpty);
    expect(cubit.makeBirthday(buildPeopleDetails(birthday: DateTime(1990, 5, 20))), isNotNull);
    await cubit.close();
  });

  testWidgets('PeopleTopPosterWidget shows gender label and birthday placeholder', (tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final cubit = PeopleDetailsCubit(7);
    await cubit.updateData(buildPeopleDetails(gender: 3, birthday: null));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<PeopleDetailsCubit>.value(value: cubit),
          BlocProvider<ThemeBloc>.value(value: ThemeBloc()),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(0.5)),
              child: PeopleTopPosterWidget(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Non-binary'), findsOneWidget);
    expect(find.text('no birthday'), findsOneWidget);
    await cubit.close();
  });
}

PeopleDetails buildPeopleDetails({DateTime? birthday, int gender = 0}) {
  return PeopleDetails(
    birthday: birthday,
    knownForDepartment: 'Acting',
    dateOfDeath: null,
    id: 7,
    name: 'Test Person',
    alsoKnownAs: const <String>[],
    gender: gender,
    biography: '',
    popularity: 1.0,
    placeOfBirth: null,
    profilePath: null,
    adult: false,
    imdbId: null,
    homepage: null,
    credits: PeopleDetailsCredits(cast: const [], crew: const []),
  );
}
