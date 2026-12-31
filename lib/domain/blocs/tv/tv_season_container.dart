import 'package:comics_db_app/domain/entity/tv_season_details.dart';
import 'package:equatable/equatable.dart';

class TvSeasonContainer extends Equatable {
  final List<TvSeasonDetails> tvSeason;
  final int seasonNumber;
  final bool isComplete;

  const TvSeasonContainer.initial()
      : tvSeason = const <TvSeasonDetails>[],
        seasonNumber = 0,
        isComplete = false;

  const TvSeasonContainer({required this.tvSeason, required this.seasonNumber, this.isComplete = false});

  @override
  List<Object> get props => [tvSeason, seasonNumber, isComplete];

  TvSeasonContainer copyWith({
    List<TvSeasonDetails>? tvSeason,
    int? seasonNumber,
    bool? isComplete,
  }) {
    return TvSeasonContainer(
      tvSeason: tvSeason ?? this.tvSeason,
      seasonNumber: seasonNumber ?? this.seasonNumber,
      isComplete: isComplete ?? this.isComplete,
    );
  }
}
