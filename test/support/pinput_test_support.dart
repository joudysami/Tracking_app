import 'package:flutter/material.dart' as legacy;
import 'package:flutter/widgets.dart';

/// `pinput` 6.0.2 still imports the legacy `package:flutter/material.dart`
/// library. Its `Pinput` widget asserts that a legacy [Material] and legacy
/// [MaterialLocalizations] exist, which the app's `material_ui` tree does not
/// provide. Wrap Pinput subtrees in this scope so those assertions pass.
Widget withLegacyMaterialForPinput(Widget child) {
  return legacy.Material(
    type: legacy.MaterialType.transparency,
    child: legacy.Localizations(
      locale: const Locale('en'),
      delegates: const [
        legacy.DefaultMaterialLocalizations.delegate,
        legacy.DefaultWidgetsLocalizations.delegate,
      ],
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: child,
      ),
    ),
  );
}
