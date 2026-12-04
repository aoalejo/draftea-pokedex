import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';

/// Idioma vigente de la app: `es` o `en`.
class LocaleState extends Equatable {
  const LocaleState(this.locale);

  final Locale locale;

  @override
  List<Object?> get props => <Object?>[locale];
}
