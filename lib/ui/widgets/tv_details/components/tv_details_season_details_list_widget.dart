import 'package:comics_db_app/core/dark_theme_colors.dart';
import 'package:comics_db_app/domain/api_client/image_downloader.dart';
import 'package:comics_db_app/domain/blocs/theme/theme_bloc.dart';
import 'package:comics_db_app/resources/resources.dart';
import 'package:comics_db_app/ui/components/custom_cast_list_text_widget.dart';
import 'package:comics_db_app/ui/components/custom_details_appbar_widget.dart';
import 'package:comics_db_app/ui/components/custom_movie_list_box_decoration_widgets.dart';
import 'package:comics_db_app/ui/widgets/tv_seasons/components/tv_season_data.dart';
import 'package:comics_db_app/ui/widgets/tv_seasons/tv_season_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

class TvDetailsSeasonDetailsListWidget extends StatefulWidget {
  final int tvId;
  final int seasonNumber;

  const TvDetailsSeasonDetailsListWidget({super.key, required this.tvId, required this.seasonNumber});

  @override
  State<TvDetailsSeasonDetailsListWidget> createState() => _TvDetailsSeasonDetailsListWidgetState();
}

class _TvDetailsSeasonDetailsListWidgetState extends State<TvDetailsSeasonDetailsListWidget> {
  late Future<String> lazyValue = Future.value('loaded');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    context.read<TvSeasonCubit>().setupTvSeasonLocale(locale.languageCode, widget.seasonNumber, widget.tvId);
  }

  @override
  Widget build(BuildContext context) {
    var cubit = context.watch<TvSeasonCubit>();
    return FutureBuilder(
      future: lazyValue,
      builder: (context, snapshot) {
        return Scaffold(
          appBar: CustomDetailsAppBar(title: 'Season ${widget.seasonNumber}'),
          body: Stack(
            children: [
              ListView.builder(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                shrinkWrap: true,
                physics: const ScrollPhysics(),
                scrollDirection: Axis.vertical,
                // padding: const EdgeInsets.only(top: 70.0),
                itemCount: cubit.state.seasons.length,
                itemExtent: 465,
                itemBuilder: (BuildContext context, int index) {
                  final episode = cubit.state.seasons[index];
                  // final int  seasonId = seasonsData[index].id;
                  // final int seasonNumber = seasonsData[index].seasonNumber;
                  return InkWell(
                    child: _TvDetailsSeasonDetailsListRowWidget(
                      index: index,
                      episode: episode,
                      cubit: cubit,
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TvDetailsSeasonDetailsListRowWidget extends StatelessWidget {
  final int index;

  const _TvDetailsSeasonDetailsListRowWidget({
    required this.index,
    required this.episode,
    required this.cubit,
  });

  final TvSeasonDetailsData episode;
  final TvSeasonCubit cubit;

  @override
  Widget build(BuildContext context) {
    final bool isDarkTheme = context.read<ThemeBloc>().isDarkTheme;
    final cubit = context.read<TvSeasonCubit>();
    final seasonData = cubit.state.seasons[index];
    final String stillPath = seasonData.stillPath ?? '';
    final String name = seasonData.name;
    final String overview = seasonData.overview;
    final double voteAverage = seasonData.voteAverage;
    final double voteAveragePercent = voteAverage * 10;
    // final String airDateByYear = seasonData.airDate != null ? DateFormat.y().format(seasonData.airDate) : '-';
    // final String? fullAirDate = seasonData.fullAirDate != null ? DateFormat.yMMMMd().format(seasonData.airDate) : null;
    Color textColor = context.read<ThemeBloc>().isDarkTheme ? Colors.white : DarkThemeColors.kPrimaryColor;
    Color reverseTextColor = context.read<ThemeBloc>().isDarkTheme ? DarkThemeColors.kPrimaryColor : Colors.white;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Stack(
        children: [
          Container(
            decoration: isDarkTheme ? customMovieListBoxDecorationForDarkTheme : customMovieListBoxDecorationForLightTheme,
            clipBehavior: Clip.hardEdge,
            child: Column(
              children: [
                stillPath.isNotEmpty
                    ? Image.network(
                        ImageDownloader.imageUrl(stillPath),
                        width: MediaQuery.of(context).size.width,
                      )
                    : Image.asset(AppImages.noImageAvailable),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [Text(name, style: Theme.of(context).textTheme.displaySmall)],
                        ),
                        const SizedBox(height: 5.0),
                        Row(
                          children: [
                            Column(
                              children: [
                                voteAverage > 0
                                  ? Container(
                                        decoration: BoxDecoration(
                                          color: textColor,
                                          border: Border.all(
                                            color: context.read<ThemeBloc>().isDarkTheme ? Colors.white.withOpacity(0.2) : Colors.black.withOpacity(0.2),
                                          ),
                                          borderRadius: const BorderRadius.all(Radius.circular(5.0)),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 5.0),
                                          child: Row(
                                            children: [
                                              Icon(MdiIcons.star, size: 12, color: reverseTextColor),
                                              Text(
                                                '${voteAveragePercent.toStringAsFixed(0)}%',
                                                style: TextStyle(color: reverseTextColor, fontSize: 11),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ],
                            ),
                            const SizedBox(width: 5.0),
                            Padding(
                              padding: const EdgeInsets.only(right: 8.0),
                              child: SizedBox(
                                width: MediaQuery.of(context).size.width * 0.3,
                                // child: Text(
                                // '$airDateByYear • $episodeNumber ${S.of(context).episodes}',
                                // style: Theme.of(context).textTheme.headlineMedium,
                                // ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10.0),
                        // CustomCastListTextWidget(text: '$name сериала "$originalName", вышел $airDateByYear.', maxLines: 3),
                        // : CustomCastListTextWidget(text: S.of(context).seasonOverview, maxLines: 4),
                        const SizedBox(height: 5.0),
                        CustomCastListTextWidget(text: overview, maxLines: 10),
                        const SizedBox(height: 5.0),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
