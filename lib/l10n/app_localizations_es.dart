// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Pokédex';

  @override
  String get retry => 'Reintentar';

  @override
  String get refresh => 'Refrescar';

  @override
  String get update => 'Actualizar';

  @override
  String get goToList => 'Ir al listado';

  @override
  String get endOfList => 'Llegaste al final de la Pokédex';

  @override
  String get loadingMore => 'Cargando más Pokémon';

  @override
  String get loadMoreFailed => 'No se pudieron cargar más Pokémon';

  @override
  String get loadMoreOffline => 'Sin conexión: no se pueden cargar más';

  @override
  String get emptyTitle => 'No hay Pokémon para mostrar';

  @override
  String get errorNoConnectionTitle => 'No hay conexión';

  @override
  String get errorNoConnectionBody => 'Revisá tu conexión y volvé a intentar.';

  @override
  String get errorUnexpectedTitle => 'Algo salió mal';

  @override
  String get errorUnexpectedBody => 'No pudimos cargar la Pokédex.';

  @override
  String get notFoundTitle => 'Pokémon no encontrado';

  @override
  String get notFoundBody => 'Revisá el número o volvé al listado.';

  @override
  String offlineBanner(String age) {
    return 'Sin conexión, datos descargados $age';
  }

  @override
  String get connectionRestored => 'Conexión restablecida';

  @override
  String get ageJustNow => 'recién';

  @override
  String ageMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count minutos',
      one: 'hace 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String ageHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count horas',
      one: 'hace 1 hora',
    );
    return '$_temp0';
  }

  @override
  String get ageYesterday => 'ayer';

  @override
  String ageDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count días',
    );
    return '$_temp0';
  }

  @override
  String get sectionData => 'Datos';

  @override
  String get sectionStats => 'Estadísticas';

  @override
  String get sectionAbilities => 'Habilidades';

  @override
  String get height => 'Altura';

  @override
  String get weight => 'Peso';

  @override
  String get hiddenAbility => 'Oculta';

  @override
  String pokemonSemanticLabel(String name, String number) {
    return '$name, número $number';
  }

  @override
  String get statHp => 'PS';

  @override
  String get statAttack => 'Ataque';

  @override
  String get statDefense => 'Defensa';

  @override
  String get statSpecialAttack => 'Ataque Especial';

  @override
  String get statSpecialDefense => 'Defensa Especial';

  @override
  String get statSpeed => 'Velocidad';

  @override
  String get typeNormal => 'Normal';

  @override
  String get typeFighting => 'Lucha';

  @override
  String get typeFlying => 'Volador';

  @override
  String get typePoison => 'Veneno';

  @override
  String get typeGround => 'Tierra';

  @override
  String get typeRock => 'Roca';

  @override
  String get typeBug => 'Bicho';

  @override
  String get typeGhost => 'Fantasma';

  @override
  String get typeSteel => 'Acero';

  @override
  String get typeFire => 'Fuego';

  @override
  String get typeWater => 'Agua';

  @override
  String get typeGrass => 'Planta';

  @override
  String get typeElectric => 'Eléctrico';

  @override
  String get typePsychic => 'Psíquico';

  @override
  String get typeIce => 'Hielo';

  @override
  String get typeDragon => 'Dragón';

  @override
  String get typeDark => 'Siniestro';

  @override
  String get typeFairy => 'Hada';

  @override
  String get typeUnknown => 'Desconocido';

  @override
  String get languageMenuTooltip => 'Idioma';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageEnglish => 'English';
}
