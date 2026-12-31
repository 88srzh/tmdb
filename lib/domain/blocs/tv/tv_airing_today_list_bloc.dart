// Package imports:
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:jiffy/jiffy.dart';

// Project imports:
import 'package:comics_db_app/configuration/configuration.dart';
import 'package:comics_db_app/domain/api_client/movie_and_tv_api_client.dart';
import 'package:comics_db_app/domain/blocs/tv/tv_list_container.dart';
import 'package:comics_db_app/domain/blocs/tv/tv_popular_list_bloc.dart';
import 'package:comics_db_app/domain/entity/tv.dart';
import 'package:comics_db_app/domain/entity/tv_response.dart';

class TvAiringTodayListBloc extends Bloc<TvListEvent, TvListState> {
  final MovieAndTvApiClient _tvApiClient;

  TvAiringTodayListBloc(super.initialState, {MovieAndTvApiClient? apiClient})
      : _tvApiClient = apiClient ?? MovieAndTvApiClient() {
    on<TvListEvent>(((event, emit) async {
      if (event is TvListEventLoadNextPage) {
        await onTvAiringTodayListEventLoadNextPage(event, emit);
      } else if (event is TvListEventLoadReset) {
        await onTvAiringTodayListEventLoadReset(event, emit);
      } else if (event is TvListEventSearchTv) {
        await onTvAiringTodayListEventLoadSearchTv(event, emit);
      }
    }), transformer: sequential());
  }

  Future<void> onTvAiringTodayListEventLoadNextPage(TvListEventLoadNextPage event, Emitter<TvListState> emit) async {
    DateFormat dateFormat = DateFormat("yyyy-MM-dd");
    String maximumDateTime = dateFormat.format(DateTime.now());
    String lastSixMonth = dateFormat.format(Jiffy.parse(maximumDateTime).subtract(months: 6).dateTime);
    if (state.isSearchMode) {
      final container = await _loadNextPage(state.searchTvContainer, (nextPage) async {
        final result = await _tvApiClient.searchTV(nextPage, event.locale, state.searchQuery, Configuration.apiKey);
        return result;
      });
      if (container != null) {
        final newState = state.copyWith(searchTvContainer: container);
        emit(newState);
      }
    } else {
      final container = await _loadNextPage(state.tvContainer, (nextPage) async {
        final result = await _tvApiClient.discoverAiringTodayTV(
            nextPage, event.locale, Configuration.apiKey, false, 'popularity.desc', maximumDateTime, lastSixMonth);
        return result;
      });
      if (container != null) {
        final newState = state.copyWith(tvContainer: container);
        emit(newState);
      }
    }
  }

  Future<TvListContainer?> _loadNextPage(TvListContainer container, Future<TVResponse> Function(int) loader) async {
    if (container.isComplete) return null;
    final nextPage = container.currentPage + 1;
    final result = await loader(nextPage);
    final tvs = List<TV>.from(container.tvs)..addAll(result.tvs);
    final newContainer = container.copyWith(
      tvs: tvs,
      currentPage: result.page,
      totalPage: result.totalPages,
    );
    return newContainer;
  }

  Future<void> onTvAiringTodayListEventLoadReset(TvListEventLoadReset event, Emitter<TvListState> emit) async {
    emit(const TvListState.initial());
  }

  Future<void> onTvAiringTodayListEventLoadSearchTv(TvListEventSearchTv event, Emitter<TvListState> emit) async {
    if (state.searchQuery == event.query) return;
    final newState = state.copyWith(searchQuery: event.query, searchTvContainer: const TvListContainer.initial());
    emit(newState);
  }
}
