// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Pokédex';

  @override
  String get retry => 'Retry';

  @override
  String get refresh => 'Refresh';

  @override
  String get update => 'Update';

  @override
  String get goToList => 'Go to the list';

  @override
  String get endOfList => 'You\'ve reached the end of the Pokédex';

  @override
  String get loadingMore => 'Loading more Pokémon';

  @override
  String get loadMoreFailed => 'Couldn\'t load more Pokémon';

  @override
  String get loadMoreOffline => 'Offline: can\'t load more';

  @override
  String get emptyTitle => 'There are no Pokémon to show';

  @override
  String get errorNoConnectionTitle => 'No connection';

  @override
  String get errorNoConnectionBody => 'Check your connection and try again.';

  @override
  String get errorUnexpectedTitle => 'Something went wrong';

  @override
  String get errorUnexpectedBody => 'We couldn\'t load the Pokédex.';

  @override
  String get notFoundTitle => 'Pokémon not found';

  @override
  String get notFoundBody => 'Check the number or go back to the list.';

  @override
  String offlineBanner(String age) {
    return 'Offline, data downloaded $age';
  }

  @override
  String get connectionRestored => 'Connection restored';

  @override
  String get ageJustNow => 'just now';

  @override
  String ageMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String ageHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String get ageYesterday => 'yesterday';

  @override
  String ageDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get sectionData => 'Data';

  @override
  String get sectionStats => 'Stats';

  @override
  String get sectionAbilities => 'Abilities';

  @override
  String get height => 'Height';

  @override
  String get weight => 'Weight';

  @override
  String get hiddenAbility => 'Hidden';

  @override
  String pokemonSemanticLabel(String name, String number) {
    return '$name, number $number';
  }

  @override
  String get statHp => 'HP';

  @override
  String get statAttack => 'Attack';

  @override
  String get statDefense => 'Defense';

  @override
  String get statSpecialAttack => 'Sp. Atk';

  @override
  String get statSpecialDefense => 'Sp. Def';

  @override
  String get statSpeed => 'Speed';

  @override
  String get typeNormal => 'Normal';

  @override
  String get typeFighting => 'Fighting';

  @override
  String get typeFlying => 'Flying';

  @override
  String get typePoison => 'Poison';

  @override
  String get typeGround => 'Ground';

  @override
  String get typeRock => 'Rock';

  @override
  String get typeBug => 'Bug';

  @override
  String get typeGhost => 'Ghost';

  @override
  String get typeSteel => 'Steel';

  @override
  String get typeFire => 'Fire';

  @override
  String get typeWater => 'Water';

  @override
  String get typeGrass => 'Grass';

  @override
  String get typeElectric => 'Electric';

  @override
  String get typePsychic => 'Psychic';

  @override
  String get typeIce => 'Ice';

  @override
  String get typeDragon => 'Dragon';

  @override
  String get typeDark => 'Dark';

  @override
  String get typeFairy => 'Fairy';

  @override
  String get typeUnknown => 'Unknown';

  @override
  String get languageMenuTooltip => 'Language';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageEnglish => 'English';
}
