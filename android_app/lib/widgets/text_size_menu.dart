import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/app_settings.dart';

/// Menu entries for the size of lesson text.
List<PopupMenuEntry<VoidCallback>> textSizeMenuItems(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final settings = AppSettings.instance;
  final labels = [
    l10n.fontSizeSmall,
    l10n.fontSizeNormal,
    l10n.fontSizeLarge,
    l10n.fontSizeExtraLarge,
  ];
  return [
    PopupMenuItem(
      enabled: false,
      height: 32,
      child: Text(l10n.textSize,
          style: Theme.of(context).textTheme.labelMedium),
    ),
    for (final (i, scale) in AppSettings.textScales.indexed)
      CheckedPopupMenuItem(
        value: () => settings.setTextScale(scale),
        checked: settings.textScale == scale,
        height: 40,
        child: Text(labels[i]),
      ),
  ];
}
