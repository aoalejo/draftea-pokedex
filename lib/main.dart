import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:pokedex/app/bootstrap.dart';

/// Con `--dart-define=E2E=true` (build web del harness, D19) activa la semántica
/// para que Playwright encuentre los elementos por rol y etiqueta.
Future<void> main() async {
  if (const bool.fromEnvironment('E2E')) {
    WidgetsFlutterBinding.ensureInitialized();
    SemanticsBinding.instance.ensureSemantics();
  }
  await bootstrap();
}
