import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// Título de la app y de la barra superior.
  ///
  /// In es, this message translates to:
  /// **'Pokédex'**
  String get appTitle;

  /// No description provided for @retry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get retry;

  /// No description provided for @refresh.
  ///
  /// In es, this message translates to:
  /// **'Refrescar'**
  String get refresh;

  /// No description provided for @update.
  ///
  /// In es, this message translates to:
  /// **'Actualizar'**
  String get update;

  /// No description provided for @goToList.
  ///
  /// In es, this message translates to:
  /// **'Ir al listado'**
  String get goToList;

  /// No description provided for @endOfList.
  ///
  /// In es, this message translates to:
  /// **'Llegaste al final de la Pokédex'**
  String get endOfList;

  /// No description provided for @loadingMore.
  ///
  /// In es, this message translates to:
  /// **'Cargando más Pokémon'**
  String get loadingMore;

  /// No description provided for @loadMoreFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar más Pokémon'**
  String get loadMoreFailed;

  /// No description provided for @loadMoreOffline.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: no se pueden cargar más'**
  String get loadMoreOffline;

  /// No description provided for @emptyTitle.
  ///
  /// In es, this message translates to:
  /// **'No hay Pokémon para mostrar'**
  String get emptyTitle;

  /// No description provided for @errorNoConnectionTitle.
  ///
  /// In es, this message translates to:
  /// **'No hay conexión'**
  String get errorNoConnectionTitle;

  /// No description provided for @errorNoConnectionBody.
  ///
  /// In es, this message translates to:
  /// **'Revisá tu conexión y volvé a intentar.'**
  String get errorNoConnectionBody;

  /// No description provided for @errorUnexpectedTitle.
  ///
  /// In es, this message translates to:
  /// **'Algo salió mal'**
  String get errorUnexpectedTitle;

  /// No description provided for @errorUnexpectedBody.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar la Pokédex.'**
  String get errorUnexpectedBody;

  /// No description provided for @notFoundTitle.
  ///
  /// In es, this message translates to:
  /// **'Pokémon no encontrado'**
  String get notFoundTitle;

  /// No description provided for @notFoundBody.
  ///
  /// In es, this message translates to:
  /// **'Revisá el número o volvé al listado.'**
  String get notFoundBody;

  /// Franja fija bajo la barra superior cuando no hay red.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión, datos descargados {age}'**
  String offlineBanner(String age);

  /// No description provided for @connectionRestored.
  ///
  /// In es, this message translates to:
  /// **'Conexión restablecida'**
  String get connectionRestored;

  /// No description provided for @ageJustNow.
  ///
  /// In es, this message translates to:
  /// **'recién'**
  String get ageJustNow;

  /// No description provided for @ageMinutes.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{hace 1 minuto} other{hace {count} minutos}}'**
  String ageMinutes(int count);

  /// No description provided for @ageHours.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{hace 1 hora} other{hace {count} horas}}'**
  String ageHours(int count);

  /// No description provided for @ageYesterday.
  ///
  /// In es, this message translates to:
  /// **'ayer'**
  String get ageYesterday;

  /// No description provided for @ageDays.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, other{hace {count} días}}'**
  String ageDays(int count);

  /// No description provided for @sectionData.
  ///
  /// In es, this message translates to:
  /// **'Datos'**
  String get sectionData;

  /// No description provided for @sectionStats.
  ///
  /// In es, this message translates to:
  /// **'Estadísticas'**
  String get sectionStats;

  /// No description provided for @sectionAbilities.
  ///
  /// In es, this message translates to:
  /// **'Habilidades'**
  String get sectionAbilities;

  /// No description provided for @height.
  ///
  /// In es, this message translates to:
  /// **'Altura'**
  String get height;

  /// No description provided for @weight.
  ///
  /// In es, this message translates to:
  /// **'Peso'**
  String get weight;

  /// No description provided for @hiddenAbility.
  ///
  /// In es, this message translates to:
  /// **'Oculta'**
  String get hiddenAbility;

  /// Etiqueta accesible de cada ítem del listado.
  ///
  /// In es, this message translates to:
  /// **'{name}, número {number}'**
  String pokemonSemanticLabel(String name, String number);

  /// No description provided for @statHp.
  ///
  /// In es, this message translates to:
  /// **'PS'**
  String get statHp;

  /// No description provided for @statAttack.
  ///
  /// In es, this message translates to:
  /// **'Ataque'**
  String get statAttack;

  /// No description provided for @statDefense.
  ///
  /// In es, this message translates to:
  /// **'Defensa'**
  String get statDefense;

  /// No description provided for @statSpecialAttack.
  ///
  /// In es, this message translates to:
  /// **'Ataque Especial'**
  String get statSpecialAttack;

  /// No description provided for @statSpecialDefense.
  ///
  /// In es, this message translates to:
  /// **'Defensa Especial'**
  String get statSpecialDefense;

  /// No description provided for @statSpeed.
  ///
  /// In es, this message translates to:
  /// **'Velocidad'**
  String get statSpeed;

  /// No description provided for @typeNormal.
  ///
  /// In es, this message translates to:
  /// **'Normal'**
  String get typeNormal;

  /// No description provided for @typeFighting.
  ///
  /// In es, this message translates to:
  /// **'Lucha'**
  String get typeFighting;

  /// No description provided for @typeFlying.
  ///
  /// In es, this message translates to:
  /// **'Volador'**
  String get typeFlying;

  /// No description provided for @typePoison.
  ///
  /// In es, this message translates to:
  /// **'Veneno'**
  String get typePoison;

  /// No description provided for @typeGround.
  ///
  /// In es, this message translates to:
  /// **'Tierra'**
  String get typeGround;

  /// No description provided for @typeRock.
  ///
  /// In es, this message translates to:
  /// **'Roca'**
  String get typeRock;

  /// No description provided for @typeBug.
  ///
  /// In es, this message translates to:
  /// **'Bicho'**
  String get typeBug;

  /// No description provided for @typeGhost.
  ///
  /// In es, this message translates to:
  /// **'Fantasma'**
  String get typeGhost;

  /// No description provided for @typeSteel.
  ///
  /// In es, this message translates to:
  /// **'Acero'**
  String get typeSteel;

  /// No description provided for @typeFire.
  ///
  /// In es, this message translates to:
  /// **'Fuego'**
  String get typeFire;

  /// No description provided for @typeWater.
  ///
  /// In es, this message translates to:
  /// **'Agua'**
  String get typeWater;

  /// No description provided for @typeGrass.
  ///
  /// In es, this message translates to:
  /// **'Planta'**
  String get typeGrass;

  /// No description provided for @typeElectric.
  ///
  /// In es, this message translates to:
  /// **'Eléctrico'**
  String get typeElectric;

  /// No description provided for @typePsychic.
  ///
  /// In es, this message translates to:
  /// **'Psíquico'**
  String get typePsychic;

  /// No description provided for @typeIce.
  ///
  /// In es, this message translates to:
  /// **'Hielo'**
  String get typeIce;

  /// No description provided for @typeDragon.
  ///
  /// In es, this message translates to:
  /// **'Dragón'**
  String get typeDragon;

  /// No description provided for @typeDark.
  ///
  /// In es, this message translates to:
  /// **'Siniestro'**
  String get typeDark;

  /// No description provided for @typeFairy.
  ///
  /// In es, this message translates to:
  /// **'Hada'**
  String get typeFairy;

  /// No description provided for @typeUnknown.
  ///
  /// In es, this message translates to:
  /// **'Desconocido'**
  String get typeUnknown;

  /// No description provided for @languageMenuTooltip.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get languageMenuTooltip;

  /// No description provided for @languageSpanish.
  ///
  /// In es, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// No description provided for @languageEnglish.
  ///
  /// In es, this message translates to:
  /// **'English'**
  String get languageEnglish;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
