import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pokedex/core/format/relative_age.dart';
import 'package:pokedex/l10n/app_localizations.dart';

void main() {
  late AppLocalizations l10n;
  final now = DateTime(2026, 12, 4, 12);

  setUpAll(() async {
    await initializeDateFormatting('es');
    await initializeDateFormatting('en');
    l10n = lookupAppLocalizations(const Locale('es'));
  });

  test('English ages use the English words and plurals', () {
    final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
    String enAgo(Duration elapsed) =>
        relativeAge(now.subtract(elapsed), now, en);

    expect(enAgo(Duration.zero), 'just now');
    expect(enAgo(const Duration(minutes: 1)), '1 minute ago');
    expect(enAgo(const Duration(hours: 2)), '2 hours ago');
    expect(enAgo(const Duration(hours: 30)), 'yesterday');
    expect(enAgo(const Duration(days: 3)), '3 days ago');
    expect(relativeAge(DateTime(2026, 1, 15, 9), now, en), '1/15/2026');
  });

  String ageAgo(Duration elapsed) =>
      relativeAge(now.subtract(elapsed), now, l10n);

  test('shows "recién" under one minute', () {
    expect(ageAgo(Duration.zero), 'recién');
    expect(ageAgo(const Duration(seconds: 59)), 'recién');
  });

  test('shows minutes from one minute up to one hour', () {
    expect(ageAgo(const Duration(minutes: 1)), 'hace 1 minuto');
    expect(ageAgo(const Duration(minutes: 5)), 'hace 5 minutos');
    expect(ageAgo(const Duration(minutes: 59, seconds: 59)), 'hace 59 minutos');
  });

  test('shows hours from one hour up to one day', () {
    expect(ageAgo(const Duration(hours: 1)), 'hace 1 hora');
    expect(ageAgo(const Duration(hours: 3)), 'hace 3 horas');
    expect(ageAgo(const Duration(hours: 23, minutes: 59)), 'hace 23 horas');
  });

  test('shows "ayer" from one day up to two days', () {
    expect(ageAgo(const Duration(days: 1)), 'ayer');
    expect(ageAgo(const Duration(days: 1, hours: 23)), 'ayer');
  });

  test('shows days from two up to seven days', () {
    expect(ageAgo(const Duration(days: 2)), 'hace 2 días');
    expect(ageAgo(const Duration(days: 7, hours: 23)), 'hace 7 días');
  });

  test('shows the date from eight days on', () {
    expect(
      relativeAge(now.subtract(const Duration(days: 8)), now, l10n),
      '26/11/2026',
    );
    expect(relativeAge(DateTime(2026, 1, 15, 9), now, l10n), '15/1/2026');
  });

  test('treats a fetch time in the future as "recién"', () {
    expect(relativeAge(now.add(const Duration(hours: 2)), now, l10n), 'recién');
  });
}
