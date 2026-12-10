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

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @appearanceTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get appearanceTheme;

  /// No description provided for @appearanceSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get appearanceSystem;

  /// No description provided for @appearanceLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceLight;

  /// No description provided for @appearanceDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceDark;

  /// No description provided for @appearanceSystemAccent.
  ///
  /// In en, this message translates to:
  /// **'Use system accent'**
  String get appearanceSystemAccent;

  /// No description provided for @appearanceSystemAccentHint.
  ///
  /// In en, this message translates to:
  /// **'Apply your device’s accent color to controls and navigation.'**
  String get appearanceSystemAccentHint;

  /// No description provided for @appearanceSystemAccentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This device uses the PaceWise palette.'**
  String get appearanceSystemAccentUnavailable;

  /// No description provided for @appearanceSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save appearance settings. Try again.'**
  String get appearanceSaveFailed;

  /// No description provided for @chartReadout.
  ///
  /// In en, this message translates to:
  /// **'Chart data'**
  String get chartReadout;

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

  /// No description provided for @navRunner.
  ///
  /// In en, this message translates to:
  /// **'Runner'**
  String get navRunner;

  /// No description provided for @navAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Analysis'**
  String get navAnalysis;

  /// No description provided for @navTraining.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get navTraining;

  /// No description provided for @runnerRecords.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get runnerRecords;

  /// No description provided for @runnerStatus.
  ///
  /// In en, this message translates to:
  /// **'My status'**
  String get runnerStatus;

  /// No description provided for @runnerStatistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get runnerStatistics;

  /// No description provided for @analysisFitness.
  ///
  /// In en, this message translates to:
  /// **'Fitness'**
  String get analysisFitness;

  /// No description provided for @analysisPower.
  ///
  /// In en, this message translates to:
  /// **'Power'**
  String get analysisPower;

  /// No description provided for @analysisTechnical.
  ///
  /// In en, this message translates to:
  /// **'Technique'**
  String get analysisTechnical;

  /// No description provided for @trainingRaces.
  ///
  /// In en, this message translates to:
  /// **'Races'**
  String get trainingRaces;

  /// No description provided for @trainingLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get trainingLog;

  /// No description provided for @trainingPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get trainingPlan;

  /// No description provided for @logNoTraining.
  ///
  /// In en, this message translates to:
  /// **'No training on this day'**
  String get logNoTraining;

  /// No description provided for @logNoTrainingBody.
  ///
  /// In en, this message translates to:
  /// **'Choose another day or sync new workouts.'**
  String get logNoTrainingBody;

  /// No description provided for @logPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get logPlanned;

  /// No description provided for @logActual.
  ///
  /// In en, this message translates to:
  /// **'Actual'**
  String get logActual;

  /// No description provided for @logActualVsPlanned.
  ///
  /// In en, this message translates to:
  /// **'Actual vs planned'**
  String get logActualVsPlanned;

  /// No description provided for @logAiAnalysis.
  ///
  /// In en, this message translates to:
  /// **'AI training analysis'**
  String get logAiAnalysis;

  /// No description provided for @aiDayAnalysisPrompt.
  ///
  /// In en, this message translates to:
  /// **'Review my workout on {date}, including pace, heart rate, load and recovery.'**
  String aiDayAnalysisPrompt(String date);

  /// No description provided for @aiWeekAnalysisPrompt.
  ///
  /// In en, this message translates to:
  /// **'Analyze my last 7 days of training, including volume, load, recovery and next steps.'**
  String get aiWeekAnalysisPrompt;

  /// No description provided for @aiWeeklySummaryPrompt.
  ///
  /// In en, this message translates to:
  /// **'Weekly summary prompt'**
  String get aiWeeklySummaryPrompt;

  /// No description provided for @logDayAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Single-day review'**
  String get logDayAnalysis;

  /// No description provided for @logWeekAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get logWeekAnalysis;

  /// No description provided for @logWeeklySummary.
  ///
  /// In en, this message translates to:
  /// **'Weekly summary'**
  String get logWeeklySummary;

  /// No description provided for @logAnalyzeDisabled.
  ///
  /// In en, this message translates to:
  /// **'Sync at least one workout before asking for analysis.'**
  String get logAnalyzeDisabled;

  /// No description provided for @logDayAnalysisDisabled.
  ///
  /// In en, this message translates to:
  /// **'Select a day with one workout to open its review.'**
  String get logDayAnalysisDisabled;

  /// No description provided for @logWeekAnalysisDisabled.
  ///
  /// In en, this message translates to:
  /// **'No workouts in the last 7 days yet.'**
  String get logWeekAnalysisDisabled;

  /// No description provided for @logWeeklySummaryDisabled.
  ///
  /// In en, this message translates to:
  /// **'No workouts in the last complete week yet.'**
  String get logWeeklySummaryDisabled;

  /// No description provided for @logNoPlan.
  ///
  /// In en, this message translates to:
  /// **'No plan'**
  String get logNoPlan;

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

  /// No description provided for @connectionBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Connect Zepp to sync workouts, statistics and analysis.'**
  String get connectionBannerBody;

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

  /// No description provided for @raceSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Race summary'**
  String get raceSummaryTitle;

  /// No description provided for @raceHalfCount.
  ///
  /// In en, this message translates to:
  /// **'{count} half marathons'**
  String raceHalfCount(int count);

  /// No description provided for @raceFullCount.
  ///
  /// In en, this message translates to:
  /// **'{count} marathons'**
  String raceFullCount(int count);

  /// No description provided for @racePbHalf.
  ///
  /// In en, this message translates to:
  /// **'Half marathon PB'**
  String get racePbHalf;

  /// No description provided for @racePbFull.
  ///
  /// In en, this message translates to:
  /// **'Marathon PB'**
  String get racePbFull;

  /// No description provided for @racePbEmpty.
  ///
  /// In en, this message translates to:
  /// **'No finish time recorded yet'**
  String get racePbEmpty;

  /// No description provided for @raceRecentResults.
  ///
  /// In en, this message translates to:
  /// **'Recent five results'**
  String get raceRecentResults;

  /// No description provided for @raceRecentResultsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Record finish times to see a trend'**
  String get raceRecentResultsEmpty;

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
  /// **'What changed'**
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
  /// **'Units are normalized before comparison'**
  String get calibratedUnits;

  /// No description provided for @weeklyAverage.
  ///
  /// In en, this message translates to:
  /// **'Weekly avg'**
  String get weeklyAverage;

  /// No description provided for @fullyRecovered.
  ///
  /// In en, this message translates to:
  /// **'Recovery near baseline'**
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

  /// No description provided for @raceResult.
  ///
  /// In en, this message translates to:
  /// **'Finish time'**
  String get raceResult;

  /// No description provided for @raceResultHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 1:45:30 or 42:10'**
  String get raceResultHint;

  /// No description provided for @raceResultInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use h:mm:ss or m:ss'**
  String get raceResultInvalid;

  /// No description provided for @raceResultPace.
  ///
  /// In en, this message translates to:
  /// **'Finish pace'**
  String get raceResultPace;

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
  /// **'Run a valid effort from 3K to marathon to see result power'**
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
  /// **'Equivalent times from recent results and the Daniels / Riegel models'**
  String get racePredictionNote;

  /// No description provided for @racePredictionBasis.
  ///
  /// In en, this message translates to:
  /// **'Based on {basis}'**
  String racePredictionBasis(String basis);

  /// No description provided for @racePredictionModelInfo.
  ///
  /// In en, this message translates to:
  /// **'Recent same-distance results come first. Cross-distance estimates use Daniels equivalents, with the slower of Daniels and Riegel for half and full marathons. A personal Riegel exponent requires race results on separate dates and at different distances. Ranges are heuristics based on recency and model disagreement.'**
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
  /// **'Result-based power trend'**
  String get performancePowerTrend;

  /// No description provided for @racePowerHr.
  ///
  /// In en, this message translates to:
  /// **'HR-based power'**
  String get racePowerHr;

  /// No description provided for @racePowerResult.
  ///
  /// In en, this message translates to:
  /// **'Result-based power'**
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
  /// **'Run a valid effort from 3K to marathon to unlock race predictions'**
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
  /// **'Not enough stable segments to estimate instant power for this workout'**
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
  /// **'Fastest efforts found in your local workouts'**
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

  /// No description provided for @recordDistance1600.
  ///
  /// In en, this message translates to:
  /// **'1.6K'**
  String get recordDistance1600;

  /// No description provided for @recordDistance3K.
  ///
  /// In en, this message translates to:
  /// **'3K'**
  String get recordDistance3K;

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
  /// **'Sync more workouts to unlock pace zones'**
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
  /// **'Lower recent load'**
  String get loadStateReady;

  /// No description provided for @loadStateNormal.
  ///
  /// In en, this message translates to:
  /// **'Balanced load'**
  String get loadStateNormal;

  /// No description provided for @loadStateTired.
  ///
  /// In en, this message translates to:
  /// **'Higher recent load'**
  String get loadStateTired;

  /// No description provided for @loadStateEmpty.
  ///
  /// In en, this message translates to:
  /// **'Load data incomplete'**
  String get loadStateEmpty;

  /// No description provided for @loadStateAsOf.
  ///
  /// In en, this message translates to:
  /// **'As of {date}'**
  String loadStateAsOf(String date);

  /// No description provided for @loadStateInfo.
  ///
  /// In en, this message translates to:
  /// **'Fitness and fatigue are modeled from long- and short-term daily TRIMP, using 45- and 15-day decay time constants. The balance represents load history. It requires 10 usable days in the latest 14.'**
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
  /// **'Could not load workouts. Try again'**
  String get loadFailed;

  /// No description provided for @noMoreWorkouts.
  ///
  /// In en, this message translates to:
  /// **'No more workouts'**
  String get noMoreWorkouts;

  /// No description provided for @workoutListEmpty.
  ///
  /// In en, this message translates to:
  /// **'No workouts yet'**
  String get workoutListEmpty;

  /// No description provided for @workoutListEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Connect Zepp and sync your first workout to get started.'**
  String get workoutListEmptyHint;

  /// No description provided for @workoutFilterAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All sports'**
  String get workoutFilterAllTypes;

  /// No description provided for @workoutFilterAllMonths.
  ///
  /// In en, this message translates to:
  /// **'All months'**
  String get workoutFilterAllMonths;

  /// No description provided for @workoutSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search workouts'**
  String get workoutSearchHint;

  /// No description provided for @workoutCloseSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get workoutCloseSearch;

  /// No description provided for @workoutClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get workoutClearSearch;

  /// No description provided for @workoutClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear all filters'**
  String get workoutClearFilters;

  /// No description provided for @workoutFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'No workouts match the current filters'**
  String get workoutFilterEmpty;

  /// No description provided for @workoutCollapseMonth.
  ///
  /// In en, this message translates to:
  /// **'Collapse month'**
  String get workoutCollapseMonth;

  /// No description provided for @workoutExpandMonth.
  ///
  /// In en, this message translates to:
  /// **'Expand month'**
  String get workoutExpandMonth;

  /// No description provided for @hrZones.
  ///
  /// In en, this message translates to:
  /// **'Heart rate zones'**
  String get hrZones;

  /// No description provided for @hrZonesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No heart rate zone data'**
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
  /// **'This workout has no GPS route'**
  String get detailNoRoute;

  /// No description provided for @detailNoSplits.
  ///
  /// In en, this message translates to:
  /// **'No kilometer splits recorded'**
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
  /// **'This workout is no longer available'**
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
  /// **'Could not load the plan'**
  String get planLoadFailed;

  /// No description provided for @planEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap any day to add a workout, then publish the plan to your Zepp watch'**
  String get planEmptyBody;

  /// No description provided for @planMyPlan.
  ///
  /// In en, this message translates to:
  /// **'My plan'**
  String get planMyPlan;

  /// No description provided for @planDefaultTemplates.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get planDefaultTemplates;

  /// No description provided for @planEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No plan yet'**
  String get planEmptyTitle;

  /// No description provided for @planEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Create a plan that fits you, or start from a template'**
  String get planEmptyHint;

  /// No description provided for @planCreate.
  ///
  /// In en, this message translates to:
  /// **'Create plan'**
  String get planCreate;

  /// No description provided for @planStartTemplate.
  ///
  /// In en, this message translates to:
  /// **'Start from a template'**
  String get planStartTemplate;

  /// No description provided for @planAskAi.
  ///
  /// In en, this message translates to:
  /// **'Ask AI to build a plan'**
  String get planAskAi;

  /// No description provided for @planTemplateSingle.
  ///
  /// In en, this message translates to:
  /// **'Single session'**
  String get planTemplateSingle;

  /// No description provided for @planTemplateSingleDesc.
  ///
  /// In en, this message translates to:
  /// **'Quickly schedule one complete workout'**
  String get planTemplateSingleDesc;

  /// No description provided for @planTemplateShort.
  ///
  /// In en, this message translates to:
  /// **'5–10K'**
  String get planTemplateShort;

  /// No description provided for @planTemplateShortDesc.
  ///
  /// In en, this message translates to:
  /// **'Four-week short-distance block'**
  String get planTemplateShortDesc;

  /// No description provided for @planTemplateHalf.
  ///
  /// In en, this message translates to:
  /// **'Half marathon'**
  String get planTemplateHalf;

  /// No description provided for @planTemplateHalfDesc.
  ///
  /// In en, this message translates to:
  /// **'12–14 week half marathon build'**
  String get planTemplateHalfDesc;

  /// No description provided for @planTemplateFull.
  ///
  /// In en, this message translates to:
  /// **'Marathon'**
  String get planTemplateFull;

  /// No description provided for @planTemplateFullDesc.
  ///
  /// In en, this message translates to:
  /// **'14–16 week marathon build'**
  String get planTemplateFullDesc;

  /// No description provided for @planTemplatePeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get planTemplatePeriod;

  /// No description provided for @planTemplateWeeks.
  ///
  /// In en, this message translates to:
  /// **'weeks'**
  String get planTemplateWeeks;

  /// No description provided for @planTemplateWeekStructure.
  ///
  /// In en, this message translates to:
  /// **'Weekly structure'**
  String get planTemplateWeekStructure;

  /// No description provided for @planTemplateTarget.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get planTemplateTarget;

  /// No description provided for @planTemplateUse.
  ///
  /// In en, this message translates to:
  /// **'Use this template'**
  String get planTemplateUse;

  /// No description provided for @planTemplateLoadNote.
  ///
  /// In en, this message translates to:
  /// **'The current editor loads the first 4 weeks. The full cycle stays visible in this preview.'**
  String get planTemplateLoadNote;

  /// No description provided for @auxiliaryPlansTitle.
  ///
  /// In en, this message translates to:
  /// **'Auxiliary sessions'**
  String get auxiliaryPlansTitle;

  /// No description provided for @auxiliaryWarmupTitle.
  ///
  /// In en, this message translates to:
  /// **'Dynamic warmup'**
  String get auxiliaryWarmupTitle;

  /// No description provided for @auxiliaryWarmupDescription.
  ///
  /// In en, this message translates to:
  /// **'A short mobility and activation routine before a run or quality session.'**
  String get auxiliaryWarmupDescription;

  /// No description provided for @auxiliaryWarmupFocus.
  ///
  /// In en, this message translates to:
  /// **'Mobility and activation'**
  String get auxiliaryWarmupFocus;

  /// No description provided for @auxiliaryWarmupEasyJog.
  ///
  /// In en, this message translates to:
  /// **'Easy jog'**
  String get auxiliaryWarmupEasyJog;

  /// No description provided for @auxiliaryWarmupMobility.
  ///
  /// In en, this message translates to:
  /// **'Leg swings and ankle circles'**
  String get auxiliaryWarmupMobility;

  /// No description provided for @auxiliaryWarmupDrills.
  ///
  /// In en, this message translates to:
  /// **'High knees and butt kicks'**
  String get auxiliaryWarmupDrills;

  /// No description provided for @auxiliaryWarmupStrides.
  ///
  /// In en, this message translates to:
  /// **'Relaxed strides'**
  String get auxiliaryWarmupStrides;

  /// No description provided for @auxiliaryWarmupCooldown.
  ///
  /// In en, this message translates to:
  /// **'Easy walk and breathing'**
  String get auxiliaryWarmupCooldown;

  /// No description provided for @auxiliaryWarmupPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview warmup'**
  String get auxiliaryWarmupPreview;

  /// No description provided for @auxiliaryUseWarmup.
  ///
  /// In en, this message translates to:
  /// **'Use this warmup'**
  String get auxiliaryUseWarmup;

  /// No description provided for @auxiliaryStrengthTitle.
  ///
  /// In en, this message translates to:
  /// **'Strength training'**
  String get auxiliaryStrengthTitle;

  /// No description provided for @auxiliaryStrengthDescription.
  ///
  /// In en, this message translates to:
  /// **'A simple full-body routine for runners.'**
  String get auxiliaryStrengthDescription;

  /// No description provided for @auxiliaryStrengthPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview strength'**
  String get auxiliaryStrengthPreview;

  /// No description provided for @auxiliaryStrengthSquats.
  ///
  /// In en, this message translates to:
  /// **'Squats · 3 × 10'**
  String get auxiliaryStrengthSquats;

  /// No description provided for @auxiliaryStrengthCalfRaises.
  ///
  /// In en, this message translates to:
  /// **'Calf raises · 3 × 12'**
  String get auxiliaryStrengthCalfRaises;

  /// No description provided for @auxiliaryStrengthSingleLegDeadlift.
  ///
  /// In en, this message translates to:
  /// **'Single-leg deadlift · 3 × 8 per side'**
  String get auxiliaryStrengthSingleLegDeadlift;

  /// No description provided for @auxiliaryStrengthGluteBridge.
  ///
  /// In en, this message translates to:
  /// **'Glute bridge · 3 × 12'**
  String get auxiliaryStrengthGluteBridge;

  /// No description provided for @auxiliaryStrengthPlank.
  ///
  /// In en, this message translates to:
  /// **'Plank · 3 × 30 sec'**
  String get auxiliaryStrengthPlank;

  /// No description provided for @auxiliaryStrengthSidePlank.
  ///
  /// In en, this message translates to:
  /// **'Side plank · 3 × 20 sec per side'**
  String get auxiliaryStrengthSidePlank;

  /// No description provided for @auxiliaryStrengthReferenceOnly.
  ///
  /// In en, this message translates to:
  /// **'Reference only. Zepp publishing currently supports running, cycling and swimming, so this routine is not pushed to the watch.'**
  String get auxiliaryStrengthReferenceOnly;

  /// No description provided for @planTemplateSaveAsTitle.
  ///
  /// In en, this message translates to:
  /// **'Save the current plan?'**
  String get planTemplateSaveAsTitle;

  /// No description provided for @planTemplateSaveAsBody.
  ///
  /// In en, this message translates to:
  /// **'Save the current plan to Saved plans and load this template, or replace the editor content. Nothing is sent to the watch until you publish.'**
  String get planTemplateSaveAsBody;

  /// No description provided for @planTemplateSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as new plan'**
  String get planTemplateSaveAs;

  /// No description provided for @planTemplateReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace the current plan?'**
  String get planTemplateReplaceTitle;

  /// No description provided for @planTemplateReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'This replaces the plan in the editor. Nothing is sent to the watch until you publish.'**
  String get planTemplateReplaceBody;

  /// No description provided for @planTemplateReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace current plan'**
  String get planTemplateReplace;

  /// No description provided for @planTemplateLoaded.
  ///
  /// In en, this message translates to:
  /// **'Template loaded into the editor'**
  String get planTemplateLoaded;

  /// No description provided for @planSavedPlans.
  ///
  /// In en, this message translates to:
  /// **'Saved plans'**
  String get planSavedPlans;

  /// No description provided for @planSnapshotsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved plans'**
  String get planSnapshotsEmptyTitle;

  /// No description provided for @planSnapshotsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Save the current plan before loading a template.'**
  String get planSnapshotsEmptyBody;

  /// No description provided for @planSnapshotDefaultName.
  ///
  /// In en, this message translates to:
  /// **'My plan · {date}'**
  String planSnapshotDefaultName(Object date);

  /// No description provided for @planSnapshotLoad.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get planSnapshotLoad;

  /// No description provided for @planSnapshotDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get planSnapshotDelete;

  /// No description provided for @planSnapshotSaved.
  ///
  /// In en, this message translates to:
  /// **'Current plan saved'**
  String get planSnapshotSaved;

  /// No description provided for @planSnapshotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Saved plan loaded'**
  String get planSnapshotLoaded;

  /// No description provided for @planSnapshotDeleted.
  ///
  /// In en, this message translates to:
  /// **'Saved plan deleted'**
  String get planSnapshotDeleted;

  /// No description provided for @planSnapshotDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete saved plan?'**
  String get planSnapshotDeleteTitle;

  /// No description provided for @planSnapshotDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the local copy. The current editor plan is not changed.'**
  String get planSnapshotDeleteBody;

  /// No description provided for @planTemplateSingleTarget.
  ///
  /// In en, this message translates to:
  /// **'One complete session'**
  String get planTemplateSingleTarget;

  /// No description provided for @planTemplateShortTarget.
  ///
  /// In en, this message translates to:
  /// **'5–10 km race'**
  String get planTemplateShortTarget;

  /// No description provided for @planTemplateHalfTarget.
  ///
  /// In en, this message translates to:
  /// **'21.1 km race'**
  String get planTemplateHalfTarget;

  /// No description provided for @planTemplateFullTarget.
  ///
  /// In en, this message translates to:
  /// **'42.2 km race'**
  String get planTemplateFullTarget;

  /// No description provided for @planTemplateWeek.
  ///
  /// In en, this message translates to:
  /// **'Week {number}'**
  String planTemplateWeek(int number);

  /// No description provided for @planTemplateEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy run'**
  String get planTemplateEasy;

  /// No description provided for @planTemplateTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo run'**
  String get planTemplateTempo;

  /// No description provided for @planTemplateLong.
  ///
  /// In en, this message translates to:
  /// **'Long run'**
  String get planTemplateLong;

  /// No description provided for @planTemplateEasyFocus.
  ///
  /// In en, this message translates to:
  /// **'Aerobic endurance'**
  String get planTemplateEasyFocus;

  /// No description provided for @planTemplateTempoFocus.
  ///
  /// In en, this message translates to:
  /// **'Threshold control'**
  String get planTemplateTempoFocus;

  /// No description provided for @planTemplateLongFocus.
  ///
  /// In en, this message translates to:
  /// **'Endurance'**
  String get planTemplateLongFocus;

  /// No description provided for @planTemplateEasyDesc.
  ///
  /// In en, this message translates to:
  /// **'Keep a conversational effort and a relaxed cadence.'**
  String get planTemplateEasyDesc;

  /// No description provided for @planTemplateTempoDesc.
  ///
  /// In en, this message translates to:
  /// **'Warm up, hold a steady threshold effort, then cool down.'**
  String get planTemplateTempoDesc;

  /// No description provided for @planTemplateLongDesc.
  ///
  /// In en, this message translates to:
  /// **'Build time on feet with a comfortable, controlled effort.'**
  String get planTemplateLongDesc;

  /// No description provided for @planTemplateSingleDescLong.
  ///
  /// In en, this message translates to:
  /// **'A balanced session with warm-up, main set and cool-down.'**
  String get planTemplateSingleDescLong;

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
  /// **'The watch side could not be confirmed last time. Publish again to line it up'**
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
  /// **'Add at least one step'**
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
  /// **'Swimming does not use pace targets'**
  String get planSwimNoPace;

  /// No description provided for @planPublishNeedsAuth.
  ///
  /// In en, this message translates to:
  /// **'Connect Zepp in Settings before publishing'**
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
  /// **'No changes in these days'**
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
  /// **'Nothing to publish'**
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
  /// **'Some weeks did not arrive; the next publish will retry them'**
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

  /// No description provided for @qualityTitle.
  ///
  /// In en, this message translates to:
  /// **'Training quality'**
  String get qualityTitle;

  /// No description provided for @qualityInfo.
  ///
  /// In en, this message translates to:
  /// **'Combines plan completion, pacing stability, heart-rate target, load/recovery and your feedback. Missing parts are not treated as zero; the score reviews execution, not medical fitness.'**
  String get qualityInfo;

  /// No description provided for @qualityScore.
  ///
  /// In en, this message translates to:
  /// **'Quality score'**
  String get qualityScore;

  /// No description provided for @qualityConfidence.
  ///
  /// In en, this message translates to:
  /// **'Confidence'**
  String get qualityConfidence;

  /// No description provided for @qualityCompletion.
  ///
  /// In en, this message translates to:
  /// **'Completion'**
  String get qualityCompletion;

  /// No description provided for @qualityPacing.
  ///
  /// In en, this message translates to:
  /// **'Pacing stability'**
  String get qualityPacing;

  /// No description provided for @qualityHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Heart-rate target'**
  String get qualityHeartRate;

  /// No description provided for @qualityLoadRecovery.
  ///
  /// In en, this message translates to:
  /// **'Load & recovery'**
  String get qualityLoadRecovery;

  /// No description provided for @qualityFeedback.
  ///
  /// In en, this message translates to:
  /// **'How it felt'**
  String get qualityFeedback;

  /// No description provided for @qualityNoData.
  ///
  /// In en, this message translates to:
  /// **'Not enough data to score this workout'**
  String get qualityNoData;

  /// No description provided for @qualityPaceBasisMainSet.
  ///
  /// In en, this message translates to:
  /// **'Pacing stability uses the main set only; warm-up and cool-down are excluded.'**
  String get qualityPaceBasisMainSet;

  /// No description provided for @qualityPaceBasisWholeRun.
  ///
  /// In en, this message translates to:
  /// **'No usable plan segments were found, so pacing uses the whole run.'**
  String get qualityPaceBasisWholeRun;

  /// No description provided for @qualityPaceBasisVariableSession.
  ///
  /// In en, this message translates to:
  /// **'Pace varied widely. Without a plan, this could be intervals or a variable run, so pacing stability is not penalized.'**
  String get qualityPaceBasisVariableSession;

  /// No description provided for @qualityPaceBasisInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval sessions are scored against the planned intensity; pace changes are expected.'**
  String get qualityPaceBasisInterval;

  /// No description provided for @qualityPaceBasisUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Fewer than two complete main-set splits are available, so pacing is not scored.'**
  String get qualityPaceBasisUnavailable;

  /// No description provided for @detailWarmup.
  ///
  /// In en, this message translates to:
  /// **'Warm-up'**
  String get detailWarmup;

  /// No description provided for @detailMainSet.
  ///
  /// In en, this message translates to:
  /// **'Main set'**
  String get detailMainSet;

  /// No description provided for @detailCooldown.
  ///
  /// In en, this message translates to:
  /// **'Cool-down'**
  String get detailCooldown;

  /// No description provided for @detailUnlabeled.
  ///
  /// In en, this message translates to:
  /// **'Unlabeled'**
  String get detailUnlabeled;

  /// No description provided for @detailMainSetPace.
  ///
  /// In en, this message translates to:
  /// **'Main-set pace'**
  String get detailMainSetPace;

  /// No description provided for @detailMainSetHr.
  ///
  /// In en, this message translates to:
  /// **'Main-set heart rate'**
  String get detailMainSetHr;

  /// No description provided for @qualityCompletionValue.
  ///
  /// In en, this message translates to:
  /// **'{value} complete'**
  String qualityCompletionValue(Object value);

  /// No description provided for @gradeExcellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get gradeExcellent;

  /// No description provided for @gradeGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get gradeGood;

  /// No description provided for @gradeFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get gradeFair;

  /// No description provided for @gradePoor.
  ///
  /// In en, this message translates to:
  /// **'Needs adjustment'**
  String get gradePoor;

  /// No description provided for @gradeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not enough data'**
  String get gradeUnknown;

  /// No description provided for @suggestionShortSession.
  ///
  /// In en, this message translates to:
  /// **'The session was short. Protect a full training window next time.'**
  String get suggestionShortSession;

  /// No description provided for @suggestionOverSession.
  ///
  /// In en, this message translates to:
  /// **'This exceeded the plan; watch the extra load and recovery.'**
  String get suggestionOverSession;

  /// No description provided for @suggestionPacingVariable.
  ///
  /// In en, this message translates to:
  /// **'Pacing varied widely. For steady runs, start controlled and hold it.'**
  String get suggestionPacingVariable;

  /// No description provided for @suggestionHrOffTarget.
  ///
  /// In en, this message translates to:
  /// **'Average heart rate missed the target. Check the warm-up and intensity next time.'**
  String get suggestionHrOffTarget;

  /// No description provided for @suggestionSubjectiveFatigue.
  ///
  /// In en, this message translates to:
  /// **'You felt low on energy. Prioritize recovery before another similar session.'**
  String get suggestionSubjectiveFatigue;

  /// No description provided for @suggestionRecoveryNeeded.
  ///
  /// In en, this message translates to:
  /// **'Load is high or recovery is low. Reduce intensity or take a rest day.'**
  String get suggestionRecoveryNeeded;

  /// No description provided for @suggestionMaintainProgress.
  ///
  /// In en, this message translates to:
  /// **'Steady execution. Keep the current training rhythm.'**
  String get suggestionMaintainProgress;

  /// No description provided for @suggestionMoreData.
  ///
  /// In en, this message translates to:
  /// **'Add heart rate, splits or plan details before scoring again.'**
  String get suggestionMoreData;

  /// No description provided for @planReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan review'**
  String get planReviewTitle;

  /// No description provided for @planReviewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String planReviewSubtitle(int days);

  /// No description provided for @planReviewScore.
  ///
  /// In en, this message translates to:
  /// **'Plan score'**
  String get planReviewScore;

  /// No description provided for @planReviewCompletion.
  ///
  /// In en, this message translates to:
  /// **'Completion'**
  String get planReviewCompletion;

  /// No description provided for @planReviewVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume completed'**
  String get planReviewVolume;

  /// No description provided for @planReviewAvgQuality.
  ///
  /// In en, this message translates to:
  /// **'Average quality'**
  String get planReviewAvgQuality;

  /// No description provided for @planReviewCompleted.
  ///
  /// In en, this message translates to:
  /// **'{count} completed'**
  String planReviewCompleted(int count);

  /// No description provided for @planReviewMissed.
  ///
  /// In en, this message translates to:
  /// **'{count} missed'**
  String planReviewMissed(int count);

  /// No description provided for @planReviewExtra.
  ///
  /// In en, this message translates to:
  /// **'{count} extra'**
  String planReviewExtra(int count);

  /// No description provided for @workoutFilterPageEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matches in the loaded workouts'**
  String get workoutFilterPageEmpty;

  /// No description provided for @planReviewPartial.
  ///
  /// In en, this message translates to:
  /// **'Partially completed {count}'**
  String planReviewPartial(int count);

  /// No description provided for @planReviewUnverified.
  ///
  /// In en, this message translates to:
  /// **'Insufficient data for {count}'**
  String planReviewUnverified(int count);

  /// No description provided for @planReviewDetails.
  ///
  /// In en, this message translates to:
  /// **'View day-by-day review'**
  String get planReviewDetails;

  /// No description provided for @planReviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'No delivered plan sessions yet'**
  String get planReviewEmpty;

  /// No description provided for @planReviewInsufficient.
  ///
  /// In en, this message translates to:
  /// **'After a few delivered sessions, this shows completion, volume and quality.'**
  String get planReviewInsufficient;

  /// No description provided for @reviewDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get reviewDone;

  /// No description provided for @reviewMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get reviewMissed;

  /// No description provided for @reviewPartial.
  ///
  /// In en, this message translates to:
  /// **'Partially completed'**
  String get reviewPartial;

  /// No description provided for @reviewUnverified.
  ///
  /// In en, this message translates to:
  /// **'Insufficient data'**
  String get reviewUnverified;

  /// No description provided for @reviewExtra.
  ///
  /// In en, this message translates to:
  /// **'Extra'**
  String get reviewExtra;

  /// No description provided for @reviewNone.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get reviewNone;

  /// No description provided for @insightAdherenceStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong plan completion and a steady training rhythm.'**
  String get insightAdherenceStrong;

  /// No description provided for @insightAdherenceOk.
  ///
  /// In en, this message translates to:
  /// **'Most sessions are complete. Catch up on missed key sessions.'**
  String get insightAdherenceOk;

  /// No description provided for @insightAdherenceLow.
  ///
  /// In en, this message translates to:
  /// **'Completion is low. Reduce the plan to a more realistic total first.'**
  String get insightAdherenceLow;

  /// No description provided for @insightExtraSessions.
  ///
  /// In en, this message translates to:
  /// **'You trained outside the plan. Watch cumulative load.'**
  String get insightExtraSessions;

  /// No description provided for @insightQualityLow.
  ///
  /// In en, this message translates to:
  /// **'Average quality of completed sessions is low.'**
  String get insightQualityLow;

  /// No description provided for @insightVolumeLow.
  ///
  /// In en, this message translates to:
  /// **'Actual volume is below plan. Protect more complete training windows.'**
  String get insightVolumeLow;

  /// No description provided for @insightPlanEffective.
  ///
  /// In en, this message translates to:
  /// **'This plan block was effective. Progress gradually.'**
  String get insightPlanEffective;

  /// No description provided for @insightInsufficientData.
  ///
  /// In en, this message translates to:
  /// **'Not enough delivered plan data to review.'**
  String get insightInsufficientData;

  /// No description provided for @reviewSuggestionKeepRegularSchedule.
  ///
  /// In en, this message translates to:
  /// **'Put key sessions on days when they are easiest to complete.'**
  String get reviewSuggestionKeepRegularSchedule;

  /// No description provided for @reviewSuggestionReviewExtraLoad.
  ///
  /// In en, this message translates to:
  /// **'Reduce unplanned hard sessions and leave room for recovery.'**
  String get reviewSuggestionReviewExtraLoad;

  /// No description provided for @reviewSuggestionReduceIntensityOrRecover.
  ///
  /// In en, this message translates to:
  /// **'Lower intensity next block and recover before progressing.'**
  String get reviewSuggestionReduceIntensityOrRecover;

  /// No description provided for @reviewSuggestionAdjustPlanToTime.
  ///
  /// In en, this message translates to:
  /// **'Shorten the plan to fit the time you actually have.'**
  String get reviewSuggestionAdjustPlanToTime;

  /// No description provided for @reviewSuggestionProgressGradually.
  ///
  /// In en, this message translates to:
  /// **'Keep completion steady, then increase volume gradually.'**
  String get reviewSuggestionProgressGradually;

  /// No description provided for @reviewSuggestionMoreData.
  ///
  /// In en, this message translates to:
  /// **'Publish and complete a few comparable plan sessions first.'**
  String get reviewSuggestionMoreData;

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
  /// **'Turn off to keep this workout out of performance power, race predictions and technical stats. The original record stays'**
  String get performanceIncludedNote;

  /// No description provided for @performanceIncludedFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Please try again'**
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

  /// No description provided for @powerHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Six-month power analysis'**
  String get powerHistoryTitle;

  /// No description provided for @powerHistoryNote.
  ///
  /// In en, this message translates to:
  /// **'Result-based power over the last 180 days. List view shows monthly averages.'**
  String get powerHistoryNote;

  /// No description provided for @powerHistoryChart.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get powerHistoryChart;

  /// No description provided for @powerHistoryList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get powerHistoryList;

  /// No description provided for @powerHistoryMonthlyAverage.
  ///
  /// In en, this message translates to:
  /// **'Monthly average'**
  String get powerHistoryMonthlyAverage;

  /// No description provided for @powerHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Not enough power history for a six-month analysis.'**
  String get powerHistoryEmpty;

  /// No description provided for @powerPercentileTitle.
  ///
  /// In en, this message translates to:
  /// **'Percentile'**
  String get powerPercentileTitle;

  /// No description provided for @powerPercentileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No comparable data yet. A validated reference sample is required before showing a percentile.'**
  String get powerPercentileUnavailable;

  /// No description provided for @paceZonesTrainingBasis.
  ///
  /// In en, this message translates to:
  /// **'Estimated from recent training · {power}'**
  String paceZonesTrainingBasis(String power);

  /// No description provided for @morningTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s training guidance'**
  String get morningTitle;

  /// No description provided for @morningUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Morning readings could not be loaded'**
  String get morningUnavailable;

  /// No description provided for @morningInsufficient.
  ///
  /// In en, this message translates to:
  /// **'Today\'s recovery evidence is incomplete'**
  String get morningInsufficient;

  /// No description provided for @morningInsufficientAdvice.
  ///
  /// In en, this message translates to:
  /// **'If a run is planned, start with an easy warm-up. Use how you feel to decide whether to continue with the key session.'**
  String get morningInsufficientAdvice;

  /// No description provided for @morningEaseOff.
  ///
  /// In en, this message translates to:
  /// **'Prioritize easy training or rest'**
  String get morningEaseOff;

  /// No description provided for @morningEaseOffAdvice.
  ///
  /// In en, this message translates to:
  /// **'Several recovery signals are outside their usual range, or a change coincides with higher recent load. Consider a shorter run, an easy run or moving the hard session.'**
  String get morningEaseOffAdvice;

  /// No description provided for @morningWarmup.
  ///
  /// In en, this message translates to:
  /// **'Warm up easily and reassess intensity'**
  String get morningWarmup;

  /// No description provided for @morningWarmupAdvice.
  ///
  /// In en, this message translates to:
  /// **'Check the evidence below alongside how you feel. Shorten or ease the session if effort, breathing or heart rate differs from your usual response.'**
  String get morningWarmupAdvice;

  /// No description provided for @morningFollowPlan.
  ///
  /// In en, this message translates to:
  /// **'Start with your existing plan'**
  String get morningFollowPlan;

  /// No description provided for @morningFollowPlanAdvice.
  ///
  /// In en, this message translates to:
  /// **'Morning signals and recent load are within the reference range. Keep the planned intensity and volume, then adjust to how the warm-up feels.'**
  String get morningFollowPlanAdvice;

  /// No description provided for @morningDone.
  ///
  /// In en, this message translates to:
  /// **'Training already recorded today'**
  String get morningDone;

  /// No description provided for @morningDoneAdvice.
  ///
  /// In en, this message translates to:
  /// **'Review the completed session and how it felt before planning the next one.'**
  String get morningDoneAdvice;

  /// No description provided for @morningSleep.
  ///
  /// In en, this message translates to:
  /// **'Main sleep last night'**
  String get morningSleep;

  /// No description provided for @morningShortSleep.
  ///
  /// In en, this message translates to:
  /// **'Main sleep was under six hours'**
  String get morningShortSleep;

  /// No description provided for @morningElevatedLoad.
  ///
  /// In en, this message translates to:
  /// **'Recent load is above the longer-term level'**
  String get morningElevatedLoad;

  /// No description provided for @morningAwake.
  ///
  /// In en, this message translates to:
  /// **'Awake during the night'**
  String get morningAwake;

  /// No description provided for @morningHrv.
  ///
  /// In en, this message translates to:
  /// **'Sleep HRV'**
  String get morningHrv;

  /// No description provided for @morningSleepHr.
  ///
  /// In en, this message translates to:
  /// **'Sleep resting heart rate'**
  String get morningSleepHr;

  /// No description provided for @morningRestingHr.
  ///
  /// In en, this message translates to:
  /// **'Resting heart rate from sleep summary'**
  String get morningRestingHr;

  /// No description provided for @morningOutsideToday.
  ///
  /// In en, this message translates to:
  /// **'Today outside usual range'**
  String get morningOutsideToday;

  /// No description provided for @morningOutsideWeek.
  ///
  /// In en, this message translates to:
  /// **'Recent median outside usual range'**
  String get morningOutsideWeek;

  /// No description provided for @morningLastSleep.
  ///
  /// In en, this message translates to:
  /// **'Latest recorded wake date: {date}'**
  String morningLastSleep(String date);

  /// No description provided for @morningSignalHistory.
  ///
  /// In en, this message translates to:
  /// **'Prior 28-day baseline {baseline} ({count} nights) · Prior 7-day median {recent}'**
  String morningSignalHistory(String baseline, int count, String recent);

  /// No description provided for @morningLoadContext.
  ///
  /// In en, this message translates to:
  /// **'As of {date}: long-term load {longTerm}, short-term fatigue load {shortTerm} · 7-day change in long-term load {change}'**
  String morningLoadContext(
    String date,
    String longTerm,
    String shortTerm,
    String change,
  );

  /// No description provided for @morningStaleLoad.
  ///
  /// In en, this message translates to:
  /// **'This older load estimate is shown for historical context.'**
  String get morningStaleLoad;

  /// No description provided for @morningPowerContext.
  ///
  /// In en, this message translates to:
  /// **'As of {date}: heart-rate-based running power {value} · 7-day change {change} · Latest usable run {effortDate}'**
  String morningPowerContext(
    String date,
    String value,
    String change,
    String effortDate,
  );

  /// No description provided for @runningReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Running intensity and pacing'**
  String get runningReviewTitle;

  /// No description provided for @runningReviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Running analysis could not be loaded'**
  String get runningReviewUnavailable;

  /// No description provided for @runningReviewNoData.
  ///
  /// In en, this message translates to:
  /// **'Too few usable splits in this period'**
  String get runningReviewNoData;

  /// No description provided for @runningReviewStability.
  ///
  /// In en, this message translates to:
  /// **'Pace stability'**
  String get runningReviewStability;

  /// No description provided for @runningReviewStabilityNote.
  ///
  /// In en, this message translates to:
  /// **'Weekly median of whole-kilometre split variation (CV). Compare runs with similar workouts and conditions.'**
  String get runningReviewStabilityNote;

  /// No description provided for @runningReviewRoad.
  ///
  /// In en, this message translates to:
  /// **'Outdoor'**
  String get runningReviewRoad;

  /// No description provided for @runningReviewTreadmill.
  ///
  /// In en, this message translates to:
  /// **'Treadmill'**
  String get runningReviewTreadmill;

  /// No description provided for @runningReviewStabilityValue.
  ///
  /// In en, this message translates to:
  /// **'{value}% · {count} runs'**
  String runningReviewStabilityValue(String value, int count);

  /// No description provided for @runningReviewPaceZones.
  ///
  /// In en, this message translates to:
  /// **'Outdoor pace zones'**
  String get runningReviewPaceZones;

  /// No description provided for @runningReviewRaceSource.
  ///
  /// In en, this message translates to:
  /// **'Race and training results'**
  String get runningReviewRaceSource;

  /// No description provided for @runningReviewTrainingSource.
  ///
  /// In en, this message translates to:
  /// **'Recent training estimate'**
  String get runningReviewTrainingSource;

  /// No description provided for @runningReviewHeartRateSource.
  ///
  /// In en, this message translates to:
  /// **'Heart-rate-based estimate'**
  String get runningReviewHeartRateSource;

  /// No description provided for @runningReviewCoverage.
  ///
  /// In en, this message translates to:
  /// **'{basis} · Whole-kilometre coverage {coverage}'**
  String runningReviewCoverage(String basis, String coverage);

  /// No description provided for @runningReviewLoad.
  ///
  /// In en, this message translates to:
  /// **'Split-estimated TRIMP {value} · HR coverage {coverage}'**
  String runningReviewLoad(String value, String coverage);

  /// No description provided for @runningReviewHr.
  ///
  /// In en, this message translates to:
  /// **'Heart rate relative to device threshold'**
  String get runningReviewHr;

  /// No description provided for @runningReviewNoThreshold.
  ///
  /// In en, this message translates to:
  /// **'Requires a device threshold from the last 90 days and usable split heart rates'**
  String get runningReviewNoThreshold;

  /// No description provided for @runningReviewHrBasis.
  ///
  /// In en, this message translates to:
  /// **'Threshold {value} bpm · {date} · Whole-kilometre splits'**
  String runningReviewHrBasis(String value, String date);

  /// No description provided for @runningReviewDurability.
  ///
  /// In en, this message translates to:
  /// **'Long-run heart-rate / speed decoupling'**
  String get runningReviewDurability;

  /// No description provided for @runningReviewDurabilityEmpty.
  ///
  /// In en, this message translates to:
  /// **'Requires a steady, flat outdoor run of at least 45 minutes with usable split heart rate and elevation'**
  String get runningReviewDurabilityEmpty;

  /// No description provided for @runningReviewDurabilityValue.
  ///
  /// In en, this message translates to:
  /// **'Median change from early to late {value}% · {count} flat long runs'**
  String runningReviewDurabilityValue(String value, int count);

  /// No description provided for @raceAdjustmentVolumeBasis.
  ///
  /// In en, this message translates to:
  /// **'Prior four-week median {baseline} km · Last seven completed days {recent} km. Values show weekly volume for each scenario.'**
  String raceAdjustmentVolumeBasis(String baseline, String recent);

  /// No description provided for @raceAdjustmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Race adjustment'**
  String get raceAdjustmentTitle;

  /// No description provided for @raceAdjustmentNoRace.
  ///
  /// In en, this message translates to:
  /// **'Add a race to compare taper strategies.'**
  String get raceAdjustmentNoRace;

  /// No description provided for @raceAdjustmentFullRest.
  ///
  /// In en, this message translates to:
  /// **'Full rest'**
  String get raceAdjustmentFullRest;

  /// No description provided for @raceAdjustmentReduce50.
  ///
  /// In en, this message translates to:
  /// **'Reduce volume 50%'**
  String get raceAdjustmentReduce50;

  /// No description provided for @raceAdjustmentReduce20.
  ///
  /// In en, this message translates to:
  /// **'Reduce volume 20%'**
  String get raceAdjustmentReduce20;

  /// No description provided for @raceAdjustmentPending.
  ///
  /// In en, this message translates to:
  /// **'Pending validation'**
  String get raceAdjustmentPending;

  /// No description provided for @raceAdjustmentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Recovery-time estimates are unavailable until the model is validated. No estimated days are shown.'**
  String get raceAdjustmentUnavailable;

  /// No description provided for @advancedPredictionTitle.
  ///
  /// In en, this message translates to:
  /// **'Advanced race predictions'**
  String get advancedPredictionTitle;

  /// No description provided for @advancedPredictionStatus.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get advancedPredictionStatus;

  /// No description provided for @advancedPredictionBody.
  ///
  /// In en, this message translates to:
  /// **'Requires out-of-sample validation across race distances, terrain and training history. No estimated values are shown until the model is verified.'**
  String get advancedPredictionBody;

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
  /// **'Reads training load and recovery, then suggests how to train this week'**
  String get expertCoachDesc;

  /// No description provided for @expertPlannerDesc.
  ///
  /// In en, this message translates to:
  /// **'Builds a watch-ready plan from your goal and recent training'**
  String get expertPlannerDesc;

  /// No description provided for @expertAnalystDesc.
  ///
  /// In en, this message translates to:
  /// **'Goes through recent workouts and explains pace, heart rate and power changes'**
  String get expertAnalystDesc;

  /// No description provided for @expertRaceDesc.
  ///
  /// In en, this message translates to:
  /// **'Turns race predictions and upcoming races into target pace and taper'**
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

  /// No description provided for @aiEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enable AI'**
  String get aiEnabled;

  /// No description provided for @aiEnabledHint.
  ///
  /// In en, this message translates to:
  /// **'When off, no chat, automatic analysis or weekly summary requests are sent.'**
  String get aiEnabledHint;

  /// No description provided for @aiTestConnection.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get aiTestConnection;

  /// No description provided for @aiTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get aiTesting;

  /// No description provided for @aiTestSuccess.
  ///
  /// In en, this message translates to:
  /// **'Connection successful'**
  String get aiTestSuccess;

  /// No description provided for @aiTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed. Check the key, endpoint and model.'**
  String get aiTestFailed;

  /// No description provided for @aiDeleteKey.
  ///
  /// In en, this message translates to:
  /// **'Delete saved key'**
  String get aiDeleteKey;

  /// No description provided for @aiDeleteKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete API key?'**
  String get aiDeleteKeyTitle;

  /// No description provided for @aiDeleteKeyBody.
  ///
  /// In en, this message translates to:
  /// **'AI chat and automatic analysis stop until you configure a key again.'**
  String get aiDeleteKeyBody;

  /// No description provided for @aiKeyDeleted.
  ///
  /// In en, this message translates to:
  /// **'API key deleted'**
  String get aiKeyDeleted;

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

  /// No description provided for @aiScopeHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Heart rate'**
  String get aiScopeHeartRate;

  /// No description provided for @aiScopeLoad.
  ///
  /// In en, this message translates to:
  /// **'Training load and status'**
  String get aiScopeLoad;

  /// No description provided for @aiScopeRecovery.
  ///
  /// In en, this message translates to:
  /// **'Sleep and recovery'**
  String get aiScopeRecovery;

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

  /// No description provided for @aiAutoWorkoutReview.
  ///
  /// In en, this message translates to:
  /// **'Automatic workout review'**
  String get aiAutoWorkoutReview;

  /// No description provided for @aiAutoWorkoutReviewHint.
  ///
  /// In en, this message translates to:
  /// **'Generate and cache a review after a new workout is synced.'**
  String get aiAutoWorkoutReviewHint;

  /// No description provided for @aiWeeklySummary.
  ///
  /// In en, this message translates to:
  /// **'Weekly summary'**
  String get aiWeeklySummary;

  /// No description provided for @aiWeeklySummaryHint.
  ///
  /// In en, this message translates to:
  /// **'Generate the previous week\'s summary on the first launch after the week ends.'**
  String get aiWeeklySummaryHint;

  /// No description provided for @aiWorkoutReviewPrompt.
  ///
  /// In en, this message translates to:
  /// **'Workout review prompt'**
  String get aiWorkoutReviewPrompt;

  /// No description provided for @aiResetDefault.
  ///
  /// In en, this message translates to:
  /// **'Restore default'**
  String get aiResetDefault;

  /// No description provided for @aiReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'AI workout review'**
  String get aiReviewTitle;

  /// No description provided for @aiReviewCached.
  ///
  /// In en, this message translates to:
  /// **'Generated {date}'**
  String aiReviewCached(String date);

  /// No description provided for @aiReviewDisabledBody.
  ///
  /// In en, this message translates to:
  /// **'AI analysis is off. Enable AI and configure an API key to generate a review.'**
  String get aiReviewDisabledBody;

  /// No description provided for @aiReviewSettings.
  ///
  /// In en, this message translates to:
  /// **'Open AI settings'**
  String get aiReviewSettings;

  /// No description provided for @aiReviewGenerating.
  ///
  /// In en, this message translates to:
  /// **'Generating review…'**
  String get aiReviewGenerating;

  /// No description provided for @aiReviewFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not generate the review'**
  String get aiReviewFailed;

  /// No description provided for @aiReviewEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Generate a coach review from this workout\'s metrics.'**
  String get aiReviewEmptyBody;

  /// No description provided for @aiReviewDataInsufficient.
  ///
  /// In en, this message translates to:
  /// **'Not enough workout data is available for an AI review yet.'**
  String get aiReviewDataInsufficient;

  /// No description provided for @aiReviewGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate review'**
  String get aiReviewGenerate;

  /// No description provided for @aiReviewRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get aiReviewRegenerate;

  /// No description provided for @aiReviewComparison.
  ///
  /// In en, this message translates to:
  /// **'Comparison'**
  String get aiReviewComparison;

  /// No description provided for @aiReviewAssessment.
  ///
  /// In en, this message translates to:
  /// **'Assessment'**
  String get aiReviewAssessment;

  /// No description provided for @aiReviewRecommendations.
  ///
  /// In en, this message translates to:
  /// **'Next steps'**
  String get aiReviewRecommendations;

  /// No description provided for @aiReviewEvidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence'**
  String get aiReviewEvidence;

  /// No description provided for @aiReviewLimitations.
  ///
  /// In en, this message translates to:
  /// **'Limitations'**
  String get aiReviewLimitations;

  /// No description provided for @aiFavorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get aiFavorite;

  /// No description provided for @aiUnfavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove favorite'**
  String get aiUnfavorite;

  /// No description provided for @aiWeeklySummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly summary'**
  String get aiWeeklySummaryTitle;

  /// No description provided for @aiWeeklySummaryEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Generate a summary for the last complete week.'**
  String get aiWeeklySummaryEmptyBody;

  /// No description provided for @aiWeeklySummaryGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate summary'**
  String get aiWeeklySummaryGenerate;

  /// No description provided for @aiWeeklySummaryRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get aiWeeklySummaryRegenerate;

  /// No description provided for @aiViewWeek.
  ///
  /// In en, this message translates to:
  /// **'View week'**
  String get aiViewWeek;

  /// No description provided for @aiWeeklySummaryGenerating.
  ///
  /// In en, this message translates to:
  /// **'Generating summary…'**
  String get aiWeeklySummaryGenerating;

  /// No description provided for @aiWeeklySummaryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not generate the weekly summary'**
  String get aiWeeklySummaryFailed;

  /// No description provided for @aiWeeklySummaryNoData.
  ///
  /// In en, this message translates to:
  /// **'No workouts in the last complete week yet.'**
  String get aiWeeklySummaryNoData;

  /// No description provided for @aiWeeklyAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get aiWeeklyAnalysisTitle;

  /// No description provided for @aiWeeklyAnalysisEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Generate an analysis for the last 7 days.'**
  String get aiWeeklyAnalysisEmptyBody;

  /// No description provided for @aiWeeklyAnalysisGenerate.
  ///
  /// In en, this message translates to:
  /// **'Analyze 7 days'**
  String get aiWeeklyAnalysisGenerate;

  /// No description provided for @aiWeeklyAnalysisRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get aiWeeklyAnalysisRegenerate;

  /// No description provided for @aiWeeklyAnalysisGenerating.
  ///
  /// In en, this message translates to:
  /// **'Analyzing the last 7 days…'**
  String get aiWeeklyAnalysisGenerating;

  /// No description provided for @aiWeeklyAnalysisFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not generate the 7-day analysis'**
  String get aiWeeklyAnalysisFailed;

  /// No description provided for @aiWeeklyAnalysisNoData.
  ///
  /// In en, this message translates to:
  /// **'No workouts in the last 7 days yet.'**
  String get aiWeeklyAnalysisNoData;

  /// No description provided for @aiWeeklyAnalysisVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get aiWeeklyAnalysisVolume;

  /// No description provided for @aiWeeklyAnalysisLoad.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get aiWeeklyAnalysisLoad;

  /// No description provided for @aiWeeklyAnalysisNextSteps.
  ///
  /// In en, this message translates to:
  /// **'Next steps'**
  String get aiWeeklyAnalysisNextSteps;

  /// No description provided for @aiRecentReviewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent AI reviews'**
  String get aiRecentReviewsTitle;

  /// No description provided for @aiSummaryKeySessions.
  ///
  /// In en, this message translates to:
  /// **'Key sessions'**
  String get aiSummaryKeySessions;

  /// No description provided for @aiSummaryRecovery.
  ///
  /// In en, this message translates to:
  /// **'Recovery'**
  String get aiSummaryRecovery;

  /// No description provided for @aiSummaryAdherence.
  ///
  /// In en, this message translates to:
  /// **'Plan adherence'**
  String get aiSummaryAdherence;

  /// No description provided for @aiSummaryProgressRisks.
  ///
  /// In en, this message translates to:
  /// **'Progress and risks'**
  String get aiSummaryProgressRisks;

  /// No description provided for @aiSummaryNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week focus'**
  String get aiSummaryNextWeek;

  /// No description provided for @aiSummaryLimitations.
  ///
  /// In en, this message translates to:
  /// **'Limitations'**
  String get aiSummaryLimitations;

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
  /// **'Ask the coach'**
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

  /// No description provided for @aiScopeWorkoutsRequired.
  ///
  /// In en, this message translates to:
  /// **'Authorize workout records before generating analysis'**
  String get aiScopeWorkoutsRequired;

  /// No description provided for @aiManageScopes.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get aiManageScopes;

  /// No description provided for @aiNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'The AI is not configured yet. Add an API key, endpoint and model to start'**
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
  /// **'{count} days fell outside the range and were ignored'**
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
  /// **'No runs in this period'**
  String get statisticsEmpty;

  /// No description provided for @statisticsLoadNote.
  ///
  /// In en, this message translates to:
  /// **'Training load is the sum of daily TRIMP in the period'**
  String get statisticsLoadNote;

  /// No description provided for @technicalTitle.
  ///
  /// In en, this message translates to:
  /// **'Running technique'**
  String get technicalTitle;

  /// No description provided for @technicalNote.
  ///
  /// In en, this message translates to:
  /// **'Grouped by pace zone; missing measurements stay blank'**
  String get technicalNote;

  /// No description provided for @technicalIntensity.
  ///
  /// In en, this message translates to:
  /// **'Zone'**
  String get technicalIntensity;

  /// No description provided for @technicalCadence.
  ///
  /// In en, this message translates to:
  /// **'Cadence'**
  String get technicalCadence;

  /// No description provided for @technicalStride.
  ///
  /// In en, this message translates to:
  /// **'Stride'**
  String get technicalStride;

  /// No description provided for @technicalGroundContact.
  ///
  /// In en, this message translates to:
  /// **'Ground contact'**
  String get technicalGroundContact;

  /// No description provided for @technicalVerticalRatio.
  ///
  /// In en, this message translates to:
  /// **'Vertical stride ratio'**
  String get technicalVerticalRatio;

  /// No description provided for @technicalFlightTime.
  ///
  /// In en, this message translates to:
  /// **'Flight time'**
  String get technicalFlightTime;

  /// No description provided for @technicalContactFlightRatio.
  ///
  /// In en, this message translates to:
  /// **'Contact / flight ratio'**
  String get technicalContactFlightRatio;

  /// No description provided for @technicalBalance.
  ///
  /// In en, this message translates to:
  /// **'Ground contact balance'**
  String get technicalBalance;

  /// No description provided for @technicalVerticalOscillation.
  ///
  /// In en, this message translates to:
  /// **'Vertical oscillation'**
  String get technicalVerticalOscillation;

  /// No description provided for @technicalEmpty.
  ///
  /// In en, this message translates to:
  /// **'No running technique data yet'**
  String get technicalEmpty;

  /// No description provided for @technicalPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get technicalPeriod;

  /// No description provided for @technicalCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get technicalCompare;

  /// No description provided for @technicalCompareTitle.
  ///
  /// In en, this message translates to:
  /// **'Workout comparison'**
  String get technicalCompareTitle;

  /// No description provided for @technicalSelectFirst.
  ///
  /// In en, this message translates to:
  /// **'First workout'**
  String get technicalSelectFirst;

  /// No description provided for @technicalSelectSecond.
  ///
  /// In en, this message translates to:
  /// **'Second workout'**
  String get technicalSelectSecond;

  /// No description provided for @technicalWorkoutA.
  ///
  /// In en, this message translates to:
  /// **'Workout A'**
  String get technicalWorkoutA;

  /// No description provided for @technicalWorkoutB.
  ///
  /// In en, this message translates to:
  /// **'Workout B'**
  String get technicalWorkoutB;

  /// No description provided for @technicalMetric.
  ///
  /// In en, this message translates to:
  /// **'Metric'**
  String get technicalMetric;

  /// No description provided for @technicalCompareEmpty.
  ///
  /// In en, this message translates to:
  /// **'At least two workouts are needed for comparison'**
  String get technicalCompareEmpty;

  /// No description provided for @sleepTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep status'**
  String get sleepTitle;

  /// No description provided for @sleepEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sleep data yet'**
  String get sleepEmpty;

  /// No description provided for @sleepNights.
  ///
  /// In en, this message translates to:
  /// **'{count} nights'**
  String sleepNights(int count);

  /// No description provided for @sleepAverageDuration.
  ///
  /// In en, this message translates to:
  /// **'Average duration'**
  String get sleepAverageDuration;

  /// No description provided for @sleepAverageBedtime.
  ///
  /// In en, this message translates to:
  /// **'Average bedtime'**
  String get sleepAverageBedtime;

  /// No description provided for @sleepAverageWake.
  ///
  /// In en, this message translates to:
  /// **'Average wake'**
  String get sleepAverageWake;

  /// No description provided for @sleepRegularity.
  ///
  /// In en, this message translates to:
  /// **'Regularity'**
  String get sleepRegularity;

  /// No description provided for @sleepDurationChart.
  ///
  /// In en, this message translates to:
  /// **'Sleep duration'**
  String get sleepDurationChart;

  /// No description provided for @thresholdTitle.
  ///
  /// In en, this message translates to:
  /// **'Current lactate threshold'**
  String get thresholdTitle;

  /// No description provided for @thresholdEmpty.
  ///
  /// In en, this message translates to:
  /// **'No lactate threshold data yet'**
  String get thresholdEmpty;

  /// No description provided for @thresholdHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Threshold HR'**
  String get thresholdHeartRate;

  /// No description provided for @thresholdPace.
  ///
  /// In en, this message translates to:
  /// **'Threshold pace'**
  String get thresholdPace;

  /// No description provided for @thresholdMeasuredOn.
  ///
  /// In en, this message translates to:
  /// **'Measured {date}'**
  String thresholdMeasuredOn(String date);

  /// No description provided for @trainingTrend.
  ///
  /// In en, this message translates to:
  /// **'Training trend'**
  String get trainingTrend;

  /// No description provided for @trainingTrendNote.
  ///
  /// In en, this message translates to:
  /// **'Load balance = long-term load − short-term load'**
  String get trainingTrendNote;

  /// No description provided for @trainingAdviceReady.
  ///
  /// In en, this message translates to:
  /// **'You\'re in good shape — follow your plan'**
  String get trainingAdviceReady;

  /// No description provided for @trainingAdviceNormal.
  ///
  /// In en, this message translates to:
  /// **'Keep training, and watch your recovery'**
  String get trainingAdviceNormal;

  /// No description provided for @trainingAdviceTired.
  ///
  /// In en, this message translates to:
  /// **'Fatigue is high — reduce load and recover'**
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
  /// **'Average per week over the last 28 days'**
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
  /// **'Sign-in timed out. Please retry'**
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
  /// **'Used by the first sync and “backfill history”; later syncs only fetch the gap'**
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
  /// **'Some windows are unconfirmed; the next sync will resend them'**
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
  /// **'Copies into this app\'s data folder and leaves the source untouched. Restart to apply'**
  String get importLibraryHint;

  /// No description provided for @importPendingRestart.
  ///
  /// In en, this message translates to:
  /// **'Imported — restart the app to finish migrating'**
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

  /// No description provided for @overviewDeltaNote.
  ///
  /// In en, this message translates to:
  /// **'vs previous 30 days'**
  String get overviewDeltaNote;

  /// No description provided for @overviewEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Connect your Zepp account and sync to see your power, distance and training state here'**
  String get overviewEmptyBody;

  /// No description provided for @overviewFormWindow.
  ///
  /// In en, this message translates to:
  /// **'Last 90 days'**
  String get overviewFormWindow;

  /// No description provided for @detailStableSegment.
  ///
  /// In en, this message translates to:
  /// **'Steady segment'**
  String get detailStableSegment;

  /// No description provided for @bestFitness.
  ///
  /// In en, this message translates to:
  /// **'Peak fitness in this period'**
  String get bestFitness;

  /// No description provided for @weeklyRunVolume.
  ///
  /// In en, this message translates to:
  /// **'Weekly running volume'**
  String get weeklyRunVolume;

  /// No description provided for @weeklyRunVolumeNote.
  ///
  /// In en, this message translates to:
  /// **'Last four calendar weeks, including this week'**
  String get weeklyRunVolumeNote;

  /// No description provided for @detailOfflineRoute.
  ///
  /// In en, this message translates to:
  /// **'Offline route'**
  String get detailOfflineRoute;

  /// No description provided for @detailPaceZonesEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimated using average split pace and split duration'**
  String get detailPaceZonesEstimate;

  /// No description provided for @detailPaceOutsideZones.
  ///
  /// In en, this message translates to:
  /// **'Outside the zones'**
  String get detailPaceOutsideZones;

  /// No description provided for @detailSplitAscent.
  ///
  /// In en, this message translates to:
  /// **'Ascent by split'**
  String get detailSplitAscent;

  /// No description provided for @latestTraining.
  ///
  /// In en, this message translates to:
  /// **'Latest workout'**
  String get latestTraining;

  /// No description provided for @planManage.
  ///
  /// In en, this message translates to:
  /// **'Manage plans'**
  String get planManage;

  /// No description provided for @advancedPredictionTarget.
  ///
  /// In en, this message translates to:
  /// **'Target finish time'**
  String get advancedPredictionTarget;

  /// No description provided for @advancedPredictionFaster.
  ///
  /// In en, this message translates to:
  /// **'Your target is faster than the predicted range'**
  String get advancedPredictionFaster;

  /// No description provided for @advancedPredictionWithin.
  ///
  /// In en, this message translates to:
  /// **'Your target is within the predicted range'**
  String get advancedPredictionWithin;

  /// No description provided for @advancedPredictionSlower.
  ///
  /// In en, this message translates to:
  /// **'Your target is slower than the predicted range'**
  String get advancedPredictionSlower;

  /// No description provided for @technicalPeriodCompare.
  ///
  /// In en, this message translates to:
  /// **'Period comparison'**
  String get technicalPeriodCompare;

  /// No description provided for @technicalPickPaceZone.
  ///
  /// In en, this message translates to:
  /// **'Pace zone'**
  String get technicalPickPaceZone;

  /// No description provided for @technicalPeriodNote.
  ///
  /// In en, this message translates to:
  /// **'Both periods end today and use the same pace zone'**
  String get technicalPeriodNote;

  /// No description provided for @runningReviewZoneLoad.
  ///
  /// In en, this message translates to:
  /// **'Running load by intensity'**
  String get runningReviewZoneLoad;

  /// No description provided for @raceCountdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Race countdown'**
  String get raceCountdownTitle;

  /// No description provided for @raceCountdownEmpty.
  ///
  /// In en, this message translates to:
  /// **'No upcoming races'**
  String get raceCountdownEmpty;

  /// No description provided for @technicalByWorkout.
  ///
  /// In en, this message translates to:
  /// **'By workout'**
  String get technicalByWorkout;

  /// No description provided for @advancedPredictionOpen.
  ///
  /// In en, this message translates to:
  /// **'Compare a goal time'**
  String get advancedPredictionOpen;

  /// No description provided for @advancedPredictionHistory.
  ///
  /// In en, this message translates to:
  /// **'Results at this distance'**
  String get advancedPredictionHistory;

  /// No description provided for @advancedPredictionHistoryGoal.
  ///
  /// In en, this message translates to:
  /// **'Past races that met the goal'**
  String get advancedPredictionHistoryGoal;

  /// No description provided for @advancedPredictionNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No same-distance results in this period'**
  String get advancedPredictionNoHistory;

  /// No description provided for @statisticsSport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get statisticsSport;

  /// No description provided for @statisticsSportEmpty.
  ///
  /// In en, this message translates to:
  /// **'No workouts of this type in this period'**
  String get statisticsSportEmpty;

  /// No description provided for @detailHeartRateTrend.
  ///
  /// In en, this message translates to:
  /// **'Heart rate'**
  String get detailHeartRateTrend;

  /// No description provided for @detailRecordedPower.
  ///
  /// In en, this message translates to:
  /// **'Running power'**
  String get detailRecordedPower;

  /// No description provided for @detailAltitudeTrend.
  ///
  /// In en, this message translates to:
  /// **'Elevation profile'**
  String get detailAltitudeTrend;

  /// No description provided for @detailRecordedTrend.
  ///
  /// In en, this message translates to:
  /// **'Watch samples by elapsed time'**
  String get detailRecordedTrend;

  /// No description provided for @technicalSelectFirstPeriod.
  ///
  /// In en, this message translates to:
  /// **'First period'**
  String get technicalSelectFirstPeriod;

  /// No description provided for @technicalSelectSecondPeriod.
  ///
  /// In en, this message translates to:
  /// **'Second period'**
  String get technicalSelectSecondPeriod;

  /// No description provided for @abilityRadarTitle.
  ///
  /// In en, this message translates to:
  /// **'5D running profile'**
  String get abilityRadarTitle;

  /// No description provided for @abilityRadarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Physiological & biomechanical balance across 5 dimensions'**
  String get abilityRadarSubtitle;

  /// No description provided for @abilityDimEndurance.
  ///
  /// In en, this message translates to:
  /// **'Endurance'**
  String get abilityDimEndurance;

  /// No description provided for @abilityDimSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get abilityDimSpeed;

  /// No description provided for @abilityDimThreshold.
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get abilityDimThreshold;

  /// No description provided for @abilityDimStability.
  ///
  /// In en, this message translates to:
  /// **'Pacing'**
  String get abilityDimStability;

  /// No description provided for @abilityDimEconomy.
  ///
  /// In en, this message translates to:
  /// **'Economy'**
  String get abilityDimEconomy;

  /// No description provided for @abilityProfileBalanced.
  ///
  /// In en, this message translates to:
  /// **'Well-balanced'**
  String get abilityProfileBalanced;

  /// No description provided for @abilityProfileAerobic.
  ///
  /// In en, this message translates to:
  /// **'Endurance-led'**
  String get abilityProfileAerobic;

  /// No description provided for @abilityProfileSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed-led'**
  String get abilityProfileSpeed;

  /// No description provided for @abilityProfileThreshold.
  ///
  /// In en, this message translates to:
  /// **'Threshold-strong'**
  String get abilityProfileThreshold;

  /// No description provided for @abilityProfileSteady.
  ///
  /// In en, this message translates to:
  /// **'Steady pacer'**
  String get abilityProfileSteady;

  /// No description provided for @abilityProfileEconomical.
  ///
  /// In en, this message translates to:
  /// **'Economical gait'**
  String get abilityProfileEconomical;

  /// No description provided for @abilityProfileInsufficient.
  ///
  /// In en, this message translates to:
  /// **'Building baseline'**
  String get abilityProfileInsufficient;

  /// No description provided for @abilityFocusHint.
  ///
  /// In en, this message translates to:
  /// **'Focus area: {dimension}'**
  String abilityFocusHint(String dimension);

  /// No description provided for @predictionPowerBasis.
  ///
  /// In en, this message translates to:
  /// **'Prediction power {power}'**
  String predictionPowerBasis(String power);

  /// No description provided for @racePredictionSourcePower.
  ///
  /// In en, this message translates to:
  /// **'Power kinetics'**
  String get racePredictionSourcePower;

  /// No description provided for @loadStatusCoachBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced load and recovery — steady progression zone'**
  String get loadStatusCoachBalanced;

  /// No description provided for @loadStatusCoachReady.
  ///
  /// In en, this message translates to:
  /// **'Fresh & primed — fitness outweighs short-term fatigue'**
  String get loadStatusCoachReady;

  /// No description provided for @loadStatusCoachTired.
  ///
  /// In en, this message translates to:
  /// **'Short-term fatigue leads fitness — ease off or recover'**
  String get loadStatusCoachTired;

  /// No description provided for @settingsSectionAccount.
  ///
  /// In en, this message translates to:
  /// **'Account & sync'**
  String get settingsSectionAccount;

  /// No description provided for @settingsSectionSync.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get settingsSectionSync;

  /// No description provided for @settingsSectionAi.
  ///
  /// In en, this message translates to:
  /// **'AI Coach'**
  String get settingsSectionAi;

  /// No description provided for @settingsSectionData.
  ///
  /// In en, this message translates to:
  /// **'Data & privacy'**
  String get settingsSectionData;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsSectionAbout;

  /// No description provided for @settingsAiSubtitleReady.
  ///
  /// In en, this message translates to:
  /// **'Enabled · {model}'**
  String settingsAiSubtitleReady(String model);

  /// No description provided for @settingsAiSubtitleDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get settingsAiSubtitleDisabled;

  /// No description provided for @settingsAiSubtitleUnconfigured.
  ///
  /// In en, this message translates to:
  /// **'API key not configured'**
  String get settingsAiSubtitleUnconfigured;

  /// No description provided for @settingsClearDataHint.
  ///
  /// In en, this message translates to:
  /// **'Clears local library and auth metadata; cloud data stays'**
  String get settingsClearDataHint;

  /// No description provided for @detailShowMoreMetrics.
  ///
  /// In en, this message translates to:
  /// **'More metrics'**
  String get detailShowMoreMetrics;

  /// No description provided for @detailHideMoreMetrics.
  ///
  /// In en, this message translates to:
  /// **'Less metrics'**
  String get detailHideMoreMetrics;

  /// No description provided for @detailSplitsTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get detailSplitsTotal;

  /// No description provided for @detailSplitColumn.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get detailSplitColumn;

  /// No description provided for @detailSplitDuration.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get detailSplitDuration;

  /// No description provided for @detailChartAvg.
  ///
  /// In en, this message translates to:
  /// **'Avg'**
  String get detailChartAvg;

  /// No description provided for @detailChartBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get detailChartBest;

  /// No description provided for @detailChartMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get detailChartMax;

  /// No description provided for @detailElevationGain.
  ///
  /// In en, this message translates to:
  /// **'Ascent'**
  String get detailElevationGain;

  /// No description provided for @detailElevationLoss.
  ///
  /// In en, this message translates to:
  /// **'Descent'**
  String get detailElevationLoss;

  /// No description provided for @detailAerobicEfficiency.
  ///
  /// In en, this message translates to:
  /// **'Aerobic eff.'**
  String get detailAerobicEfficiency;

  /// No description provided for @detailViewAiAndQuality.
  ///
  /// In en, this message translates to:
  /// **'AI review & quality'**
  String get detailViewAiAndQuality;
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
