import 'package:intl/intl.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Antigüedad de un dato descargado, según la escala de D6.
///
/// [now] se recibe por parámetro para que sea testeable.
String relativeAge(DateTime fetchedAt, DateTime now, AppLocalizations l10n) {
  final elapsed = now.difference(fetchedAt);

  if (elapsed < const Duration(minutes: 1)) {
    return l10n.ageJustNow;
  }
  if (elapsed < const Duration(hours: 1)) {
    return l10n.ageMinutes(elapsed.inMinutes);
  }
  if (elapsed < const Duration(days: 1)) {
    return l10n.ageHours(elapsed.inHours);
  }
  if (elapsed < const Duration(days: 2)) {
    return l10n.ageYesterday;
  }
  if (elapsed < const Duration(days: 8)) {
    return l10n.ageDays(elapsed.inDays);
  }
  return DateFormat('d/M/yyyy', 'es_AR').format(fetchedAt);
}
