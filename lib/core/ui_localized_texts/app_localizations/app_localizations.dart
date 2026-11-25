import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pl.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'app_localizations/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('pl'),
  ];

  /// No description provided for @ok.
  ///
  /// In pl, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @yes.
  ///
  /// In pl, this message translates to:
  /// **'Tak'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In pl, this message translates to:
  /// **'Nie'**
  String get no;

  /// No description provided for @cancel.
  ///
  /// In pl, this message translates to:
  /// **'Anuluj'**
  String get cancel;

  /// No description provided for @dialog_title_error.
  ///
  /// In pl, this message translates to:
  /// **'Błąd'**
  String get dialog_title_error;

  /// No description provided for @error.
  ///
  /// In pl, this message translates to:
  /// **'Błąd'**
  String get error;

  /// No description provided for @saved_limits.
  ///
  /// In pl, this message translates to:
  /// **'Zapisane limity'**
  String get saved_limits;

  /// No description provided for @upper_limit.
  ///
  /// In pl, this message translates to:
  /// **'Górny limit'**
  String get upper_limit;

  /// No description provided for @lower_limit.
  ///
  /// In pl, this message translates to:
  /// **'Dolny limit'**
  String get lower_limit;

  /// No description provided for @button_save_limits.
  ///
  /// In pl, this message translates to:
  /// **'Zapisz limity'**
  String get button_save_limits;

  /// No description provided for @button_start.
  ///
  /// In pl, this message translates to:
  /// **'Start'**
  String get button_start;

  /// No description provided for @button_stop.
  ///
  /// In pl, this message translates to:
  /// **'Stop'**
  String get button_stop;

  /// No description provided for @ble_permission_missing.
  ///
  /// In pl, this message translates to:
  /// **'Brak uprawnień do obsługi Bluetooth'**
  String get ble_permission_missing;

  /// No description provided for @error_ble_connection_failed.
  ///
  /// In pl, this message translates to:
  /// **'Połączenie Bluetooth nie udało się'**
  String get error_ble_connection_failed;

  /// No description provided for @ble_disconnected.
  ///
  /// In pl, this message translates to:
  /// **'Połączenie Bluetooth zostało przerwane'**
  String get ble_disconnected;

  /// No description provided for @button_start_discovering_sensors.
  ///
  /// In pl, this message translates to:
  /// **'Szukaj czujników tętna'**
  String get button_start_discovering_sensors;

  /// No description provided for @button_stop_discovering_sensors.
  ///
  /// In pl, this message translates to:
  /// **'Przerwij szukanie czujników tętna'**
  String get button_stop_discovering_sensors;

  /// No description provided for @button_nav_limits.
  ///
  /// In pl, this message translates to:
  /// **'Pokaż tętno'**
  String get button_nav_limits;

  /// No description provided for @failed_to_stop_monitoring.
  ///
  /// In pl, this message translates to:
  /// **'Nie udało się przerwać monitorowania pulsu'**
  String get failed_to_stop_monitoring;

  /// No description provided for @limits_not_set.
  ///
  /// In pl, this message translates to:
  /// **'Ustaw limity tętna'**
  String get limits_not_set;

  /// No description provided for @button_show_sensors.
  ///
  /// In pl, this message translates to:
  /// **'Pokaż listę czujników'**
  String get button_show_sensors;

  /// No description provided for @battery_level_unknown.
  ///
  /// In pl, this message translates to:
  /// **'Stan baterii nieznany'**
  String get battery_level_unknown;

  /// No description provided for @battery.
  ///
  /// In pl, this message translates to:
  /// **'Bateria'**
  String get battery;

  /// No description provided for @connect_heart_rate_monitor.
  ///
  /// In pl, this message translates to:
  /// **'Połącz czujnik tętna'**
  String get connect_heart_rate_monitor;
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
      <String>['en', 'pl'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pl':
      return AppLocalizationsPl();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
