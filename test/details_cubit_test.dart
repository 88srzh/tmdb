import 'package:comics_db_app/domain/entity/movie_details.dart';
import 'package:comics_db_app/domain/entity/tv_details.dart';
import 'package:comics_db_app/ui/widgets/movie_details/movie_details_cubit.dart';
import 'package:comics_db_app/ui/widgets/tv_details/tv_details_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
