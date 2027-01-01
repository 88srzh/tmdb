class PeopleDetailsCharacterData {
  final int id;
  final String character;
  final String title;
  final String? posterPath;
  final String? backdropPath;
  final String mediaType;

  PeopleDetailsCharacterData({
    required this.id,
    required this.character,
    required this.title,
    required this.posterPath,
    required this.backdropPath,
    this.mediaType = 'movie',
  });
}
