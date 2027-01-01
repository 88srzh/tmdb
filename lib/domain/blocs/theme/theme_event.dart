part of 'theme_bloc.dart';

class ThemeEvent extends Equatable {
  const ThemeEvent({this.isLightTheme});

  const ThemeEvent.restore({required bool isLightTheme}) : this(isLightTheme: isLightTheme);

  final bool? isLightTheme;

  @override
  List<Object?> get props => [isLightTheme];
}
