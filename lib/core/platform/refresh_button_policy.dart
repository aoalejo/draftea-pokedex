import 'package:flutter/foundation.dart';

/// En web y escritorio no hay gesto de deslizar: el refresco va como botón en
/// la barra superior (FR-030, D5).
bool showsRefreshButton() {
  if (kIsWeb) return true;
  return switch (defaultTargetPlatform) {
    TargetPlatform.macOS ||
    TargetPlatform.windows ||
    TargetPlatform.linux => true,
    _ => false,
  };
}
