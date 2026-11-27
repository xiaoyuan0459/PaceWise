import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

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
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Run AI'**
  String get appTitle;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get navCompare;

  /// No description provided for @navRaces.
  ///
  /// In en, this message translates to:
  /// **'Races'**
  String get navRaces;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @noTrainingData.
  ///
  /// In en, this message translates to:
  /// **'No training data yet'**
  String get noTrainingData;

  /// No description provided for @connectZepp.
  ///
  /// In en, this message translates to:
  /// **'Connect Zepp'**
  String get connectZepp;

  /// No description provided for @currentPower.
  ///
  /// In en, this message translates to:
  /// **'Current power'**
  String get currentPower;

  /// No description provided for @distance30d.
  ///
  /// In en, this message translates to:
  /// **'30-day distance'**
  String get distance30d;

  /// No description provided for @averagePace.
  ///
  /// In en, this message translates to:
  /// **'Average pace'**
  String get averagePace;

  /// No description provided for @metricNoData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get metricNoData;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @localOnly.
  ///
  /// In en, this message translates to:
  /// **'Your data stays on this device'**
  String get localOnly;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @window30.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get window30;

  /// No description provided for @window90.
  ///
  /// In en, this message translates to:
  /// **'90 days'**
  String get window90;

  /// No description provided for @window180.
  ///
  /// In en, this message translates to:
  /// **'180 days'**
  String get window180;

  /// No description provided for @analysisReady.
  ///
  /// In en, this message translates to:
  /// **'Analysis engine ready'**
  String get analysisReady;

  /// No description provided for @waitingForBridge.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the Flutter–Rust bridge'**
  String get waitingForBridge;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncing;

  /// No description provided for @syncDone.
  ///
  /// In en, this message translates to:
  /// **'Sync complete'**
  String get syncDone;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed'**
  String get syncFailed;

  /// No description provided for @syncWindow90.
  ///
  /// In en, this message translates to:
  /// **'Last 90 days'**
  String get syncWindow90;

  /// No description provided for @settingsNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get settingsNotConnected;

  /// No description provided for @accountConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get accountConnected;

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsData;

  /// No description provided for @settingsDataDir.
  ///
  /// In en, this message translates to:
  /// **'Data folder'**
  String get settingsDataDir;

  /// No description provided for @settingsAppData.
  ///
  /// In en, this message translates to:
  /// **'App data'**
  String get settingsAppData;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacy;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @raceEmpty.
  ///
  /// In en, this message translates to:
  /// **'No race plans yet'**
  String get raceEmpty;

  /// No description provided for @raceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add race'**
  String get raceAdd;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @last30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get last30Days;

  /// No description provided for @vsPrevious.
  ///
  /// In en, this message translates to:
  /// **'vs previous'**
  String get vsPrevious;

  /// No description provided for @powerTrend.
  ///
  /// In en, this message translates to:
  /// **'Current power trend'**
  String get powerTrend;

  /// No description provided for @viewComparison.
  ///
  /// In en, this message translates to:
  /// **'View comparison'**
  String get viewComparison;

  /// No description provided for @recentTraining.
  ///
  /// In en, this message translates to:
  /// **'Recent training'**
  String get recentTraining;

  /// No description provided for @recentTrainingNote.
  ///
  /// In en, this message translates to:
  /// **'Latest synced workouts · tap for details'**
  String get recentTrainingNote;

  /// No description provided for @workoutTypeRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get workoutTypeRun;

  /// No description provided for @workoutTypeTrailRun.
  ///
  /// In en, this message translates to:
  /// **'Trail run'**
  String get workoutTypeTrailRun;

  /// No description provided for @workoutTypeTreadmill.
  ///
  /// In en, this message translates to:
  /// **'Treadmill'**
  String get workoutTypeTreadmill;

  /// No description provided for @workoutTypeWalk.
  ///
  /// In en, this message translates to:
  /// **'Walk'**
  String get workoutTypeWalk;

  /// No description provided for @workoutTypeRide.
  ///
  /// In en, this message translates to:
  /// **'Ride'**
  String get workoutTypeRide;

  /// No description provided for @workoutTypeSwim.
  ///
  /// In en, this message translates to:
  /// **'Swim'**
  String get workoutTypeSwim;

  /// No description provided for @workoutTypeStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get workoutTypeStrength;

  /// No description provided for @workoutTypeHike.
  ///
  /// In en, this message translates to:
  /// **'Hike'**
  String get workoutTypeHike;

  /// No description provided for @workoutsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} workouts'**
  String workoutsCount(int count);

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your data stays on this device'**
  String get privacyTitle;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'Training data is stored locally. Watch data is read from the official Zepp API only when you tap sync — never in the background, and raw health data is never uploaded.'**
  String get privacyBody;

  /// No description provided for @privacyOk.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get privacyOk;

  /// No description provided for @privacySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacySectionTitle;

  /// No description provided for @privacySectionBody.
  ///
  /// In en, this message translates to:
  /// **'Training data stays on this device. Sync reads incremental data from the official Zepp API only when you start it; nothing is uploaded in the background.'**
  String get privacySectionBody;

  /// No description provided for @syncNotAuthorized.
  ///
  /// In en, this message translates to:
  /// **'Connect your Zepp account before syncing'**
  String get syncNotAuthorized;

  /// No description provided for @syncWindowFirst.
  ///
  /// In en, this message translates to:
  /// **'First sync: last 365 days'**
  String get syncWindowFirst;

  /// No description provided for @syncWindowLater.
  ///
  /// In en, this message translates to:
  /// **'Sync last 180 days'**
  String get syncWindowLater;

  /// No description provided for @syncWindow180Short.
  ///
  /// In en, this message translates to:
  /// **'Last 180 days'**
  String get syncWindow180Short;

  /// No description provided for @syncWindowIncremental.
  ///
  /// In en, this message translates to:
  /// **'Incremental'**
  String get syncWindowIncremental;

  /// No description provided for @lastSyncAt.
  ///
  /// In en, this message translates to:
  /// **'Last sync {time}'**
  String lastSyncAt(String time);

  /// No description provided for @neverSynced.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get neverSynced;

  /// No description provided for @metricPower.
  ///
  /// In en, this message translates to:
  /// **'Current power'**
  String get metricPower;

  /// No description provided for @metricDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get metricDistance;

  /// No description provided for @metricPace.
  ///
  /// In en, this message translates to:
  /// **'Average pace'**
  String get metricPace;

  /// No description provided for @metricLoad.
  ///
  /// In en, this message translates to:
  /// **'Training load'**
  String get metricLoad;

  /// No description provided for @metricRecovery.
  ///
  /// In en, this message translates to:
  /// **'Recovery'**
  String get metricRecovery;

  /// No description provided for @metricPowerInfo.
  ///
  /// In en, this message translates to:
  /// **'Current power is the 42-day rolling average of each workout\'s instant power, based on heart rate and stable segments. Result power blends recent best efforts across distances; they serve different purposes.'**
  String get metricPowerInfo;

  /// No description provided for @metricDistanceInfo.
  ///
  /// In en, this message translates to:
  /// **'Total running distance (road, trail and treadmill) in the selected window.'**
  String get metricDistanceInfo;

  /// No description provided for @metricPaceInfo.
  ///
  /// In en, this message translates to:
  /// **'Distance-weighted average pace from moving time. Lower is better.'**
  String get metricPaceInfo;

  /// No description provided for @metricLoadInfo.
  ///
  /// In en, this message translates to:
  /// **'TRIMP accumulated from heart rate and duration; the weekly average is mapped to 0–1000.'**
  String get metricLoadInfo;

  /// No description provided for @metricRecoveryInfo.
  ///
  /// In en, this message translates to:
  /// **'Share of days with a fully recovered score in the selected window.'**
  String get metricRecoveryInfo;

  /// No description provided for @metricInfoAction.
  ///
  /// In en, this message translates to:
  /// **'Metric details'**
  String get metricInfoAction;

  /// No description provided for @thisPeriod.
  ///
  /// In en, this message translates to:
  /// **'This period'**
  String get thisPeriod;

  /// No description provided for @previousPeriod.
  ///
  /// In en, this message translates to:
  /// **'Previous period'**
  String get previousPeriod;

  /// No description provided for @deltaUp.
  ///
  /// In en, this message translates to:
  /// **'up {value}'**
  String deltaUp(String value);

  /// No description provided for @deltaDown.
  ///
  /// In en, this message translates to:
  /// **'down {value}'**
  String deltaDown(String value);

  /// No description provided for @deltaMore.
  ///
  /// In en, this message translates to:
  /// **'{value} more'**
  String deltaMore(String value);

  /// No description provided for @deltaLess.
  ///
  /// In en, this message translates to:
  /// **'{value} less'**
  String deltaLess(String value);

  /// No description provided for @deltaFaster.
  ///
  /// In en, this message translates to:
  /// **'{value}s faster'**
  String deltaFaster(String value);

  /// No description provided for @deltaSlower.
  ///
  /// In en, this message translates to:
  /// **'{value}s slower'**
  String deltaSlower(String value);

  /// No description provided for @deltaFlat.
  ///
  /// In en, this message translates to:
  /// **'flat'**
  String get deltaFlat;

  /// No description provided for @deltaUnknown.
  ///
  /// In en, this message translates to:
  /// **'not comparable'**
  String get deltaUnknown;

  /// No description provided for @insightTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart insight'**
  String get insightTitle;

  /// No description provided for @insightPower.
  ///
  /// In en, this message translates to:
  /// **'Power {value}, {change} vs the previous period.'**
  String insightPower(String value, String change);

  /// No description provided for @insightDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance {value} km, {change} vs the previous period.'**
  String insightDistance(String value, String change);

  /// No description provided for @insightPace.
  ///
  /// In en, this message translates to:
  /// **'Average pace {value}/km, {change} vs the previous period.'**
  String insightPace(String value, String change);

  /// No description provided for @insightRace.
  ///
  /// In en, this message translates to:
  /// **'{days} days until {name}; target pace {pace}/km.'**
  String insightRace(int days, String name, String pace);

  /// No description provided for @insightNoRace.
  ///
  /// In en, this message translates to:
  /// **'No upcoming race yet. Add one to connect training with a goal.'**
  String get insightNoRace;

  /// No description provided for @insightEmpty.
  ///
  /// In en, this message translates to:
  /// **'Sync your training data to see this period compared with the last.'**
  String get insightEmpty;

  /// No description provided for @expand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get expand;

  /// No description provided for @collapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get collapse;

  /// No description provided for @dataIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete data'**
  String get dataIncomplete;

  /// No description provided for @calibratedUnits.
  ///
  /// In en, this message translates to:
  /// **'Units are normalized before comparison.'**
  String get calibratedUnits;

  /// No description provided for @weeklyAverage.
  ///
  /// In en, this message translates to:
  /// **'Weekly avg'**
  String get weeklyAverage;

  /// No description provided for @fullyRecovered.
  ///
  /// In en, this message translates to:
  /// **'Fully recovered'**
  String get fullyRecovered;

  /// No description provided for @loadEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get loadEasy;

  /// No description provided for @loadModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get loadModerate;

  /// No description provided for @loadHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get loadHard;

  /// No description provided for @raceName.
  ///
  /// In en, this message translates to:
  /// **'Race name'**
  String get raceName;

  /// No description provided for @raceDate.
  ///
  /// In en, this message translates to:
  /// **'Race date'**
  String get raceDate;

  /// No description provided for @raceDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get raceDistance;

  /// No description provided for @raceTargetPace.
  ///
  /// In en, this message translates to:
  /// **'Target pace'**
  String get raceTargetPace;

  /// No description provided for @raceNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. City Marathon'**
  String get raceNameHint;

  /// No description provided for @raceDistanceHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 42.195'**
  String get raceDistanceHint;

  /// No description provided for @racePaceHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 4:30'**
  String get racePaceHint;

  /// No description provided for @raceNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New race plan'**
  String get raceNewTitle;

  /// No description provided for @raceEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit race plan'**
  String get raceEditTitle;

  /// No description provided for @raceSaved.
  ///
  /// In en, this message translates to:
  /// **'Race plan saved'**
  String get raceSaved;

  /// No description provided for @raceDeleted.
  ///
  /// In en, this message translates to:
  /// **'Race plan deleted'**
  String get raceDeleted;

  /// No description provided for @raceDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this race plan?'**
  String get raceDeleteTitle;

  /// No description provided for @raceDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get raceDeleteBody;

  /// No description provided for @raceEnded.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get raceEnded;

  /// No description provided for @raceToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get raceToday;

  /// No description provided for @raceDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days} days to go'**
  String raceDaysLeft(int days);

  /// No description provided for @raceReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get raceReview;

  /// No description provided for @raceReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Race review'**
  String get raceReviewTitle;

  /// No description provided for @raceReviewTargetPace.
  ///
  /// In en, this message translates to:
  /// **'Target pace'**
  String get raceReviewTargetPace;

  /// No description provided for @raceReviewActualPace.
  ///
  /// In en, this message translates to:
  /// **'Race-day pace'**
  String get raceReviewActualPace;

  /// No description provided for @raceReviewActualDistance.
  ///
  /// In en, this message translates to:
  /// **'Race-day distance'**
  String get raceReviewActualDistance;

  /// No description provided for @raceReviewNoRecord.
  ///
  /// In en, this message translates to:
  /// **'No workout found on race day.'**
  String get raceReviewNoRecord;

  /// No description provided for @raceReviewFaster.
  ///
  /// In en, this message translates to:
  /// **'{value}s faster than target'**
  String raceReviewFaster(String value);

  /// No description provided for @raceReviewSlower.
  ///
  /// In en, this message translates to:
  /// **'{value}s slower than target'**
  String raceReviewSlower(String value);

  /// No description provided for @raceReviewEven.
  ///
  /// In en, this message translates to:
  /// **'Matched the target'**
  String get raceReviewEven;

  /// No description provided for @raceNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a name of 1–30 characters.'**
  String get raceNameInvalid;

  /// No description provided for @raceDateInvalid.
  ///
  /// In en, this message translates to:
  /// **'The date cannot be earlier than today.'**
  String get raceDateInvalid;

  /// No description provided for @raceDistanceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a distance between 0.1 and 100 km.'**
  String get raceDistanceInvalid;

  /// No description provided for @racePaceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use X:XX, for example 4:30.'**
  String get racePaceInvalid;

  /// No description provided for @accountConnectedAs.
  ///
  /// In en, this message translates to:
  /// **'Connected as {name}'**
  String accountConnectedAs(String name);

  /// No description provided for @accountNeedsReauth.
  ///
  /// In en, this message translates to:
  /// **'Authorization expired — reconnect'**
  String get accountNeedsReauth;

  /// No description provided for @accountDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get accountDisconnect;

  /// No description provided for @accountDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get accountDisconnected;

  /// No description provided for @authStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start authorization. Try again.'**
  String get authStartFailed;

  /// No description provided for @accountDisconnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Disconnect Zepp account?'**
  String get accountDisconnectTitle;

  /// No description provided for @accountDisconnectBody.
  ///
  /// In en, this message translates to:
  /// **'You can no longer sync training data. Existing data stays on this device.'**
  String get accountDisconnectBody;

  /// No description provided for @authWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for browser authorization…'**
  String get authWaiting;

  /// No description provided for @authHint.
  ///
  /// In en, this message translates to:
  /// **'Complete authorization in the browser, then return to the app.'**
  String get authHint;

  /// No description provided for @authOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser. Copy the link and open it manually.'**
  String get authOpenFailed;

  /// No description provided for @authCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get authCopyLink;

  /// No description provided for @authLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get authLinkCopied;

  /// No description provided for @authSuccess.
  ///
  /// In en, this message translates to:
  /// **'Account connected'**
  String get authSuccess;

  /// No description provided for @authDenied.
  ///
  /// In en, this message translates to:
  /// **'Authorization was denied'**
  String get authDenied;

  /// No description provided for @authExpired.
  ///
  /// In en, this message translates to:
  /// **'Authorization expired. Try again.'**
  String get authExpired;

  /// No description provided for @authFailed.
  ///
  /// In en, this message translates to:
  /// **'Authorization failed. Try again.'**
  String get authFailed;

  /// No description provided for @performancePowerEmpty.
  ///
  /// In en, this message translates to:
  /// **'Run a valid effort from 3K to marathon to see result power.'**
  String get performancePowerEmpty;

  /// No description provided for @performanceWindowNote.
  ///
  /// In en, this message translates to:
  /// **'Last 180 days vs previous 180 days'**
  String get performanceWindowNote;

  /// No description provided for @powerEstimated.
  ///
  /// In en, this message translates to:
  /// **'HR estimate'**
  String get powerEstimated;

  /// No description provided for @performanceBasis.
  ///
  /// In en, this message translates to:
  /// **'Based on {distance} in {time}'**
  String performanceBasis(String distance, String time);

  /// No description provided for @racePredictions.
  ///
  /// In en, this message translates to:
  /// **'Race predictions'**
  String get racePredictions;

  /// No description provided for @racePredictionNote.
  ///
  /// In en, this message translates to:
  /// **'Equivalent times from recent results and the Daniels / Riegel models.'**
  String get racePredictionNote;

  /// No description provided for @racePredictionBasis.
  ///
  /// In en, this message translates to:
  /// **'Based on {basis}'**
  String racePredictionBasis(String basis);

  /// No description provided for @racePredictionModelInfo.
  ///
  /// In en, this message translates to:
  /// **'A recent result at the same distance comes first. Otherwise Daniels VDOT is used, and half/marathon predictions take the slower of Daniels and Riegel. The range reflects evidence freshness; it is not a guarantee.'**
  String get racePredictionModelInfo;

  /// No description provided for @racePredictionSourceRace.
  ///
  /// In en, this message translates to:
  /// **'Race result'**
  String get racePredictionSourceRace;

  /// No description provided for @racePredictionSourceRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent effort'**
  String get racePredictionSourceRecent;

  /// No description provided for @racePredictionSourceModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get racePredictionSourceModel;

  /// No description provided for @predictionDistanceColumn.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get predictionDistanceColumn;

  /// No description provided for @predictionTimeColumn.
  ///
  /// In en, this message translates to:
  /// **'Predicted time'**
  String get predictionTimeColumn;

  /// No description provided for @predictionPaceColumn.
  ///
  /// In en, this message translates to:
  /// **'Pace'**
  String get predictionPaceColumn;

  /// No description provided for @predictionConfidenceColumn.
  ///
  /// In en, this message translates to:
  /// **'Confidence'**
  String get predictionConfidenceColumn;

  /// No description provided for @predictionRange.
  ///
  /// In en, this message translates to:
  /// **'Range {range}'**
  String predictionRange(String range);

  /// No description provided for @predictionBasisTitle.
  ///
  /// In en, this message translates to:
  /// **'Basis'**
  String get predictionBasisTitle;

  /// No description provided for @performancePowerTrend.
  ///
  /// In en, this message translates to:
  /// **'Result power trend'**
  String get performancePowerTrend;

  /// No description provided for @racePowerHr.
  ///
  /// In en, this message translates to:
  /// **'HR power'**
  String get racePowerHr;

  /// No description provided for @racePowerResult.
  ///
  /// In en, this message translates to:
  /// **'Result power'**
  String get racePowerResult;

  /// No description provided for @racePrediction5K.
  ///
  /// In en, this message translates to:
  /// **'5K'**
  String get racePrediction5K;

  /// No description provided for @racePrediction10K.
  ///
  /// In en, this message translates to:
  /// **'10K'**
  String get racePrediction10K;

  /// No description provided for @racePredictionHalf.
  ///
  /// In en, this message translates to:
  /// **'Half marathon'**
  String get racePredictionHalf;

  /// No description provided for @racePredictionMarathon.
  ///
  /// In en, this message translates to:
  /// **'Marathon'**
  String get racePredictionMarathon;

  /// No description provided for @racePredictionEmpty.
  ///
  /// In en, this message translates to:
  /// **'Run a valid effort from 3K to marathon to unlock race predictions.'**
  String get racePredictionEmpty;

  /// No description provided for @workoutDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Workout details'**
  String get workoutDetailTitle;

  /// No description provided for @instantPower.
  ///
  /// In en, this message translates to:
  /// **'Instant power'**
  String get instantPower;

  /// No description provided for @instantPowerInfo.
  ///
  /// In en, this message translates to:
  /// **'Estimated from this workout\'s stable-segment pace, heart rate and grade. It reflects that day only.'**
  String get instantPowerInfo;

  /// No description provided for @instantPowerEmpty.
  ///
  /// In en, this message translates to:
  /// **'Not enough stable segments to estimate instant power for this workout.'**
  String get instantPowerEmpty;

  /// No description provided for @instantPowerStable.
  ///
  /// In en, this message translates to:
  /// **'Stable {time}'**
  String instantPowerStable(String time);

  /// No description provided for @instantPowerConfidence.
  ///
  /// In en, this message translates to:
  /// **'Confidence {level}'**
  String instantPowerConfidence(String level);

  /// No description provided for @confidenceHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get confidenceHigh;

  /// No description provided for @confidenceMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get confidenceMedium;

  /// No description provided for @confidenceLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get confidenceLow;

  /// No description provided for @racePower.
  ///
  /// In en, this message translates to:
  /// **'Result power'**
  String get racePower;

  /// No description provided for @racePowerInfo.
  ///
  /// In en, this message translates to:
  /// **'A Daniels VDOT blended from your best efforts at each distance in the last 180 days, weighted toward recent 5K–10K evidence.'**
  String get racePowerInfo;

  /// No description provided for @personalRecords.
  ///
  /// In en, this message translates to:
  /// **'Personal records'**
  String get personalRecords;

  /// No description provided for @personalRecordsNote.
  ///
  /// In en, this message translates to:
  /// **'Fastest efforts found in your local workouts.'**
  String get personalRecordsNote;

  /// No description provided for @personalRecordEmpty.
  ///
  /// In en, this message translates to:
  /// **'No qualifying effort yet'**
  String get personalRecordEmpty;

  /// No description provided for @personalRecordSecond.
  ///
  /// In en, this message translates to:
  /// **'2nd {time}'**
  String personalRecordSecond(String time);

  /// No description provided for @personalRecordRace.
  ///
  /// In en, this message translates to:
  /// **'Race result'**
  String get personalRecordRace;

  /// No description provided for @personalRecordWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch record'**
  String get personalRecordWatch;

  /// No description provided for @recordDistance5K.
  ///
  /// In en, this message translates to:
  /// **'5K'**
  String get recordDistance5K;

  /// No description provided for @recordDistance10K.
  ///
  /// In en, this message translates to:
  /// **'10K'**
  String get recordDistance10K;

  /// No description provided for @recordDistanceHalf.
  ///
  /// In en, this message translates to:
  /// **'Half marathon'**
  String get recordDistanceHalf;

  /// No description provided for @recordDistanceMarathon.
  ///
  /// In en, this message translates to:
  /// **'Marathon'**
  String get recordDistanceMarathon;

  /// No description provided for @paceZones.
  ///
  /// In en, this message translates to:
  /// **'Training pace zones'**
  String get paceZones;

  /// No description provided for @paceZonesNote.
  ///
  /// In en, this message translates to:
  /// **'Daniels intensities derived from result power, falling back to HR current power when there is no result evidence. Ranges are for guidance.'**
  String get paceZonesNote;

  /// No description provided for @paceZonesBasis.
  ///
  /// In en, this message translates to:
  /// **'Based on HR current power {power}'**
  String paceZonesBasis(String power);

  /// No description provided for @paceZonesRaceBasis.
  ///
  /// In en, this message translates to:
  /// **'Based on result power {power}'**
  String paceZonesRaceBasis(String power);

  /// No description provided for @paceZonesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Sync more workouts to unlock pace zones.'**
  String get paceZonesEmpty;

  /// No description provided for @paceZoneEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy E'**
  String get paceZoneEasy;

  /// No description provided for @paceZoneMarathon.
  ///
  /// In en, this message translates to:
  /// **'Marathon M'**
  String get paceZoneMarathon;

  /// No description provided for @paceZoneThreshold.
  ///
  /// In en, this message translates to:
  /// **'Threshold T'**
  String get paceZoneThreshold;

  /// No description provided for @paceZoneAnaerobic.
  ///
  /// In en, this message translates to:
  /// **'Anaerobic A'**
  String get paceZoneAnaerobic;

  /// No description provided for @paceZoneInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval I'**
  String get paceZoneInterval;

  /// No description provided for @paceZoneRepetition.
  ///
  /// In en, this message translates to:
  /// **'Repetition R'**
  String get paceZoneRepetition;

  /// No description provided for @loadState.
  ///
  /// In en, this message translates to:
  /// **'Training state'**
  String get loadState;

  /// No description provided for @loadStateFitness.
  ///
  /// In en, this message translates to:
  /// **'Fitness'**
  String get loadStateFitness;

  /// No description provided for @loadStateFatigue.
  ///
  /// In en, this message translates to:
  /// **'Fatigue'**
  String get loadStateFatigue;

  /// No description provided for @loadStateForm.
  ///
  /// In en, this message translates to:
  /// **'Form'**
  String get loadStateForm;

  /// No description provided for @loadStateReady.
  ///
  /// In en, this message translates to:
  /// **'Race-ready'**
  String get loadStateReady;

  /// No description provided for @loadStateNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal training'**
  String get loadStateNormal;

  /// No description provided for @loadStateTired.
  ///
  /// In en, this message translates to:
  /// **'High fatigue'**
  String get loadStateTired;

  /// No description provided for @loadStateEmpty.
  ///
  /// In en, this message translates to:
  /// **'No load data yet.'**
  String get loadStateEmpty;

  /// No description provided for @loadStateInfo.
  ///
  /// In en, this message translates to:
  /// **'Fitness and fatigue follow the Banister model; form = fitness − fatigue.'**
  String get loadStateInfo;

  /// No description provided for @formTrend.
  ///
  /// In en, this message translates to:
  /// **'Form trend'**
  String get formTrend;

  /// No description provided for @allWorkouts.
  ///
  /// In en, this message translates to:
  /// **'All workouts'**
  String get allWorkouts;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load workouts. Try again.'**
  String get loadFailed;

  /// No description provided for @noMoreWorkouts.
  ///
  /// In en, this message translates to:
  /// **'No more workouts'**
  String get noMoreWorkouts;

  /// No description provided for @workoutListEmpty.
  ///
  /// In en, this message translates to:
  /// **'No workouts yet.'**
  String get workoutListEmpty;

  /// No description provided for @hrZones.
  ///
  /// In en, this message translates to:
  /// **'Heart rate zones'**
  String get hrZones;

  /// No description provided for @hrZonesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No heart rate zone data.'**
  String get hrZonesEmpty;

  /// No description provided for @detailSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get detailSummary;

  /// No description provided for @detailSplits.
  ///
  /// In en, this message translates to:
  /// **'Splits'**
  String get detailSplits;

  /// No description provided for @detailRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get detailRoute;

  /// No description provided for @detailShowMap.
  ///
  /// In en, this message translates to:
  /// **'Show map'**
  String get detailShowMap;

  /// No description provided for @detailMapPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Map tiles are loaded from OpenStreetMap only after you tap Show map.'**
  String get detailMapPrivacy;

  /// No description provided for @detailNoRoute.
  ///
  /// In en, this message translates to:
  /// **'This workout has no GPS route.'**
  String get detailNoRoute;

  /// No description provided for @detailNoSplits.
  ///
  /// In en, this message translates to:
  /// **'No kilometer splits recorded.'**
  String get detailNoSplits;

  /// No description provided for @detailDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get detailDistance;

  /// No description provided for @detailDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get detailDuration;

  /// No description provided for @detailMovingTime.
  ///
  /// In en, this message translates to:
  /// **'Moving time'**
  String get detailMovingTime;

  /// No description provided for @detailPace.
  ///
  /// In en, this message translates to:
  /// **'Pace'**
  String get detailPace;

  /// No description provided for @detailAvgHr.
  ///
  /// In en, this message translates to:
  /// **'Avg HR'**
  String get detailAvgHr;

  /// No description provided for @detailMaxHr.
  ///
  /// In en, this message translates to:
  /// **'Max HR'**
  String get detailMaxHr;

  /// No description provided for @detailCadence.
  ///
  /// In en, this message translates to:
  /// **'Cadence'**
  String get detailCadence;

  /// No description provided for @detailStride.
  ///
  /// In en, this message translates to:
  /// **'Stride'**
  String get detailStride;

  /// No description provided for @detailGroundContact.
  ///
  /// In en, this message translates to:
  /// **'Ground contact'**
  String get detailGroundContact;

  /// No description provided for @detailVerticalOscillation.
  ///
  /// In en, this message translates to:
  /// **'Vertical oscillation'**
  String get detailVerticalOscillation;

  /// No description provided for @detailVerticalRatio.
  ///
  /// In en, this message translates to:
  /// **'Vertical ratio'**
  String get detailVerticalRatio;

  /// No description provided for @detailElevation.
  ///
  /// In en, this message translates to:
  /// **'Elevation'**
  String get detailElevation;

  /// No description provided for @detailCalories.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get detailCalories;

  /// No description provided for @detailTrainingLoad.
  ///
  /// In en, this message translates to:
  /// **'Training load'**
  String get detailTrainingLoad;

  /// No description provided for @detailPartial.
  ///
  /// In en, this message translates to:
  /// **'partial'**
  String get detailPartial;

  /// No description provided for @detailNotFound.
  ///
  /// In en, this message translates to:
  /// **'This workout is no longer available.'**
  String get detailNotFound;

  /// No description provided for @detailSplitLabel.
  ///
  /// In en, this message translates to:
  /// **'Km {index}'**
  String detailSplitLabel(int index);

  /// No description provided for @navPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get navPlan;

  /// No description provided for @planRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get planRefresh;

  /// No description provided for @planPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish to Zepp'**
  String get planPublish;

  /// No description provided for @planRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get planRetry;

  /// No description provided for @planClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get planClose;

  /// No description provided for @planCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get planCancel;

  /// No description provided for @planSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get planSave;

  /// No description provided for @planLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the plan.'**
  String get planLoadFailed;

  /// No description provided for @planEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap any day to add a workout, then publish the plan to your Zepp watch.'**
  String get planEmptyBody;

  /// No description provided for @planSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} sessions · {duration}'**
  String planSummary(int count, String duration);

  /// No description provided for @planRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get planRest;

  /// No description provided for @planUncertain.
  ///
  /// In en, this message translates to:
  /// **'The watch side could not be confirmed last time. Publish again to line it up.'**
  String get planUncertain;

  /// No description provided for @planWeekInSync.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get planWeekInSync;

  /// No description provided for @planWeekNotSent.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get planWeekNotSent;

  /// No description provided for @planWeekUncertain.
  ///
  /// In en, this message translates to:
  /// **'Uncertain'**
  String get planWeekUncertain;

  /// No description provided for @planIssuesBanner.
  ///
  /// In en, this message translates to:
  /// **'{count} issues block publishing'**
  String planIssuesBanner(int count);

  /// No description provided for @planIssuesReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get planIssuesReview;

  /// No description provided for @planIssuesTitle.
  ///
  /// In en, this message translates to:
  /// **'Fix these first'**
  String get planIssuesTitle;

  /// No description provided for @planEditWorkout.
  ///
  /// In en, this message translates to:
  /// **'Edit workout'**
  String get planEditWorkout;

  /// No description provided for @planAddWorkout.
  ///
  /// In en, this message translates to:
  /// **'Add workout'**
  String get planAddWorkout;

  /// No description provided for @planDeleteWorkout.
  ///
  /// In en, this message translates to:
  /// **'Remove this workout'**
  String get planDeleteWorkout;

  /// No description provided for @planSport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get planSport;

  /// No description provided for @planSportRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get planSportRunning;

  /// No description provided for @planSportCycling.
  ///
  /// In en, this message translates to:
  /// **'Cycling'**
  String get planSportCycling;

  /// No description provided for @planSportPoolSwim.
  ///
  /// In en, this message translates to:
  /// **'Pool swim'**
  String get planSportPoolSwim;

  /// No description provided for @planSportOpenWater.
  ///
  /// In en, this message translates to:
  /// **'Open water'**
  String get planSportOpenWater;

  /// No description provided for @planVariant.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get planVariant;

  /// No description provided for @planVariantOutdoor.
  ///
  /// In en, this message translates to:
  /// **'Outdoor'**
  String get planVariantOutdoor;

  /// No description provided for @planVariantIndoor.
  ///
  /// In en, this message translates to:
  /// **'Indoor'**
  String get planVariantIndoor;

  /// No description provided for @planVariantTreadmill.
  ///
  /// In en, this message translates to:
  /// **'Treadmill'**
  String get planVariantTreadmill;

  /// No description provided for @planVariantTrack.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get planVariantTrack;

  /// No description provided for @planVariantTrail.
  ///
  /// In en, this message translates to:
  /// **'Trail'**
  String get planVariantTrail;

  /// No description provided for @planVariantMountain.
  ///
  /// In en, this message translates to:
  /// **'Mountain'**
  String get planVariantMountain;

  /// No description provided for @planName.
  ///
  /// In en, this message translates to:
  /// **'Workout name'**
  String get planName;

  /// No description provided for @planNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give this workout a name'**
  String get planNameRequired;

  /// No description provided for @planFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get planFocus;

  /// No description provided for @planFocusHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Build endurance'**
  String get planFocusHint;

  /// No description provided for @planFocusRequired.
  ///
  /// In en, this message translates to:
  /// **'Add a short focus'**
  String get planFocusRequired;

  /// No description provided for @planDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get planDescription;

  /// No description provided for @planDescriptionRequired.
  ///
  /// In en, this message translates to:
  /// **'Describe the workout'**
  String get planDescriptionRequired;

  /// No description provided for @planSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get planSteps;

  /// No description provided for @planAddStep.
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get planAddStep;

  /// No description provided for @planAddRepeat.
  ///
  /// In en, this message translates to:
  /// **'Add repeat'**
  String get planAddRepeat;

  /// No description provided for @planRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get planRepeat;

  /// No description provided for @planRepeatTimes.
  ///
  /// In en, this message translates to:
  /// **'Times'**
  String get planRepeatTimes;

  /// No description provided for @planStepLabel.
  ///
  /// In en, this message translates to:
  /// **'Step {index}'**
  String planStepLabel(int index);

  /// No description provided for @planStepKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get planStepKind;

  /// No description provided for @planStepRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove step'**
  String get planStepRemove;

  /// No description provided for @planKindWarmup.
  ///
  /// In en, this message translates to:
  /// **'Warm-up'**
  String get planKindWarmup;

  /// No description provided for @planKindActive.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get planKindActive;

  /// No description provided for @planKindInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get planKindInterval;

  /// No description provided for @planKindRecovery.
  ///
  /// In en, this message translates to:
  /// **'Recovery'**
  String get planKindRecovery;

  /// No description provided for @planKindRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get planKindRest;

  /// No description provided for @planKindCooldown.
  ///
  /// In en, this message translates to:
  /// **'Cool-down'**
  String get planKindCooldown;

  /// No description provided for @planDuration.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get planDuration;

  /// No description provided for @planUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get planUnitLabel;

  /// No description provided for @planUnitSeconds.
  ///
  /// In en, this message translates to:
  /// **'sec'**
  String get planUnitSeconds;

  /// No description provided for @planUnitMinutes.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get planUnitMinutes;

  /// No description provided for @planUnitHours.
  ///
  /// In en, this message translates to:
  /// **'hr'**
  String get planUnitHours;

  /// No description provided for @planUnitMeters.
  ///
  /// In en, this message translates to:
  /// **'m'**
  String get planUnitMeters;

  /// No description provided for @planUnitKilometers.
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get planUnitKilometers;

  /// No description provided for @planTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get planTarget;

  /// No description provided for @planTargetOpen.
  ///
  /// In en, this message translates to:
  /// **'No target'**
  String get planTargetOpen;

  /// No description provided for @planTargetHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Heart rate'**
  String get planTargetHeartRate;

  /// No description provided for @planTargetPace.
  ///
  /// In en, this message translates to:
  /// **'Pace'**
  String get planTargetPace;

  /// No description provided for @planTargetPower.
  ///
  /// In en, this message translates to:
  /// **'Power'**
  String get planTargetPower;

  /// No description provided for @planHrLow.
  ///
  /// In en, this message translates to:
  /// **'HR low'**
  String get planHrLow;

  /// No description provided for @planHrHigh.
  ///
  /// In en, this message translates to:
  /// **'HR high'**
  String get planHrHigh;

  /// No description provided for @planPaceFast.
  ///
  /// In en, this message translates to:
  /// **'Fast pace'**
  String get planPaceFast;

  /// No description provided for @planPaceSlow.
  ///
  /// In en, this message translates to:
  /// **'Slow pace'**
  String get planPaceSlow;

  /// No description provided for @planPowerLow.
  ///
  /// In en, this message translates to:
  /// **'Power low'**
  String get planPowerLow;

  /// No description provided for @planPowerHigh.
  ///
  /// In en, this message translates to:
  /// **'Power high'**
  String get planPowerHigh;

  /// No description provided for @planNoSteps.
  ///
  /// In en, this message translates to:
  /// **'Add at least one step.'**
  String get planNoSteps;

  /// No description provided for @planStepsRequired.
  ///
  /// In en, this message translates to:
  /// **'Add at least one step first.'**
  String get planStepsRequired;

  /// No description provided for @planInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number'**
  String get planInvalidNumber;

  /// No description provided for @planInvalidPace.
  ///
  /// In en, this message translates to:
  /// **'Use m:ss, e.g. 5:30'**
  String get planInvalidPace;

  /// No description provided for @planSwimNoPace.
  ///
  /// In en, this message translates to:
  /// **'Swimming does not use pace targets.'**
  String get planSwimNoPace;

  /// No description provided for @planPublishNeedsAuth.
  ///
  /// In en, this message translates to:
  /// **'Connect Zepp in Settings before publishing.'**
  String get planPublishNeedsAuth;

  /// No description provided for @planPublishConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Publish to Zepp?'**
  String get planPublishConfirmTitle;

  /// No description provided for @planPublishConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'These days will change. Publishing replaces whole 7-day windows, so every affected window starting today is re-sent.'**
  String get planPublishConfirmBody;

  /// No description provided for @planPreviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'No changes in these days.'**
  String get planPreviewEmpty;

  /// No description provided for @planPreviewWarnings.
  ///
  /// In en, this message translates to:
  /// **'Some names or targets are longer than the watch shows; the plan still publishes.'**
  String get planPreviewWarnings;

  /// No description provided for @planChangeAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get planChangeAdded;

  /// No description provided for @planChangeRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get planChangeRemoved;

  /// No description provided for @planChangeReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced'**
  String get planChangeReplaced;

  /// No description provided for @planPublishNow.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get planPublishNow;

  /// No description provided for @planClearConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear these days?'**
  String get planClearConfirmTitle;

  /// No description provided for @planClearConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This publish removes workouts already sent to the watch.'**
  String get planClearConfirmBody;

  /// No description provided for @planClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear and publish'**
  String get planClearConfirm;

  /// No description provided for @planNoChanges.
  ///
  /// In en, this message translates to:
  /// **'Nothing to publish.'**
  String get planNoChanges;

  /// No description provided for @planPublished.
  ///
  /// In en, this message translates to:
  /// **'Published to Zepp'**
  String get planPublished;

  /// No description provided for @planPublishedBody.
  ///
  /// In en, this message translates to:
  /// **'Your plan is on Zepp and will reach the watch on its next sync.'**
  String get planPublishedBody;

  /// No description provided for @planPublishedPartial.
  ///
  /// In en, this message translates to:
  /// **'Some weeks did not arrive; the next publish will retry them.'**
  String get planPublishedPartial;

  /// No description provided for @planPublishFailed.
  ///
  /// In en, this message translates to:
  /// **'Publish failed'**
  String get planPublishFailed;

  /// No description provided for @planStateSent.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get planStateSent;

  /// No description provided for @planStateRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get planStateRejected;

  /// No description provided for @planStateUnknown.
  ///
  /// In en, this message translates to:
  /// **'Uncertain'**
  String get planStateUnknown;

  /// No description provided for @planIssueBadDate.
  ///
  /// In en, this message translates to:
  /// **'Invalid date'**
  String get planIssueBadDate;

  /// No description provided for @planIssueRange.
  ///
  /// In en, this message translates to:
  /// **'Workout date is outside the plan range'**
  String get planIssueRange;

  /// No description provided for @planIssueEmpty.
  ///
  /// In en, this message translates to:
  /// **'This workout needs at least one step'**
  String get planIssueEmpty;

  /// No description provided for @planIssuePastDate.
  ///
  /// In en, this message translates to:
  /// **'Cannot plan in the past'**
  String get planIssuePastDate;

  /// No description provided for @planIssueTooFar.
  ///
  /// In en, this message translates to:
  /// **'Too far ahead; up to 8 weeks'**
  String get planIssueTooFar;

  /// No description provided for @planIssueSameDay.
  ///
  /// In en, this message translates to:
  /// **'Two workouts on one day are not verified'**
  String get planIssueSameDay;

  /// No description provided for @planIssueSport.
  ///
  /// In en, this message translates to:
  /// **'The watch cannot take this sport'**
  String get planIssueSport;

  /// No description provided for @planIssueVariant.
  ///
  /// In en, this message translates to:
  /// **'This subtype does not match the sport'**
  String get planIssueVariant;

  /// No description provided for @planIssueName.
  ///
  /// In en, this message translates to:
  /// **'Name is empty or too long'**
  String get planIssueName;

  /// No description provided for @planIssueNameTruncated.
  ///
  /// In en, this message translates to:
  /// **'Names over 14 characters are truncated on the watch'**
  String get planIssueNameTruncated;

  /// No description provided for @planIssueFocus.
  ///
  /// In en, this message translates to:
  /// **'Add a focus'**
  String get planIssueFocus;

  /// No description provided for @planIssueFocusLong.
  ///
  /// In en, this message translates to:
  /// **'Focus is too long'**
  String get planIssueFocusLong;

  /// No description provided for @planIssueDescription.
  ///
  /// In en, this message translates to:
  /// **'Add a description'**
  String get planIssueDescription;

  /// No description provided for @planIssueDescriptionLong.
  ///
  /// In en, this message translates to:
  /// **'Description is too long'**
  String get planIssueDescriptionLong;

  /// No description provided for @planIssueTooManySteps.
  ///
  /// In en, this message translates to:
  /// **'Too many steps'**
  String get planIssueTooManySteps;

  /// No description provided for @planIssueWorkoutTooLong.
  ///
  /// In en, this message translates to:
  /// **'This workout is too long'**
  String get planIssueWorkoutTooLong;

  /// No description provided for @planIssueRepeat.
  ///
  /// In en, this message translates to:
  /// **'Invalid repeat count'**
  String get planIssueRepeat;

  /// No description provided for @planIssueNestedRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeats cannot be nested'**
  String get planIssueNestedRepeat;

  /// No description provided for @planIssueStepKind.
  ///
  /// In en, this message translates to:
  /// **'Unknown step kind'**
  String get planIssueStepKind;

  /// No description provided for @planIssueDuration.
  ///
  /// In en, this message translates to:
  /// **'Invalid length for this step'**
  String get planIssueDuration;

  /// No description provided for @planIssueDistance.
  ///
  /// In en, this message translates to:
  /// **'Invalid distance for this step'**
  String get planIssueDistance;

  /// No description provided for @planIssueTarget.
  ///
  /// In en, this message translates to:
  /// **'Invalid target'**
  String get planIssueTarget;

  /// No description provided for @planIssueHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Heart rate is out of range'**
  String get planIssueHeartRate;

  /// No description provided for @planIssuePace.
  ///
  /// In en, this message translates to:
  /// **'Pace is out of range'**
  String get planIssuePace;

  /// No description provided for @planIssuePower.
  ///
  /// In en, this message translates to:
  /// **'Power is out of range'**
  String get planIssuePower;

  /// No description provided for @planIssueSwimPace.
  ///
  /// In en, this message translates to:
  /// **'Swimming does not support pace targets'**
  String get planIssueSwimPace;

  /// No description provided for @planIssueNoteLong.
  ///
  /// In en, this message translates to:
  /// **'Step note is too long'**
  String get planIssueNoteLong;

  /// No description provided for @planIssueRest.
  ///
  /// In en, this message translates to:
  /// **'Could not read the rest day'**
  String get planIssueRest;

  /// No description provided for @planIssueGeneric.
  ///
  /// In en, this message translates to:
  /// **'This workout needs a fix'**
  String get planIssueGeneric;

  /// No description provided for @weekdayMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get weekdaySat;

  /// No description provided for @weekdaySun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get weekdaySun;

  /// No description provided for @navAi.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get navAi;

  /// No description provided for @racesEntryNote.
  ///
  /// In en, this message translates to:
  /// **'Race goals, dates and target pace'**
  String get racesEntryNote;

  /// No description provided for @performanceIncluded.
  ///
  /// In en, this message translates to:
  /// **'Include in power calculation'**
  String get performanceIncluded;

  /// No description provided for @performanceIncludedNote.
  ///
  /// In en, this message translates to:
  /// **'Turn off to keep this workout out of performance power, race predictions and technical stats. The original record stays.'**
  String get performanceIncludedNote;

  /// No description provided for @performanceIncludedFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Please try again.'**
  String get performanceIncludedFailed;

  /// No description provided for @powerProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Power change'**
  String get powerProgressTitle;

  /// No description provided for @powerProgressInfo.
  ///
  /// In en, this message translates to:
  /// **'Instant power comes from a single workout; current power is smoothed over recent training.'**
  String get powerProgressInfo;

  /// No description provided for @powerLevel.
  ///
  /// In en, this message translates to:
  /// **'Power level'**
  String get powerLevel;

  /// No description provided for @powerLevelBeginner.
  ///
  /// In en, this message translates to:
  /// **'Starter'**
  String get powerLevelBeginner;

  /// No description provided for @powerLevelBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get powerLevelBasic;

  /// No description provided for @powerLevelAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get powerLevelAdvanced;

  /// No description provided for @powerLevelStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get powerLevelStrong;

  /// No description provided for @powerLevelElite.
  ///
  /// In en, this message translates to:
  /// **'Elite'**
  String get powerLevelElite;

  /// No description provided for @aiTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Coach'**
  String get aiTitle;

  /// No description provided for @expertCoach.
  ///
  /// In en, this message translates to:
  /// **'Training coach'**
  String get expertCoach;

  /// No description provided for @expertPlanner.
  ///
  /// In en, this message translates to:
  /// **'Plan builder'**
  String get expertPlanner;

  /// No description provided for @expertAnalyst.
  ///
  /// In en, this message translates to:
  /// **'Run analyst'**
  String get expertAnalyst;

  /// No description provided for @expertRace.
  ///
  /// In en, this message translates to:
  /// **'Race strategist'**
  String get expertRace;

  /// No description provided for @expertCoachDesc.
  ///
  /// In en, this message translates to:
  /// **'Reads training load and recovery, then suggests how to train this week.'**
  String get expertCoachDesc;

  /// No description provided for @expertPlannerDesc.
  ///
  /// In en, this message translates to:
  /// **'Builds a watch-ready plan from your goal and recent training.'**
  String get expertPlannerDesc;

  /// No description provided for @expertAnalystDesc.
  ///
  /// In en, this message translates to:
  /// **'Goes through recent workouts and explains pace, heart rate and power changes.'**
  String get expertAnalystDesc;

  /// No description provided for @expertRaceDesc.
  ///
  /// In en, this message translates to:
  /// **'Turns race predictions and upcoming races into target pace and taper.'**
  String get expertRaceDesc;

  /// No description provided for @aiClearChat.
  ///
  /// In en, this message translates to:
  /// **'Clear chat'**
  String get aiClearChat;

  /// No description provided for @aiClearChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear this conversation?'**
  String get aiClearChatTitle;

  /// No description provided for @aiClearChatBody.
  ///
  /// In en, this message translates to:
  /// **'Only the chat on this device is removed; plans and workouts stay.'**
  String get aiClearChatBody;

  /// No description provided for @aiSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'AI settings'**
  String get aiSettingsTitle;

  /// No description provided for @aiSettingsIntro.
  ///
  /// In en, this message translates to:
  /// **'The AI is called through an OpenAI-compatible API. The key is stored in this device\'s secure storage and only sent to the provider you enter, with each request.'**
  String get aiSettingsIntro;

  /// No description provided for @aiApiKey.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get aiApiKey;

  /// No description provided for @aiApiKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Paste your API key'**
  String get aiApiKeyHint;

  /// No description provided for @aiApiKeySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved; leave empty to keep it'**
  String get aiApiKeySaved;

  /// No description provided for @aiBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get aiBaseUrl;

  /// No description provided for @aiBaseUrlHint.
  ///
  /// In en, this message translates to:
  /// **'OpenAI-compatible, e.g. https://api.openai.com/v1'**
  String get aiBaseUrlHint;

  /// No description provided for @aiModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get aiModel;

  /// No description provided for @aiModelHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. gpt-4o-mini, deepseek-chat'**
  String get aiModelHint;

  /// No description provided for @aiLookback.
  ///
  /// In en, this message translates to:
  /// **'Days of history'**
  String get aiLookback;

  /// No description provided for @aiDays.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get aiDays;

  /// No description provided for @aiDataScopes.
  ///
  /// In en, this message translates to:
  /// **'Data shared with the AI'**
  String get aiDataScopes;

  /// No description provided for @aiDataScopesHint.
  ///
  /// In en, this message translates to:
  /// **'Only the checked data is sent. A snapshot is built for each question; chats are not uploaded or stored by the app.'**
  String get aiDataScopesHint;

  /// No description provided for @aiScopeWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workout records'**
  String get aiScopeWorkouts;

  /// No description provided for @aiScopeLoad.
  ///
  /// In en, this message translates to:
  /// **'Load and recovery'**
  String get aiScopeLoad;

  /// No description provided for @aiScopePerformance.
  ///
  /// In en, this message translates to:
  /// **'Power and predictions'**
  String get aiScopePerformance;

  /// No description provided for @aiScopePlan.
  ///
  /// In en, this message translates to:
  /// **'Current plan'**
  String get aiScopePlan;

  /// No description provided for @aiScopeRaces.
  ///
  /// In en, this message translates to:
  /// **'Race plans'**
  String get aiScopeRaces;

  /// No description provided for @aiScopeGoal.
  ///
  /// In en, this message translates to:
  /// **'My goal and preferences'**
  String get aiScopeGoal;

  /// No description provided for @aiGoal.
  ///
  /// In en, this message translates to:
  /// **'My goal'**
  String get aiGoal;

  /// No description provided for @aiGoalHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. sub-1:45 half marathon in November, four sessions a week'**
  String get aiGoalHint;

  /// No description provided for @aiCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom instruction'**
  String get aiCustom;

  /// No description provided for @aiCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Appended to this expert\'s prompt, e.g. keep answers short'**
  String get aiCustomHint;

  /// No description provided for @aiSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get aiSave;

  /// No description provided for @aiSaved.
  ///
  /// In en, this message translates to:
  /// **'AI settings saved'**
  String get aiSaved;

  /// No description provided for @aiKeyRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter an API key first'**
  String get aiKeyRequired;

  /// No description provided for @aiEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Talk to your AI coach'**
  String get aiEmptyTitle;

  /// No description provided for @aiEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'The AI only sees the data you authorize in settings. Any plan it writes must be confirmed on the plan page before it reaches the watch.'**
  String get aiEmptyBody;

  /// No description provided for @aiSampleStatus.
  ///
  /// In en, this message translates to:
  /// **'How is my training going?'**
  String get aiSampleStatus;

  /// No description provided for @aiSamplePlan.
  ///
  /// In en, this message translates to:
  /// **'Build me a 4-week plan'**
  String get aiSamplePlan;

  /// No description provided for @aiSampleAnalyze.
  ///
  /// In en, this message translates to:
  /// **'Analyze my latest long run'**
  String get aiSampleAnalyze;

  /// No description provided for @aiDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'AI advice is for reference only. See a doctor first for pain or injury.'**
  String get aiDisclaimer;

  /// No description provided for @aiThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get aiThinking;

  /// No description provided for @aiInputHint.
  ///
  /// In en, this message translates to:
  /// **'Ask something, or let the coach write a plan…'**
  String get aiInputHint;

  /// No description provided for @aiConfigureFirst.
  ///
  /// In en, this message translates to:
  /// **'Configure an API key first'**
  String get aiConfigureFirst;

  /// No description provided for @aiSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get aiSend;

  /// No description provided for @aiStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get aiStop;

  /// No description provided for @aiScopeNone.
  ///
  /// In en, this message translates to:
  /// **'No data authorized yet'**
  String get aiScopeNone;

  /// No description provided for @aiScopeSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} data sources shared'**
  String aiScopeSummary(int count);

  /// No description provided for @aiManageScopes.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get aiManageScopes;

  /// No description provided for @aiNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'The AI is not configured yet. Add an API key, endpoint and model to start.'**
  String get aiNotConfigured;

  /// No description provided for @aiConfigure.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get aiConfigure;

  /// No description provided for @aiPlanReady.
  ///
  /// In en, this message translates to:
  /// **'Plan ready · {count} workouts'**
  String aiPlanReady(int count);

  /// No description provided for @aiPlanImport.
  ///
  /// In en, this message translates to:
  /// **'Open in plan editor'**
  String get aiPlanImport;

  /// No description provided for @aiPlanImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Load the AI plan?'**
  String get aiPlanImportTitle;

  /// No description provided for @aiPlanImportBody.
  ///
  /// In en, this message translates to:
  /// **'These {count} workouts will replace the 28-day plan in the editor. Nothing is sent yet; review day by day before publishing.'**
  String aiPlanImportBody(int count);

  /// No description provided for @aiPlanImportConfirm.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get aiPlanImportConfirm;

  /// No description provided for @aiPlanImported.
  ///
  /// In en, this message translates to:
  /// **'Plan loaded; review it before publishing'**
  String get aiPlanImported;

  /// No description provided for @aiPlanEmpty.
  ///
  /// In en, this message translates to:
  /// **'The plan has no workouts within the next 28 days'**
  String get aiPlanEmpty;

  /// No description provided for @aiDroppedDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days fell outside the range and were ignored.'**
  String aiDroppedDays(int count);

  /// No description provided for @statisticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Training stats'**
  String get statisticsTitle;

  /// No description provided for @statisticsEntryNote.
  ///
  /// In en, this message translates to:
  /// **'Distance and load by week, month, or year'**
  String get statisticsEntryNote;

  /// No description provided for @statisticsWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get statisticsWeek;

  /// No description provided for @statisticsMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get statisticsMonth;

  /// No description provided for @statisticsYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get statisticsYear;

  /// No description provided for @statisticsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get statisticsAll;

  /// No description provided for @statisticsAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get statisticsAllTime;

  /// No description provided for @statisticsDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get statisticsDistance;

  /// No description provided for @statisticsDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get statisticsDuration;

  /// No description provided for @statisticsDistanceChart.
  ///
  /// In en, this message translates to:
  /// **'Running distance (km)'**
  String get statisticsDistanceChart;

  /// No description provided for @statisticsDurationChart.
  ///
  /// In en, this message translates to:
  /// **'Training time (min)'**
  String get statisticsDurationChart;

  /// No description provided for @statisticsSummary.
  ///
  /// In en, this message translates to:
  /// **'Period summary'**
  String get statisticsSummary;

  /// No description provided for @statisticsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} runs in total'**
  String statisticsCount(int count);

  /// No description provided for @statisticsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No runs in this period.'**
  String get statisticsEmpty;

  /// No description provided for @statisticsLoadNote.
  ///
  /// In en, this message translates to:
  /// **'Training load is the sum of daily TRIMP in the period.'**
  String get statisticsLoadNote;

  /// No description provided for @technicalTitle.
  ///
  /// In en, this message translates to:
  /// **'Cadence and stride'**
  String get technicalTitle;

  /// No description provided for @technicalNote.
  ///
  /// In en, this message translates to:
  /// **'Grouped by pace zone; only runs with cadence or stride data are included.'**
  String get technicalNote;

  /// No description provided for @technicalIntensity.
  ///
  /// In en, this message translates to:
  /// **'Zone'**
  String get technicalIntensity;

  /// No description provided for @technicalCadence.
  ///
  /// In en, this message translates to:
  /// **'Cadence (spm)'**
  String get technicalCadence;

  /// No description provided for @technicalStride.
  ///
  /// In en, this message translates to:
  /// **'Stride (cm)'**
  String get technicalStride;

  /// No description provided for @technicalEmpty.
  ///
  /// In en, this message translates to:
  /// **'No cadence or stride data yet.'**
  String get technicalEmpty;

  /// No description provided for @trainingTrend.
  ///
  /// In en, this message translates to:
  /// **'Training trend'**
  String get trainingTrend;

  /// No description provided for @trainingTrendNote.
  ///
  /// In en, this message translates to:
  /// **'Form = fitness − fatigue; higher is better.'**
  String get trainingTrendNote;

  /// No description provided for @trainingAdviceReady.
  ///
  /// In en, this message translates to:
  /// **'You\'re in good shape — follow your plan.'**
  String get trainingAdviceReady;

  /// No description provided for @trainingAdviceNormal.
  ///
  /// In en, this message translates to:
  /// **'Keep training, and watch your recovery.'**
  String get trainingAdviceNormal;

  /// No description provided for @trainingAdviceTired.
  ///
  /// In en, this message translates to:
  /// **'Fatigue is high — reduce load and recover.'**
  String get trainingAdviceTired;

  /// No description provided for @weeklyTraining.
  ///
  /// In en, this message translates to:
  /// **'Last four weeks'**
  String get weeklyTraining;

  /// No description provided for @weeklyDistance.
  ///
  /// In en, this message translates to:
  /// **'Weekly distance'**
  String get weeklyDistance;

  /// No description provided for @weeklyLoad.
  ///
  /// In en, this message translates to:
  /// **'Weekly load'**
  String get weeklyLoad;

  /// No description provided for @weeklyAverageNote.
  ///
  /// In en, this message translates to:
  /// **'Average per week over the last 28 days.'**
  String get weeklyAverageNote;

  /// No description provided for @advancedData.
  ///
  /// In en, this message translates to:
  /// **'Advanced data'**
  String get advancedData;

  /// No description provided for @advancedNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected · adds HRV, stress, SpO2 and more'**
  String get advancedNotConnected;

  /// No description provided for @advancedConnectedAs.
  ///
  /// In en, this message translates to:
  /// **'Connected · account {id}'**
  String advancedConnectedAs(String id);

  /// No description provided for @advancedConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect advanced data'**
  String get advancedConnect;

  /// No description provided for @advancedDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect advanced data'**
  String get advancedDisconnect;

  /// No description provided for @advancedLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Zepp'**
  String get advancedLoginTitle;

  /// No description provided for @advancedLoginHint.
  ///
  /// In en, this message translates to:
  /// **'Advanced data only supports a Zepp email / phone number and password. Google, Apple, WeChat and other third-party sign-ins are not supported here.'**
  String get advancedLoginHint;

  /// No description provided for @advancedLoginWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for sign-in…'**
  String get advancedLoginWaiting;

  /// No description provided for @advancedRegionChecking.
  ///
  /// In en, this message translates to:
  /// **'Credentials found — checking the account region…'**
  String get advancedRegionChecking;

  /// No description provided for @advancedThirdPartyBlocked.
  ///
  /// In en, this message translates to:
  /// **'Advanced data only supports email / phone + password'**
  String get advancedThirdPartyBlocked;

  /// No description provided for @advancedRegionUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach Zepp\'s regional service right now. Check the network and retry.'**
  String get advancedRegionUnreachable;

  /// No description provided for @advancedOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'That Zepp account is not the one this library belongs to; nothing was saved.'**
  String get advancedOtherAccount;

  /// No description provided for @advancedLoginTimeout.
  ///
  /// In en, this message translates to:
  /// **'Sign-in timed out. Please retry.'**
  String get advancedLoginTimeout;

  /// No description provided for @advancedFallbackPage.
  ///
  /// In en, this message translates to:
  /// **'Open fallback sign-in page'**
  String get advancedFallbackPage;

  /// No description provided for @syncRange.
  ///
  /// In en, this message translates to:
  /// **'Sync range'**
  String get syncRange;

  /// No description provided for @syncRangeYears.
  ///
  /// In en, this message translates to:
  /// **'{years} years'**
  String syncRangeYears(int years);

  /// No description provided for @syncRangeHint.
  ///
  /// In en, this message translates to:
  /// **'Used by the first sync and “backfill history”; later syncs only fetch the gap.'**
  String get syncRangeHint;

  /// No description provided for @syncHistoryNow.
  ///
  /// In en, this message translates to:
  /// **'Backfill history'**
  String get syncHistoryNow;

  /// No description provided for @syncHistoryDone.
  ///
  /// In en, this message translates to:
  /// **'History sync finished'**
  String get syncHistoryDone;

  /// No description provided for @planClearCloud.
  ///
  /// In en, this message translates to:
  /// **'Clear plan on watch'**
  String get planClearCloud;

  /// No description provided for @planClearCloudTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear the plan on your watch?'**
  String get planClearCloudTitle;

  /// No description provided for @planClearCloudBody.
  ///
  /// In en, this message translates to:
  /// **'Removes every plan ZeppBridge sent for today and later. Other sources such as RQrun are not affected. This cannot be undone.'**
  String get planClearCloudBody;

  /// No description provided for @planClearCloudConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get planClearCloudConfirm;

  /// No description provided for @planClearCloudDone.
  ///
  /// In en, this message translates to:
  /// **'Watch plan cleared'**
  String get planClearCloudDone;

  /// No description provided for @planClearCloudPartial.
  ///
  /// In en, this message translates to:
  /// **'Some windows are unconfirmed; the next sync will resend them.'**
  String get planClearCloudPartial;

  /// No description provided for @mcpTitle.
  ///
  /// In en, this message translates to:
  /// **'Local AI (MCP)'**
  String get mcpTitle;

  /// No description provided for @mcpReadRange.
  ///
  /// In en, this message translates to:
  /// **'Read range'**
  String get mcpReadRange;

  /// No description provided for @mcpCategories.
  ///
  /// In en, this message translates to:
  /// **'Data AI may read'**
  String get mcpCategories;

  /// No description provided for @mcpAllowWrites.
  ///
  /// In en, this message translates to:
  /// **'Allow AI to write journal data'**
  String get mcpAllowWrites;

  /// No description provided for @mcpAllowPublish.
  ///
  /// In en, this message translates to:
  /// **'Allow AI to publish training plans'**
  String get mcpAllowPublish;

  /// No description provided for @mcpCopyConfig.
  ///
  /// In en, this message translates to:
  /// **'Copy MCP config'**
  String get mcpCopyConfig;

  /// No description provided for @mcpMissingBinary.
  ///
  /// In en, this message translates to:
  /// **'zeppbridge-mcp.exe not found. Run cargo build -p zeppbridge-mcp --release first.'**
  String get mcpMissingBinary;

  /// No description provided for @mcpSaved.
  ///
  /// In en, this message translates to:
  /// **'MCP permissions saved'**
  String get mcpSaved;

  /// No description provided for @mcpAllHistory.
  ///
  /// In en, this message translates to:
  /// **'All history'**
  String get mcpAllHistory;

  /// No description provided for @mcpDays.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String mcpDays(int days);

  /// No description provided for @mcpWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get mcpWorkouts;

  /// No description provided for @mcpHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Heart rate'**
  String get mcpHeartRate;

  /// No description provided for @mcpCadence.
  ///
  /// In en, this message translates to:
  /// **'Cadence / stride'**
  String get mcpCadence;

  /// No description provided for @mcpSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get mcpSleep;

  /// No description provided for @mcpRecovery.
  ///
  /// In en, this message translates to:
  /// **'Recovery / HRV'**
  String get mcpRecovery;

  /// No description provided for @mcpTraining.
  ///
  /// In en, this message translates to:
  /// **'Training load'**
  String get mcpTraining;

  /// No description provided for @mcpBody.
  ///
  /// In en, this message translates to:
  /// **'Body metrics'**
  String get mcpBody;

  /// No description provided for @mcpRoute.
  ///
  /// In en, this message translates to:
  /// **'Routes'**
  String get mcpRoute;

  /// No description provided for @mcpJournal.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get mcpJournal;

  /// No description provided for @importLibrary.
  ///
  /// In en, this message translates to:
  /// **'Import existing ZeppBridge data'**
  String get importLibrary;

  /// No description provided for @importLibraryHint.
  ///
  /// In en, this message translates to:
  /// **'Copies into this app\'s data folder and leaves the source untouched. Restart to apply.'**
  String get importLibraryHint;

  /// No description provided for @importPendingRestart.
  ///
  /// In en, this message translates to:
  /// **'Imported — restart the app to finish migrating.'**
  String get importPendingRestart;

  /// No description provided for @openDataDir.
  ///
  /// In en, this message translates to:
  /// **'Open data folder'**
  String get openDataDir;

  /// No description provided for @clearLocalData.
  ///
  /// In en, this message translates to:
  /// **'Clear local data'**
  String get clearLocalData;

  /// No description provided for @clearLocalDataBody.
  ///
  /// In en, this message translates to:
  /// **'Deletes the local training library and authorization metadata. Cloud data is not affected. This cannot be undone.'**
  String get clearLocalDataBody;

  /// No description provided for @librarySummary.
  ///
  /// In en, this message translates to:
  /// **'{workouts} workouts · schema v{version}'**
  String librarySummary(int workouts, int version);

  /// No description provided for @selectWorkoutHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a workout on the left to see its details'**
  String get selectWorkoutHint;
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
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
