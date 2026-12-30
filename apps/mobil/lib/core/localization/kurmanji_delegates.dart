import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_language.dart';

/// Flutter'ın hazır metinlerinde Kürtçe yoktur. Sık görünenler burada
/// çevrilir, kalanlar Türkçe gösterilir.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  _KurmanjiMaterialDelegate(),
  _TurkishForKurmanji<CupertinoLocalizations>(
    GlobalCupertinoLocalizations.delegate,
  ),
  _TurkishForKurmanji<WidgetsLocalizations>(
    GlobalWidgetsLocalizations.delegate,
  ),
  ...GlobalMaterialLocalizations.delegates,
];

/// Dil Kürtçeyken [_source] metinlerinin Türkçesini verir.
class _TurkishForKurmanji<T> extends LocalizationsDelegate<T> {
  const _TurkishForKurmanji(this._source);

  final LocalizationsDelegate<T> _source;

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == AppLanguage.kurmanji.code;

  @override
  Future<T> load(Locale locale) => _source.load(AppLanguage.turkish.locale);

  @override
  bool shouldReload(_TurkishForKurmanji<T> old) => false;
}

class _KurmanjiMaterialDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _KurmanjiMaterialDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == AppLanguage.kurmanji.code;

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      // Türkçe tarih biçimleri bu yüklemeyle hazırlanır.
      GlobalMaterialLocalizations.delegate
          .load(AppLanguage.turkish.locale)
          .then((_) => _KurmanjiMaterial());

  @override
  bool shouldReload(_KurmanjiMaterialDelegate old) => false;
}

class _KurmanjiMaterial extends MaterialLocalizationTr {
  _KurmanjiMaterial()
      : super(
          fullYearFormat: intl.DateFormat.y(_tr),
          compactDateFormat: intl.DateFormat.yMd(_tr),
          shortDateFormat: intl.DateFormat.yMMMd(_tr),
          mediumDateFormat: intl.DateFormat.MMMEd(_tr),
          longDateFormat: intl.DateFormat.yMMMMEEEEd(_tr),
          yearMonthFormat: intl.DateFormat.yMMMM(_tr),
          shortMonthDayFormat: intl.DateFormat.MMMd(_tr),
          decimalFormat: intl.NumberFormat.decimalPattern(_tr),
          twoDigitZeroPaddedFormat: intl.NumberFormat('00', _tr),
        );

  static const String _tr = 'tr';

  @override
  String get backButtonTooltip => 'Vegere';

  @override
  String get cancelButtonLabel => 'Betal bike';

  @override
  String get closeButtonLabel => 'Bigire';

  @override
  String get closeButtonTooltip => 'Bigire';

  @override
  String get copyButtonLabel => 'Kopî bike';

  @override
  String get cutButtonLabel => 'Jê bike';

  @override
  String get okButtonLabel => 'Baş e';

  @override
  String get pasteButtonLabel => 'Pê ve bike';

  @override
  String get refreshIndicatorSemanticLabel => 'Nû bike';

  @override
  String get searchFieldLabel => 'Lê bigere';

  @override
  String get selectAllButtonLabel => 'Hemûyan hilbijêre';
}
