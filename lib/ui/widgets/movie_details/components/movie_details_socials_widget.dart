import 'package:comics_db_app/ui/components/social_link_button_widget.dart';
import 'package:comics_db_app/ui/widgets/movie_details/movie_details_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

class MovieDetailsSocialsWidget extends StatelessWidget {
  const MovieDetailsSocialsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<MovieDetailsCubit>();
    final String? facebookId = cubit.state.facebookId;
    final String? instagramId = cubit.state.instagramId;
    final String? twitterId = cubit.state.twitterId;
    final String? homepage = cubit.state.homepage;
    final hasFacebook = facebookId != null && facebookId.isNotEmpty;
    final hasTwitter = twitterId != null && twitterId.isNotEmpty;
    final hasInstagram = instagramId != null && instagramId.isNotEmpty;
    final hasHomepage = homepage != null && homepage.isNotEmpty;
    if (!hasFacebook && !hasTwitter && !hasInstagram && !hasHomepage) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
      child: Row(
        children: [
          hasFacebook ? SocialLinkButton(icon: MdiIcons.facebook, url: 'https://www.facebook.com/$facebookId') : const SizedBox.shrink(),
          const SizedBox(width: 8.0),
          hasTwitter ? SocialLinkButton(icon: MdiIcons.twitter, url: 'https://twitter.com/$twitterId') : const SizedBox.shrink(),
          const SizedBox(width: 8.0),
          hasInstagram ? SocialLinkButton(icon: MdiIcons.instagram, url: 'https://www.instagram.com/$instagramId') : const SizedBox.shrink(),
          const SizedBox(width: 8.0),
          hasHomepage ? SocialLinkButton(icon: MdiIcons.link, url: homepage) : const SizedBox.shrink(),
        ],
      ),
    );
  }
}
