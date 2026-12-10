// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceTheme => 'Theme';

  @override
  String get appearanceSystem => 'Follow system';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceDark => 'Dark';

  @override
  String get appearanceSystemAccent => 'Use system accent';

  @override
  String get appearanceSystemAccentHint =>
      'Apply your device’s accent color to controls and navigation.';

  @override
  String get appearanceSystemAccentUnavailable =>
      'This device uses the PaceWise palette.';

  @override
  String get appearanceSaveFailed =>
      'Couldn’t save appearance settings. Try again.';

  @override
  String get chartReadout => 'Chart data';

  @override
  String get appTitle => 'Smart Run AI';

  @override
  String get navOverview => 'Overview';

  @override
  String get navCompare => 'Compare';

  @override
  String get navRunner => 'Runner';

  @override
  String get navAnalysis => 'Analysis';

  @override
  String get navTraining => 'Training';

  @override
  String get runnerRecords => 'Workouts';

  @override
  String get runnerStatus => 'My status';

  @override
  String get runnerStatistics => 'Statistics';

  @override
  String get analysisFitness => 'Fitness';

  @override
  String get analysisPower => 'Power';

  @override
  String get analysisTechnical => 'Technique';

  @override
  String get trainingRaces => 'Races';

  @override
  String get trainingLog => 'Log';

  @override
  String get trainingPlan => 'Plan';

  @override
  String get logNoTraining => 'No training on this day';

  @override
  String get logNoTrainingBody => 'Choose another day or sync new workouts.';

  @override
  String get logPlanned => 'Planned';

  @override
  String get logActual => 'Actual';

  @override
  String get logActualVsPlanned => 'Actual vs planned';

  @override
  String get logAiAnalysis => 'AI training analysis';

  @override
  String aiDayAnalysisPrompt(String date) {
    return 'Review my workout on $date, including pace, heart rate, load and recovery.';
  }

  @override
  String get aiWeekAnalysisPrompt =>
      'Analyze my last 7 days of training, including volume, load, recovery and next steps.';

  @override
  String get aiWeeklySummaryPrompt => 'Weekly summary prompt';

  @override
  String get logDayAnalysis => 'Single-day review';

  @override
  String get logWeekAnalysis => 'Last 7 days';

  @override
  String get logWeeklySummary => 'Weekly summary';

  @override
  String get logAnalyzeDisabled =>
      'Sync at least one workout before asking for analysis.';

  @override
  String get logDayAnalysisDisabled =>
      'Select a day with one workout to open its review.';

  @override
  String get logWeekAnalysisDisabled => 'No workouts in the last 7 days yet.';

  @override
  String get logWeeklySummaryDisabled =>
      'No workouts in the last complete week yet.';

  @override
  String get logNoPlan => 'No plan';

  @override
  String get navRaces => 'Races';

  @override
  String get navSettings => 'Settings';

  @override
  String get noTrainingData => 'No training data yet';

  @override
  String get connectZepp => 'Connect Zepp';

  @override
  String get currentPower => 'Current power';

  @override
  String get distance30d => '30-day distance';

  @override
  String get averagePace => 'Average pace';

  @override
  String get metricNoData => 'No data';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get localOnly => 'Your data stays on this device';

  @override
  String get version => 'Version';

  @override
  String get window30 => '30 days';

  @override
  String get window90 => '90 days';

  @override
  String get window180 => '180 days';

  @override
  String get analysisReady => 'Analysis engine ready';

  @override
  String get waitingForBridge => 'Waiting for the Flutter–Rust bridge';

  @override
  String get settingsAccount => 'Account';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncing => 'Syncing…';

  @override
  String get syncDone => 'Sync complete';

  @override
  String get syncFailed => 'Sync failed';

  @override
  String get syncWindow90 => 'Last 90 days';

  @override
  String get settingsNotConnected => 'Not connected';

  @override
  String get connectionBannerBody =>
      'Connect Zepp to sync workouts, statistics and analysis.';

  @override
  String get accountConnected => 'Connected';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsDataDir => 'Data folder';

  @override
  String get settingsAppData => 'App data';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get settingsAbout => 'About';

  @override
  String get raceEmpty => 'No race plans yet';

  @override
  String get raceAdd => 'Add race';

  @override
  String get raceSummaryTitle => 'Race summary';

  @override
  String raceHalfCount(int count) {
    return '$count half marathons';
  }

  @override
  String raceFullCount(int count) {
    return '$count marathons';
  }

  @override
  String get racePbHalf => 'Half marathon PB';

  @override
  String get racePbFull => 'Marathon PB';

  @override
  String get racePbEmpty => 'No finish time recorded yet';

  @override
  String get raceRecentResults => 'Recent five results';

  @override
  String get raceRecentResultsEmpty => 'Record finish times to see a trend';

  @override
  String get retry => 'Retry';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get last30Days => 'Last 30 days';

  @override
  String get vsPrevious => 'vs previous';

  @override
  String get powerTrend => 'Current power trend';

  @override
  String get viewComparison => 'View comparison';

  @override
  String get recentTraining => 'Recent training';

  @override
  String get recentTrainingNote => 'Latest synced workouts · tap for details';

  @override
  String get workoutTypeRun => 'Run';

  @override
  String get workoutTypeTrailRun => 'Trail run';

  @override
  String get workoutTypeTreadmill => 'Treadmill';

  @override
  String get workoutTypeWalk => 'Walk';

  @override
  String get workoutTypeRide => 'Ride';

  @override
  String get workoutTypeSwim => 'Swim';

  @override
  String get workoutTypeStrength => 'Strength';

  @override
  String get workoutTypeHike => 'Hike';

  @override
  String workoutsCount(int count) {
    return '$count workouts';
  }

  @override
  String get privacyTitle => 'Your data stays on this device';

  @override
  String get privacyBody =>
      'Training data is stored locally. Watch data is read from the official Zepp API only when you tap sync — never in the background, and raw health data is never uploaded.';

  @override
  String get privacyOk => 'Got it';

  @override
  String get privacySectionTitle => 'Privacy';

  @override
  String get privacySectionBody =>
      'Training data stays on this device. Sync reads incremental data from the official Zepp API only when you start it; nothing is uploaded in the background.';

  @override
  String get syncNotAuthorized => 'Connect your Zepp account before syncing';

  @override
  String get syncWindowFirst => 'First sync: last 365 days';

  @override
  String get syncWindowLater => 'Sync last 180 days';

  @override
  String get syncWindow180Short => 'Last 180 days';

  @override
  String get syncWindowIncremental => 'Incremental';

  @override
  String lastSyncAt(String time) {
    return 'Last sync $time';
  }

  @override
  String get neverSynced => 'Not synced yet';

  @override
  String get metricPower => 'Current power';

  @override
  String get metricDistance => 'Distance';

  @override
  String get metricPace => 'Average pace';

  @override
  String get metricLoad => 'Training load';

  @override
  String get metricRecovery => 'Recovery';

  @override
  String get metricPowerInfo =>
      'Current power is the 42-day rolling average of each workout\'s instant power, based on heart rate and stable segments. Result power blends recent best efforts across distances; they serve different purposes.';

  @override
  String get metricDistanceInfo =>
      'Total running distance (road, trail and treadmill) in the selected window.';

  @override
  String get metricPaceInfo =>
      'Distance-weighted average pace from moving time. Lower is better.';

  @override
  String get metricLoadInfo =>
      'TRIMP accumulated from heart rate and duration; the weekly average is mapped to 0–1000.';

  @override
  String get metricRecoveryInfo =>
      'Share of days with a fully recovered score in the selected window.';

  @override
  String get metricInfoAction => 'Metric details';

  @override
  String get thisPeriod => 'This period';

  @override
  String get previousPeriod => 'Previous period';

  @override
  String deltaUp(String value) {
    return 'up $value';
  }

  @override
  String deltaDown(String value) {
    return 'down $value';
  }

  @override
  String deltaMore(String value) {
    return '$value more';
  }

  @override
  String deltaLess(String value) {
    return '$value less';
  }

  @override
  String deltaFaster(String value) {
    return '${value}s faster';
  }

  @override
  String deltaSlower(String value) {
    return '${value}s slower';
  }

  @override
  String get deltaFlat => 'flat';

  @override
  String get deltaUnknown => 'not comparable';

  @override
  String get insightTitle => 'What changed';

  @override
  String insightPower(String value, String change) {
    return 'Power $value, $change vs the previous period.';
  }

  @override
  String insightDistance(String value, String change) {
    return 'Distance $value km, $change vs the previous period.';
  }

  @override
  String insightPace(String value, String change) {
    return 'Average pace $value/km, $change vs the previous period.';
  }

  @override
  String insightRace(int days, String name, String pace) {
    return '$days days until $name; target pace $pace/km.';
  }

  @override
  String get insightNoRace =>
      'No upcoming race yet. Add one to connect training with a goal.';

  @override
  String get insightEmpty =>
      'Sync your training data to see this period compared with the last.';

  @override
  String get expand => 'Expand';

  @override
  String get collapse => 'Collapse';

  @override
  String get dataIncomplete => 'Incomplete data';

  @override
  String get calibratedUnits => 'Units are normalized before comparison';

  @override
  String get weeklyAverage => 'Weekly avg';

  @override
  String get fullyRecovered => 'Recovery near baseline';

  @override
  String get loadEasy => 'Easy';

  @override
  String get loadModerate => 'Moderate';

  @override
  String get loadHard => 'Hard';

  @override
  String get raceName => 'Race name';

  @override
  String get raceDate => 'Race date';

  @override
  String get raceDistance => 'Distance';

  @override
  String get raceTargetPace => 'Target pace';

  @override
  String get raceResult => 'Finish time';

  @override
  String get raceResultHint => 'e.g. 1:45:30 or 42:10';

  @override
  String get raceResultInvalid => 'Use h:mm:ss or m:ss';

  @override
  String get raceResultPace => 'Finish pace';

  @override
  String get raceNameHint => 'e.g. City Marathon';

  @override
  String get raceDistanceHint => 'e.g. 42.195';

  @override
  String get racePaceHint => 'e.g. 4:30';

  @override
  String get raceNewTitle => 'New race plan';

  @override
  String get raceEditTitle => 'Edit race plan';

  @override
  String get raceSaved => 'Race plan saved';

  @override
  String get raceDeleted => 'Race plan deleted';

  @override
  String get raceDeleteTitle => 'Delete this race plan?';

  @override
  String get raceDeleteBody => 'This cannot be undone.';

  @override
  String get raceEnded => 'Finished';

  @override
  String get raceToday => 'Today';

  @override
  String raceDaysLeft(int days) {
    return '$days days to go';
  }

  @override
  String get raceReview => 'Review';

  @override
  String get raceReviewTitle => 'Race review';

  @override
  String get raceReviewTargetPace => 'Target pace';

  @override
  String get raceReviewActualPace => 'Race-day pace';

  @override
  String get raceReviewActualDistance => 'Race-day distance';

  @override
  String get raceReviewNoRecord => 'No workout found on race day.';

  @override
  String raceReviewFaster(String value) {
    return '${value}s faster than target';
  }

  @override
  String raceReviewSlower(String value) {
    return '${value}s slower than target';
  }

  @override
  String get raceReviewEven => 'Matched the target';

  @override
  String get raceNameInvalid => 'Enter a name of 1–30 characters.';

  @override
  String get raceDateInvalid => 'The date cannot be earlier than today.';

  @override
  String get raceDistanceInvalid => 'Enter a distance between 0.1 and 100 km.';

  @override
  String get racePaceInvalid => 'Use X:XX, for example 4:30.';

  @override
  String accountConnectedAs(String name) {
    return 'Connected as $name';
  }

  @override
  String get accountNeedsReauth => 'Authorization expired — reconnect';

  @override
  String get accountDisconnect => 'Disconnect';

  @override
  String get accountDisconnected => 'Disconnected';

  @override
  String get authStartFailed => 'Could not start authorization. Try again.';

  @override
  String get accountDisconnectTitle => 'Disconnect Zepp account?';

  @override
  String get accountDisconnectBody =>
      'You can no longer sync training data. Existing data stays on this device.';

  @override
  String get authWaiting => 'Waiting for browser authorization…';

  @override
  String get authHint =>
      'Complete authorization in the browser, then return to the app.';

  @override
  String get authOpenFailed =>
      'Could not open the browser. Copy the link and open it manually.';

  @override
  String get authCopyLink => 'Copy link';

  @override
  String get authLinkCopied => 'Link copied';

  @override
  String get authSuccess => 'Account connected';

  @override
  String get authDenied => 'Authorization was denied';

  @override
  String get authExpired => 'Authorization expired. Try again.';

  @override
  String get authFailed => 'Authorization failed. Try again.';

  @override
  String get performancePowerEmpty =>
      'Run a valid effort from 3K to marathon to see result power';

  @override
  String get performanceWindowNote => 'Last 180 days vs previous 180 days';

  @override
  String get powerEstimated => 'HR estimate';

  @override
  String performanceBasis(String distance, String time) {
    return 'Based on $distance in $time';
  }

  @override
  String get racePredictions => 'Race predictions';

  @override
  String get racePredictionNote =>
      'Equivalent times from recent results and the Daniels / Riegel models';

  @override
  String racePredictionBasis(String basis) {
    return 'Based on $basis';
  }

  @override
  String get racePredictionModelInfo =>
      'Recent same-distance results come first. Cross-distance estimates use Daniels equivalents, with the slower of Daniels and Riegel for half and full marathons. A personal Riegel exponent requires race results on separate dates and at different distances. Ranges are heuristics based on recency and model disagreement.';

  @override
  String get racePredictionSourceRace => 'Race result';

  @override
  String get racePredictionSourceRecent => 'Recent effort';

  @override
  String get racePredictionSourceModel => 'Model';

  @override
  String get predictionDistanceColumn => 'Distance';

  @override
  String get predictionTimeColumn => 'Predicted time';

  @override
  String get predictionPaceColumn => 'Pace';

  @override
  String get predictionConfidenceColumn => 'Confidence';

  @override
  String predictionRange(String range) {
    return 'Range $range';
  }

  @override
  String get predictionBasisTitle => 'Basis';

  @override
  String get performancePowerTrend => 'Result-based power trend';

  @override
  String get racePowerHr => 'HR-based power';

  @override
  String get racePowerResult => 'Result-based power';

  @override
  String get racePrediction5K => '5K';

  @override
  String get racePrediction10K => '10K';

  @override
  String get racePredictionHalf => 'Half marathon';

  @override
  String get racePredictionMarathon => 'Marathon';

  @override
  String get racePredictionEmpty =>
      'Run a valid effort from 3K to marathon to unlock race predictions';

  @override
  String get workoutDetailTitle => 'Workout details';

  @override
  String get instantPower => 'Instant power';

  @override
  String get instantPowerInfo =>
      'Estimated from this workout\'s stable-segment pace, heart rate and grade. It reflects that day only.';

  @override
  String get instantPowerEmpty =>
      'Not enough stable segments to estimate instant power for this workout';

  @override
  String instantPowerStable(String time) {
    return 'Stable $time';
  }

  @override
  String instantPowerConfidence(String level) {
    return 'Confidence $level';
  }

  @override
  String get confidenceHigh => 'High';

  @override
  String get confidenceMedium => 'Medium';

  @override
  String get confidenceLow => 'Low';

  @override
  String get racePower => 'Result power';

  @override
  String get racePowerInfo =>
      'A Daniels VDOT blended from your best efforts at each distance in the last 180 days, weighted toward recent 5K–10K evidence.';

  @override
  String get personalRecords => 'Personal records';

  @override
  String get personalRecordsNote =>
      'Fastest efforts found in your local workouts';

  @override
  String get personalRecordEmpty => 'No qualifying effort yet';

  @override
  String personalRecordSecond(String time) {
    return '2nd $time';
  }

  @override
  String get personalRecordRace => 'Race result';

  @override
  String get personalRecordWatch => 'Watch record';

  @override
  String get recordDistance1600 => '1.6K';

  @override
  String get recordDistance3K => '3K';

  @override
  String get recordDistance5K => '5K';

  @override
  String get recordDistance10K => '10K';

  @override
  String get recordDistanceHalf => 'Half marathon';

  @override
  String get recordDistanceMarathon => 'Marathon';

  @override
  String get paceZones => 'Training pace zones';

  @override
  String get paceZonesNote =>
      'Daniels intensities derived from result power, falling back to HR current power when there is no result evidence. Ranges are for guidance.';

  @override
  String paceZonesBasis(String power) {
    return 'Based on HR current power $power';
  }

  @override
  String paceZonesRaceBasis(String power) {
    return 'Based on result power $power';
  }

  @override
  String get paceZonesEmpty => 'Sync more workouts to unlock pace zones';

  @override
  String get paceZoneEasy => 'Easy E';

  @override
  String get paceZoneMarathon => 'Marathon M';

  @override
  String get paceZoneThreshold => 'Threshold T';

  @override
  String get paceZoneAnaerobic => 'Anaerobic A';

  @override
  String get paceZoneInterval => 'Interval I';

  @override
  String get paceZoneRepetition => 'Repetition R';

  @override
  String get loadState => 'Training state';

  @override
  String get loadStateFitness => 'Fitness';

  @override
  String get loadStateFatigue => 'Fatigue';

  @override
  String get loadStateForm => 'Form';

  @override
  String get loadStateReady => 'Lower recent load';

  @override
  String get loadStateNormal => 'Balanced load';

  @override
  String get loadStateTired => 'Higher recent load';

  @override
  String get loadStateEmpty => 'Load data incomplete';

  @override
  String loadStateAsOf(String date) {
    return 'As of $date';
  }

  @override
  String get loadStateInfo =>
      'Fitness and fatigue are modeled from long- and short-term daily TRIMP, using 45- and 15-day decay time constants. The balance represents load history. It requires 10 usable days in the latest 14.';

  @override
  String get formTrend => 'Form trend';

  @override
  String get allWorkouts => 'All workouts';

  @override
  String get viewAll => 'View all';

  @override
  String get loadMore => 'Load more';

  @override
  String get loadFailed => 'Could not load workouts. Try again';

  @override
  String get noMoreWorkouts => 'No more workouts';

  @override
  String get workoutListEmpty => 'No workouts yet';

  @override
  String get workoutListEmptyHint =>
      'Connect Zepp and sync your first workout to get started.';

  @override
  String get workoutFilterAllTypes => 'All sports';

  @override
  String get workoutFilterAllMonths => 'All months';

  @override
  String get workoutSearchHint => 'Search workouts';

  @override
  String get workoutCloseSearch => 'Close search';

  @override
  String get workoutClearSearch => 'Clear search';

  @override
  String get workoutClearFilters => 'Clear all filters';

  @override
  String get workoutFilterEmpty => 'No workouts match the current filters';

  @override
  String get workoutCollapseMonth => 'Collapse month';

  @override
  String get workoutExpandMonth => 'Expand month';

  @override
  String get hrZones => 'Heart rate zones';

  @override
  String get hrZonesEmpty => 'No heart rate zone data';

  @override
  String get detailSummary => 'Summary';

  @override
  String get detailSplits => 'Splits';

  @override
  String get detailRoute => 'Route';

  @override
  String get detailShowMap => 'Show map';

  @override
  String get detailMapPrivacy =>
      'Map tiles are loaded from OpenStreetMap only after you tap Show map.';

  @override
  String get detailNoRoute => 'This workout has no GPS route';

  @override
  String get detailNoSplits => 'No kilometer splits recorded';

  @override
  String get detailDistance => 'Distance';

  @override
  String get detailDuration => 'Duration';

  @override
  String get detailMovingTime => 'Moving time';

  @override
  String get detailPace => 'Pace';

  @override
  String get detailAvgHr => 'Avg HR';

  @override
  String get detailMaxHr => 'Max HR';

  @override
  String get detailCadence => 'Cadence';

  @override
  String get detailStride => 'Stride';

  @override
  String get detailGroundContact => 'Ground contact';

  @override
  String get detailVerticalOscillation => 'Vertical oscillation';

  @override
  String get detailVerticalRatio => 'Vertical ratio';

  @override
  String get detailElevation => 'Elevation';

  @override
  String get detailCalories => 'Calories';

  @override
  String get detailTrainingLoad => 'Training load';

  @override
  String get detailPartial => 'partial';

  @override
  String get detailNotFound => 'This workout is no longer available';

  @override
  String detailSplitLabel(int index) {
    return 'Km $index';
  }

  @override
  String get navPlan => 'Plan';

  @override
  String get planRefresh => 'Refresh';

  @override
  String get planPublish => 'Publish to Zepp';

  @override
  String get planRetry => 'Retry';

  @override
  String get planClose => 'Close';

  @override
  String get planCancel => 'Cancel';

  @override
  String get planSave => 'Save';

  @override
  String get planLoadFailed => 'Could not load the plan';

  @override
  String get planEmptyBody =>
      'Tap any day to add a workout, then publish the plan to your Zepp watch';

  @override
  String get planMyPlan => 'My plan';

  @override
  String get planDefaultTemplates => 'Templates';

  @override
  String get planEmptyTitle => 'No plan yet';

  @override
  String get planEmptyHint =>
      'Create a plan that fits you, or start from a template';

  @override
  String get planCreate => 'Create plan';

  @override
  String get planStartTemplate => 'Start from a template';

  @override
  String get planAskAi => 'Ask AI to build a plan';

  @override
  String get planTemplateSingle => 'Single session';

  @override
  String get planTemplateSingleDesc => 'Quickly schedule one complete workout';

  @override
  String get planTemplateShort => '5–10K';

  @override
  String get planTemplateShortDesc => 'Four-week short-distance block';

  @override
  String get planTemplateHalf => 'Half marathon';

  @override
  String get planTemplateHalfDesc => '12–14 week half marathon build';

  @override
  String get planTemplateFull => 'Marathon';

  @override
  String get planTemplateFullDesc => '14–16 week marathon build';

  @override
  String get planTemplatePeriod => 'Period';

  @override
  String get planTemplateWeeks => 'weeks';

  @override
  String get planTemplateWeekStructure => 'Weekly structure';

  @override
  String get planTemplateTarget => 'Goal';

  @override
  String get planTemplateUse => 'Use this template';

  @override
  String get planTemplateLoadNote =>
      'The current editor loads the first 4 weeks. The full cycle stays visible in this preview.';

  @override
  String get auxiliaryPlansTitle => 'Auxiliary sessions';

  @override
  String get auxiliaryWarmupTitle => 'Dynamic warmup';

  @override
  String get auxiliaryWarmupDescription =>
      'A short mobility and activation routine before a run or quality session.';

  @override
  String get auxiliaryWarmupFocus => 'Mobility and activation';

  @override
  String get auxiliaryWarmupEasyJog => 'Easy jog';

  @override
  String get auxiliaryWarmupMobility => 'Leg swings and ankle circles';

  @override
  String get auxiliaryWarmupDrills => 'High knees and butt kicks';

  @override
  String get auxiliaryWarmupStrides => 'Relaxed strides';

  @override
  String get auxiliaryWarmupCooldown => 'Easy walk and breathing';

  @override
  String get auxiliaryWarmupPreview => 'Preview warmup';

  @override
  String get auxiliaryUseWarmup => 'Use this warmup';

  @override
  String get auxiliaryStrengthTitle => 'Strength training';

  @override
  String get auxiliaryStrengthDescription =>
      'A simple full-body routine for runners.';

  @override
  String get auxiliaryStrengthPreview => 'Preview strength';

  @override
  String get auxiliaryStrengthSquats => 'Squats · 3 × 10';

  @override
  String get auxiliaryStrengthCalfRaises => 'Calf raises · 3 × 12';

  @override
  String get auxiliaryStrengthSingleLegDeadlift =>
      'Single-leg deadlift · 3 × 8 per side';

  @override
  String get auxiliaryStrengthGluteBridge => 'Glute bridge · 3 × 12';

  @override
  String get auxiliaryStrengthPlank => 'Plank · 3 × 30 sec';

  @override
  String get auxiliaryStrengthSidePlank => 'Side plank · 3 × 20 sec per side';

  @override
  String get auxiliaryStrengthReferenceOnly =>
      'Reference only. Zepp publishing currently supports running, cycling and swimming, so this routine is not pushed to the watch.';

  @override
  String get planTemplateSaveAsTitle => 'Save the current plan?';

  @override
  String get planTemplateSaveAsBody =>
      'Save the current plan to Saved plans and load this template, or replace the editor content. Nothing is sent to the watch until you publish.';

  @override
  String get planTemplateSaveAs => 'Save as new plan';

  @override
  String get planTemplateReplaceTitle => 'Replace the current plan?';

  @override
  String get planTemplateReplaceBody =>
      'This replaces the plan in the editor. Nothing is sent to the watch until you publish.';

  @override
  String get planTemplateReplace => 'Replace current plan';

  @override
  String get planTemplateLoaded => 'Template loaded into the editor';

  @override
  String get planSavedPlans => 'Saved plans';

  @override
  String get planSnapshotsEmptyTitle => 'No saved plans';

  @override
  String get planSnapshotsEmptyBody =>
      'Save the current plan before loading a template.';

  @override
  String planSnapshotDefaultName(Object date) {
    return 'My plan · $date';
  }

  @override
  String get planSnapshotLoad => 'Load';

  @override
  String get planSnapshotDelete => 'Delete';

  @override
  String get planSnapshotSaved => 'Current plan saved';

  @override
  String get planSnapshotLoaded => 'Saved plan loaded';

  @override
  String get planSnapshotDeleted => 'Saved plan deleted';

  @override
  String get planSnapshotDeleteTitle => 'Delete saved plan?';

  @override
  String get planSnapshotDeleteBody =>
      'This removes the local copy. The current editor plan is not changed.';

  @override
  String get planTemplateSingleTarget => 'One complete session';

  @override
  String get planTemplateShortTarget => '5–10 km race';

  @override
  String get planTemplateHalfTarget => '21.1 km race';

  @override
  String get planTemplateFullTarget => '42.2 km race';

  @override
  String planTemplateWeek(int number) {
    return 'Week $number';
  }

  @override
  String get planTemplateEasy => 'Easy run';

  @override
  String get planTemplateTempo => 'Tempo run';

  @override
  String get planTemplateLong => 'Long run';

  @override
  String get planTemplateEasyFocus => 'Aerobic endurance';

  @override
  String get planTemplateTempoFocus => 'Threshold control';

  @override
  String get planTemplateLongFocus => 'Endurance';

  @override
  String get planTemplateEasyDesc =>
      'Keep a conversational effort and a relaxed cadence.';

  @override
  String get planTemplateTempoDesc =>
      'Warm up, hold a steady threshold effort, then cool down.';

  @override
  String get planTemplateLongDesc =>
      'Build time on feet with a comfortable, controlled effort.';

  @override
  String get planTemplateSingleDescLong =>
      'A balanced session with warm-up, main set and cool-down.';

  @override
  String planSummary(int count, String duration) {
    return '$count sessions · $duration';
  }

  @override
  String get planRest => 'Rest';

  @override
  String get planUncertain =>
      'The watch side could not be confirmed last time. Publish again to line it up';

  @override
  String get planWeekInSync => 'Synced';

  @override
  String get planWeekNotSent => 'Not sent';

  @override
  String get planWeekUncertain => 'Uncertain';

  @override
  String planIssuesBanner(int count) {
    return '$count issues block publishing';
  }

  @override
  String get planIssuesReview => 'Review';

  @override
  String get planIssuesTitle => 'Fix these first';

  @override
  String get planEditWorkout => 'Edit workout';

  @override
  String get planAddWorkout => 'Add workout';

  @override
  String get planDeleteWorkout => 'Remove this workout';

  @override
  String get planSport => 'Sport';

  @override
  String get planSportRunning => 'Running';

  @override
  String get planSportCycling => 'Cycling';

  @override
  String get planSportPoolSwim => 'Pool swim';

  @override
  String get planSportOpenWater => 'Open water';

  @override
  String get planVariant => 'Type';

  @override
  String get planVariantOutdoor => 'Outdoor';

  @override
  String get planVariantIndoor => 'Indoor';

  @override
  String get planVariantTreadmill => 'Treadmill';

  @override
  String get planVariantTrack => 'Track';

  @override
  String get planVariantTrail => 'Trail';

  @override
  String get planVariantMountain => 'Mountain';

  @override
  String get planName => 'Workout name';

  @override
  String get planNameRequired => 'Give this workout a name';

  @override
  String get planFocus => 'Focus';

  @override
  String get planFocusHint => 'e.g. Build endurance';

  @override
  String get planFocusRequired => 'Add a short focus';

  @override
  String get planDescription => 'Description';

  @override
  String get planDescriptionRequired => 'Describe the workout';

  @override
  String get planSteps => 'Steps';

  @override
  String get planAddStep => 'Add step';

  @override
  String get planAddRepeat => 'Add repeat';

  @override
  String get planRepeat => 'Repeat';

  @override
  String get planRepeatTimes => 'Times';

  @override
  String planStepLabel(int index) {
    return 'Step $index';
  }

  @override
  String get planStepKind => 'Kind';

  @override
  String get planStepRemove => 'Remove step';

  @override
  String get planKindWarmup => 'Warm-up';

  @override
  String get planKindActive => 'Main';

  @override
  String get planKindInterval => 'Interval';

  @override
  String get planKindRecovery => 'Recovery';

  @override
  String get planKindRest => 'Rest';

  @override
  String get planKindCooldown => 'Cool-down';

  @override
  String get planDuration => 'Length';

  @override
  String get planUnitLabel => 'Unit';

  @override
  String get planUnitSeconds => 'sec';

  @override
  String get planUnitMinutes => 'min';

  @override
  String get planUnitHours => 'hr';

  @override
  String get planUnitMeters => 'm';

  @override
  String get planUnitKilometers => 'km';

  @override
  String get planTarget => 'Target';

  @override
  String get planTargetOpen => 'No target';

  @override
  String get planTargetHeartRate => 'Heart rate';

  @override
  String get planTargetPace => 'Pace';

  @override
  String get planTargetPower => 'Power';

  @override
  String get planHrLow => 'HR low';

  @override
  String get planHrHigh => 'HR high';

  @override
  String get planPaceFast => 'Fast pace';

  @override
  String get planPaceSlow => 'Slow pace';

  @override
  String get planPowerLow => 'Power low';

  @override
  String get planPowerHigh => 'Power high';

  @override
  String get planNoSteps => 'Add at least one step';

  @override
  String get planStepsRequired => 'Add at least one step first.';

  @override
  String get planInvalidNumber => 'Enter a valid number';

  @override
  String get planInvalidPace => 'Use m:ss, e.g. 5:30';

  @override
  String get planSwimNoPace => 'Swimming does not use pace targets';

  @override
  String get planPublishNeedsAuth =>
      'Connect Zepp in Settings before publishing';

  @override
  String get planPublishConfirmTitle => 'Publish to Zepp?';

  @override
  String get planPublishConfirmBody =>
      'These days will change. Publishing replaces whole 7-day windows, so every affected window starting today is re-sent.';

  @override
  String get planPreviewEmpty => 'No changes in these days';

  @override
  String get planPreviewWarnings =>
      'Some names or targets are longer than the watch shows; the plan still publishes.';

  @override
  String get planChangeAdded => 'Added';

  @override
  String get planChangeRemoved => 'Removed';

  @override
  String get planChangeReplaced => 'Replaced';

  @override
  String get planPublishNow => 'Publish';

  @override
  String get planClearConfirmTitle => 'Clear these days?';

  @override
  String get planClearConfirmBody =>
      'This publish removes workouts already sent to the watch.';

  @override
  String get planClearConfirm => 'Clear and publish';

  @override
  String get planNoChanges => 'Nothing to publish';

  @override
  String get planPublished => 'Published to Zepp';

  @override
  String get planPublishedBody =>
      'Your plan is on Zepp and will reach the watch on its next sync.';

  @override
  String get planPublishedPartial =>
      'Some weeks did not arrive; the next publish will retry them';

  @override
  String get planPublishFailed => 'Publish failed';

  @override
  String get planStateSent => 'Delivered';

  @override
  String get planStateRejected => 'Rejected';

  @override
  String get planStateUnknown => 'Uncertain';

  @override
  String get planIssueBadDate => 'Invalid date';

  @override
  String get planIssueRange => 'Workout date is outside the plan range';

  @override
  String get planIssueEmpty => 'This workout needs at least one step';

  @override
  String get planIssuePastDate => 'Cannot plan in the past';

  @override
  String get planIssueTooFar => 'Too far ahead; up to 8 weeks';

  @override
  String get planIssueSameDay => 'Two workouts on one day are not verified';

  @override
  String get planIssueSport => 'The watch cannot take this sport';

  @override
  String get planIssueVariant => 'This subtype does not match the sport';

  @override
  String get planIssueName => 'Name is empty or too long';

  @override
  String get planIssueNameTruncated =>
      'Names over 14 characters are truncated on the watch';

  @override
  String get planIssueFocus => 'Add a focus';

  @override
  String get planIssueFocusLong => 'Focus is too long';

  @override
  String get planIssueDescription => 'Add a description';

  @override
  String get planIssueDescriptionLong => 'Description is too long';

  @override
  String get planIssueTooManySteps => 'Too many steps';

  @override
  String get planIssueWorkoutTooLong => 'This workout is too long';

  @override
  String get planIssueRepeat => 'Invalid repeat count';

  @override
  String get planIssueNestedRepeat => 'Repeats cannot be nested';

  @override
  String get planIssueStepKind => 'Unknown step kind';

  @override
  String get planIssueDuration => 'Invalid length for this step';

  @override
  String get planIssueDistance => 'Invalid distance for this step';

  @override
  String get planIssueTarget => 'Invalid target';

  @override
  String get planIssueHeartRate => 'Heart rate is out of range';

  @override
  String get planIssuePace => 'Pace is out of range';

  @override
  String get planIssuePower => 'Power is out of range';

  @override
  String get planIssueSwimPace => 'Swimming does not support pace targets';

  @override
  String get planIssueNoteLong => 'Step note is too long';

  @override
  String get planIssueRest => 'Could not read the rest day';

  @override
  String get planIssueGeneric => 'This workout needs a fix';

  @override
  String get qualityTitle => 'Training quality';

  @override
  String get qualityInfo =>
      'Combines plan completion, pacing stability, heart-rate target, load/recovery and your feedback. Missing parts are not treated as zero; the score reviews execution, not medical fitness.';

  @override
  String get qualityScore => 'Quality score';

  @override
  String get qualityConfidence => 'Confidence';

  @override
  String get qualityCompletion => 'Completion';

  @override
  String get qualityPacing => 'Pacing stability';

  @override
  String get qualityHeartRate => 'Heart-rate target';

  @override
  String get qualityLoadRecovery => 'Load & recovery';

  @override
  String get qualityFeedback => 'How it felt';

  @override
  String get qualityNoData => 'Not enough data to score this workout';

  @override
  String get qualityPaceBasisMainSet =>
      'Pacing stability uses the main set only; warm-up and cool-down are excluded.';

  @override
  String get qualityPaceBasisWholeRun =>
      'No usable plan segments were found, so pacing uses the whole run.';

  @override
  String get qualityPaceBasisVariableSession =>
      'Pace varied widely. Without a plan, this could be intervals or a variable run, so pacing stability is not penalized.';

  @override
  String get qualityPaceBasisInterval =>
      'Interval sessions are scored against the planned intensity; pace changes are expected.';

  @override
  String get qualityPaceBasisUnavailable =>
      'Fewer than two complete main-set splits are available, so pacing is not scored.';

  @override
  String get detailWarmup => 'Warm-up';

  @override
  String get detailMainSet => 'Main set';

  @override
  String get detailCooldown => 'Cool-down';

  @override
  String get detailUnlabeled => 'Unlabeled';

  @override
  String get detailMainSetPace => 'Main-set pace';

  @override
  String get detailMainSetHr => 'Main-set heart rate';

  @override
  String qualityCompletionValue(Object value) {
    return '$value complete';
  }

  @override
  String get gradeExcellent => 'Excellent';

  @override
  String get gradeGood => 'Good';

  @override
  String get gradeFair => 'Fair';

  @override
  String get gradePoor => 'Needs adjustment';

  @override
  String get gradeUnknown => 'Not enough data';

  @override
  String get suggestionShortSession =>
      'The session was short. Protect a full training window next time.';

  @override
  String get suggestionOverSession =>
      'This exceeded the plan; watch the extra load and recovery.';

  @override
  String get suggestionPacingVariable =>
      'Pacing varied widely. For steady runs, start controlled and hold it.';

  @override
  String get suggestionHrOffTarget =>
      'Average heart rate missed the target. Check the warm-up and intensity next time.';

  @override
  String get suggestionSubjectiveFatigue =>
      'You felt low on energy. Prioritize recovery before another similar session.';

  @override
  String get suggestionRecoveryNeeded =>
      'Load is high or recovery is low. Reduce intensity or take a rest day.';

  @override
  String get suggestionMaintainProgress =>
      'Steady execution. Keep the current training rhythm.';

  @override
  String get suggestionMoreData =>
      'Add heart rate, splits or plan details before scoring again.';

  @override
  String get planReviewTitle => 'Plan review';

  @override
  String planReviewSubtitle(int days) {
    return 'Last $days days';
  }

  @override
  String get planReviewScore => 'Plan score';

  @override
  String get planReviewCompletion => 'Completion';

  @override
  String get planReviewVolume => 'Volume completed';

  @override
  String get planReviewAvgQuality => 'Average quality';

  @override
  String planReviewCompleted(int count) {
    return '$count completed';
  }

  @override
  String planReviewMissed(int count) {
    return '$count missed';
  }

  @override
  String planReviewExtra(int count) {
    return '$count extra';
  }

  @override
  String get workoutFilterPageEmpty => 'No matches in the loaded workouts';

  @override
  String planReviewPartial(int count) {
    return 'Partially completed $count';
  }

  @override
  String planReviewUnverified(int count) {
    return 'Insufficient data for $count';
  }

  @override
  String get planReviewDetails => 'View day-by-day review';

  @override
  String get planReviewEmpty => 'No delivered plan sessions yet';

  @override
  String get planReviewInsufficient =>
      'After a few delivered sessions, this shows completion, volume and quality.';

  @override
  String get reviewDone => 'Done';

  @override
  String get reviewMissed => 'Missed';

  @override
  String get reviewPartial => 'Partially completed';

  @override
  String get reviewUnverified => 'Insufficient data';

  @override
  String get reviewExtra => 'Extra';

  @override
  String get reviewNone => 'Rest';

  @override
  String get insightAdherenceStrong =>
      'Strong plan completion and a steady training rhythm.';

  @override
  String get insightAdherenceOk =>
      'Most sessions are complete. Catch up on missed key sessions.';

  @override
  String get insightAdherenceLow =>
      'Completion is low. Reduce the plan to a more realistic total first.';

  @override
  String get insightExtraSessions =>
      'You trained outside the plan. Watch cumulative load.';

  @override
  String get insightQualityLow =>
      'Average quality of completed sessions is low.';

  @override
  String get insightVolumeLow =>
      'Actual volume is below plan. Protect more complete training windows.';

  @override
  String get insightPlanEffective =>
      'This plan block was effective. Progress gradually.';

  @override
  String get insightInsufficientData =>
      'Not enough delivered plan data to review.';

  @override
  String get reviewSuggestionKeepRegularSchedule =>
      'Put key sessions on days when they are easiest to complete.';

  @override
  String get reviewSuggestionReviewExtraLoad =>
      'Reduce unplanned hard sessions and leave room for recovery.';

  @override
  String get reviewSuggestionReduceIntensityOrRecover =>
      'Lower intensity next block and recover before progressing.';

  @override
  String get reviewSuggestionAdjustPlanToTime =>
      'Shorten the plan to fit the time you actually have.';

  @override
  String get reviewSuggestionProgressGradually =>
      'Keep completion steady, then increase volume gradually.';

  @override
  String get reviewSuggestionMoreData =>
      'Publish and complete a few comparable plan sessions first.';

  @override
  String get weekdayMon => 'Mon';

  @override
  String get weekdayTue => 'Tue';

  @override
  String get weekdayWed => 'Wed';

  @override
  String get weekdayThu => 'Thu';

  @override
  String get weekdayFri => 'Fri';

  @override
  String get weekdaySat => 'Sat';

  @override
  String get weekdaySun => 'Sun';

  @override
  String get navAi => 'AI';

  @override
  String get racesEntryNote => 'Race goals, dates and target pace';

  @override
  String get performanceIncluded => 'Include in power calculation';

  @override
  String get performanceIncludedNote =>
      'Turn off to keep this workout out of performance power, race predictions and technical stats. The original record stays';

  @override
  String get performanceIncludedFailed => 'Could not save. Please try again';

  @override
  String get powerProgressTitle => 'Power change';

  @override
  String get powerProgressInfo =>
      'Instant power comes from a single workout; current power is smoothed over recent training.';

  @override
  String get powerHistoryTitle => 'Six-month power analysis';

  @override
  String get powerHistoryNote =>
      'Result-based power over the last 180 days. List view shows monthly averages.';

  @override
  String get powerHistoryChart => 'Chart';

  @override
  String get powerHistoryList => 'List';

  @override
  String get powerHistoryMonthlyAverage => 'Monthly average';

  @override
  String get powerHistoryEmpty =>
      'Not enough power history for a six-month analysis.';

  @override
  String get powerPercentileTitle => 'Percentile';

  @override
  String get powerPercentileUnavailable =>
      'No comparable data yet. A validated reference sample is required before showing a percentile.';

  @override
  String paceZonesTrainingBasis(String power) {
    return 'Estimated from recent training · $power';
  }

  @override
  String get morningTitle => 'Today\'s training guidance';

  @override
  String get morningUnavailable => 'Morning readings could not be loaded';

  @override
  String get morningInsufficient => 'Today\'s recovery evidence is incomplete';

  @override
  String get morningInsufficientAdvice =>
      'If a run is planned, start with an easy warm-up. Use how you feel to decide whether to continue with the key session.';

  @override
  String get morningEaseOff => 'Prioritize easy training or rest';

  @override
  String get morningEaseOffAdvice =>
      'Several recovery signals are outside their usual range, or a change coincides with higher recent load. Consider a shorter run, an easy run or moving the hard session.';

  @override
  String get morningWarmup => 'Warm up easily and reassess intensity';

  @override
  String get morningWarmupAdvice =>
      'Check the evidence below alongside how you feel. Shorten or ease the session if effort, breathing or heart rate differs from your usual response.';

  @override
  String get morningFollowPlan => 'Start with your existing plan';

  @override
  String get morningFollowPlanAdvice =>
      'Morning signals and recent load are within the reference range. Keep the planned intensity and volume, then adjust to how the warm-up feels.';

  @override
  String get morningDone => 'Training already recorded today';

  @override
  String get morningDoneAdvice =>
      'Review the completed session and how it felt before planning the next one.';

  @override
  String get morningSleep => 'Main sleep last night';

  @override
  String get morningShortSleep => 'Main sleep was under six hours';

  @override
  String get morningElevatedLoad =>
      'Recent load is above the longer-term level';

  @override
  String get morningAwake => 'Awake during the night';

  @override
  String get morningHrv => 'Sleep HRV';

  @override
  String get morningSleepHr => 'Sleep resting heart rate';

  @override
  String get morningRestingHr => 'Resting heart rate from sleep summary';

  @override
  String get morningOutsideToday => 'Today outside usual range';

  @override
  String get morningOutsideWeek => 'Recent median outside usual range';

  @override
  String morningLastSleep(String date) {
    return 'Latest recorded wake date: $date';
  }

  @override
  String morningSignalHistory(String baseline, int count, String recent) {
    return 'Prior 28-day baseline $baseline ($count nights) · Prior 7-day median $recent';
  }

  @override
  String morningLoadContext(
    String date,
    String longTerm,
    String shortTerm,
    String change,
  ) {
    return 'As of $date: long-term load $longTerm, short-term fatigue load $shortTerm · 7-day change in long-term load $change';
  }

  @override
  String get morningStaleLoad =>
      'This older load estimate is shown for historical context.';

  @override
  String morningPowerContext(
    String date,
    String value,
    String change,
    String effortDate,
  ) {
    return 'As of $date: heart-rate-based running power $value · 7-day change $change · Latest usable run $effortDate';
  }

  @override
  String get runningReviewTitle => 'Running intensity and pacing';

  @override
  String get runningReviewUnavailable => 'Running analysis could not be loaded';

  @override
  String get runningReviewNoData => 'Too few usable splits in this period';

  @override
  String get runningReviewStability => 'Pace stability';

  @override
  String get runningReviewStabilityNote =>
      'Weekly median of whole-kilometre split variation (CV). Compare runs with similar workouts and conditions.';

  @override
  String get runningReviewRoad => 'Outdoor';

  @override
  String get runningReviewTreadmill => 'Treadmill';

  @override
  String runningReviewStabilityValue(String value, int count) {
    return '$value% · $count runs';
  }

  @override
  String get runningReviewPaceZones => 'Outdoor pace zones';

  @override
  String get runningReviewRaceSource => 'Race and training results';

  @override
  String get runningReviewTrainingSource => 'Recent training estimate';

  @override
  String get runningReviewHeartRateSource => 'Heart-rate-based estimate';

  @override
  String runningReviewCoverage(String basis, String coverage) {
    return '$basis · Whole-kilometre coverage $coverage';
  }

  @override
  String runningReviewLoad(String value, String coverage) {
    return 'Split-estimated TRIMP $value · HR coverage $coverage';
  }

  @override
  String get runningReviewHr => 'Heart rate relative to device threshold';

  @override
  String get runningReviewNoThreshold =>
      'Requires a device threshold from the last 90 days and usable split heart rates';

  @override
  String runningReviewHrBasis(String value, String date) {
    return 'Threshold $value bpm · $date · Whole-kilometre splits';
  }

  @override
  String get runningReviewDurability =>
      'Long-run heart-rate / speed decoupling';

  @override
  String get runningReviewDurabilityEmpty =>
      'Requires a steady, flat outdoor run of at least 45 minutes with usable split heart rate and elevation';

  @override
  String runningReviewDurabilityValue(String value, int count) {
    return 'Median change from early to late $value% · $count flat long runs';
  }

  @override
  String raceAdjustmentVolumeBasis(String baseline, String recent) {
    return 'Prior four-week median $baseline km · Last seven completed days $recent km. Values show weekly volume for each scenario.';
  }

  @override
  String get raceAdjustmentTitle => 'Race adjustment';

  @override
  String get raceAdjustmentNoRace => 'Add a race to compare taper strategies.';

  @override
  String get raceAdjustmentFullRest => 'Full rest';

  @override
  String get raceAdjustmentReduce50 => 'Reduce volume 50%';

  @override
  String get raceAdjustmentReduce20 => 'Reduce volume 20%';

  @override
  String get raceAdjustmentPending => 'Pending validation';

  @override
  String get raceAdjustmentUnavailable =>
      'Recovery-time estimates are unavailable until the model is validated. No estimated days are shown.';

  @override
  String get advancedPredictionTitle => 'Advanced race predictions';

  @override
  String get advancedPredictionStatus => 'Unavailable';

  @override
  String get advancedPredictionBody =>
      'Requires out-of-sample validation across race distances, terrain and training history. No estimated values are shown until the model is verified.';

  @override
  String get powerLevel => 'Power level';

  @override
  String get powerLevelBeginner => 'Starter';

  @override
  String get powerLevelBasic => 'Basic';

  @override
  String get powerLevelAdvanced => 'Advanced';

  @override
  String get powerLevelStrong => 'Strong';

  @override
  String get powerLevelElite => 'Elite';

  @override
  String get aiTitle => 'AI Coach';

  @override
  String get expertCoach => 'Training coach';

  @override
  String get expertPlanner => 'Plan builder';

  @override
  String get expertAnalyst => 'Run analyst';

  @override
  String get expertRace => 'Race strategist';

  @override
  String get expertCoachDesc =>
      'Reads training load and recovery, then suggests how to train this week';

  @override
  String get expertPlannerDesc =>
      'Builds a watch-ready plan from your goal and recent training';

  @override
  String get expertAnalystDesc =>
      'Goes through recent workouts and explains pace, heart rate and power changes';

  @override
  String get expertRaceDesc =>
      'Turns race predictions and upcoming races into target pace and taper';

  @override
  String get aiClearChat => 'Clear chat';

  @override
  String get aiClearChatTitle => 'Clear this conversation?';

  @override
  String get aiClearChatBody =>
      'Only the chat on this device is removed; plans and workouts stay.';

  @override
  String get aiSettingsTitle => 'AI settings';

  @override
  String get aiSettingsIntro =>
      'The AI is called through an OpenAI-compatible API. The key is stored in this device\'s secure storage and only sent to the provider you enter, with each request.';

  @override
  String get aiEnabled => 'Enable AI';

  @override
  String get aiEnabledHint =>
      'When off, no chat, automatic analysis or weekly summary requests are sent.';

  @override
  String get aiTestConnection => 'Test connection';

  @override
  String get aiTesting => 'Testing…';

  @override
  String get aiTestSuccess => 'Connection successful';

  @override
  String get aiTestFailed =>
      'Connection failed. Check the key, endpoint and model.';

  @override
  String get aiDeleteKey => 'Delete saved key';

  @override
  String get aiDeleteKeyTitle => 'Delete API key?';

  @override
  String get aiDeleteKeyBody =>
      'AI chat and automatic analysis stop until you configure a key again.';

  @override
  String get aiKeyDeleted => 'API key deleted';

  @override
  String get aiApiKey => 'API key';

  @override
  String get aiApiKeyHint => 'Paste your API key';

  @override
  String get aiApiKeySaved => 'Saved; leave empty to keep it';

  @override
  String get aiBaseUrl => 'Endpoint';

  @override
  String get aiBaseUrlHint =>
      'OpenAI-compatible, e.g. https://api.openai.com/v1';

  @override
  String get aiModel => 'Model';

  @override
  String get aiModelHint => 'e.g. gpt-4o-mini, deepseek-chat';

  @override
  String get aiLookback => 'Days of history';

  @override
  String get aiDays => 'days';

  @override
  String get aiDataScopes => 'Data shared with the AI';

  @override
  String get aiDataScopesHint =>
      'Only the checked data is sent. A snapshot is built for each question; chats are not uploaded or stored by the app.';

  @override
  String get aiScopeWorkouts => 'Workout records';

  @override
  String get aiScopeHeartRate => 'Heart rate';

  @override
  String get aiScopeLoad => 'Training load and status';

  @override
  String get aiScopeRecovery => 'Sleep and recovery';

  @override
  String get aiScopePerformance => 'Power and predictions';

  @override
  String get aiScopePlan => 'Current plan';

  @override
  String get aiScopeRaces => 'Race plans';

  @override
  String get aiScopeGoal => 'My goal and preferences';

  @override
  String get aiGoal => 'My goal';

  @override
  String get aiGoalHint =>
      'e.g. sub-1:45 half marathon in November, four sessions a week';

  @override
  String get aiCustom => 'Custom instruction';

  @override
  String get aiCustomHint =>
      'Appended to this expert\'s prompt, e.g. keep answers short';

  @override
  String get aiAutoWorkoutReview => 'Automatic workout review';

  @override
  String get aiAutoWorkoutReviewHint =>
      'Generate and cache a review after a new workout is synced.';

  @override
  String get aiWeeklySummary => 'Weekly summary';

  @override
  String get aiWeeklySummaryHint =>
      'Generate the previous week\'s summary on the first launch after the week ends.';

  @override
  String get aiWorkoutReviewPrompt => 'Workout review prompt';

  @override
  String get aiResetDefault => 'Restore default';

  @override
  String get aiReviewTitle => 'AI workout review';

  @override
  String aiReviewCached(String date) {
    return 'Generated $date';
  }

  @override
  String get aiReviewDisabledBody =>
      'AI analysis is off. Enable AI and configure an API key to generate a review.';

  @override
  String get aiReviewSettings => 'Open AI settings';

  @override
  String get aiReviewGenerating => 'Generating review…';

  @override
  String get aiReviewFailed => 'Could not generate the review';

  @override
  String get aiReviewEmptyBody =>
      'Generate a coach review from this workout\'s metrics.';

  @override
  String get aiReviewDataInsufficient =>
      'Not enough workout data is available for an AI review yet.';

  @override
  String get aiReviewGenerate => 'Generate review';

  @override
  String get aiReviewRegenerate => 'Regenerate';

  @override
  String get aiReviewComparison => 'Comparison';

  @override
  String get aiReviewAssessment => 'Assessment';

  @override
  String get aiReviewRecommendations => 'Next steps';

  @override
  String get aiReviewEvidence => 'Evidence';

  @override
  String get aiReviewLimitations => 'Limitations';

  @override
  String get aiFavorite => 'Favorite';

  @override
  String get aiUnfavorite => 'Remove favorite';

  @override
  String get aiWeeklySummaryTitle => 'Weekly summary';

  @override
  String get aiWeeklySummaryEmptyBody =>
      'Generate a summary for the last complete week.';

  @override
  String get aiWeeklySummaryGenerate => 'Generate summary';

  @override
  String get aiWeeklySummaryRegenerate => 'Regenerate';

  @override
  String get aiViewWeek => 'View week';

  @override
  String get aiWeeklySummaryGenerating => 'Generating summary…';

  @override
  String get aiWeeklySummaryFailed => 'Could not generate the weekly summary';

  @override
  String get aiWeeklySummaryNoData =>
      'No workouts in the last complete week yet.';

  @override
  String get aiWeeklyAnalysisTitle => 'Last 7 days';

  @override
  String get aiWeeklyAnalysisEmptyBody =>
      'Generate an analysis for the last 7 days.';

  @override
  String get aiWeeklyAnalysisGenerate => 'Analyze 7 days';

  @override
  String get aiWeeklyAnalysisRegenerate => 'Regenerate';

  @override
  String get aiWeeklyAnalysisGenerating => 'Analyzing the last 7 days…';

  @override
  String get aiWeeklyAnalysisFailed => 'Could not generate the 7-day analysis';

  @override
  String get aiWeeklyAnalysisNoData => 'No workouts in the last 7 days yet.';

  @override
  String get aiWeeklyAnalysisVolume => 'Volume';

  @override
  String get aiWeeklyAnalysisLoad => 'Load';

  @override
  String get aiWeeklyAnalysisNextSteps => 'Next steps';

  @override
  String get aiRecentReviewsTitle => 'Recent AI reviews';

  @override
  String get aiSummaryKeySessions => 'Key sessions';

  @override
  String get aiSummaryRecovery => 'Recovery';

  @override
  String get aiSummaryAdherence => 'Plan adherence';

  @override
  String get aiSummaryProgressRisks => 'Progress and risks';

  @override
  String get aiSummaryNextWeek => 'Next week focus';

  @override
  String get aiSummaryLimitations => 'Limitations';

  @override
  String get aiSave => 'Save';

  @override
  String get aiSaved => 'AI settings saved';

  @override
  String get aiKeyRequired => 'Enter an API key first';

  @override
  String get aiEmptyTitle => 'Talk to your AI coach';

  @override
  String get aiEmptyBody =>
      'The AI only sees the data you authorize in settings. Any plan it writes must be confirmed on the plan page before it reaches the watch.';

  @override
  String get aiSampleStatus => 'How is my training going?';

  @override
  String get aiSamplePlan => 'Build me a 4-week plan';

  @override
  String get aiSampleAnalyze => 'Analyze my latest long run';

  @override
  String get aiDisclaimer =>
      'AI advice is for reference only. See a doctor first for pain or injury.';

  @override
  String get aiThinking => 'Thinking…';

  @override
  String get aiInputHint => 'Ask the coach';

  @override
  String get aiConfigureFirst => 'Configure an API key first';

  @override
  String get aiSend => 'Send';

  @override
  String get aiStop => 'Stop';

  @override
  String get aiScopeNone => 'No data authorized yet';

  @override
  String aiScopeSummary(int count) {
    return '$count data sources shared';
  }

  @override
  String get aiScopeWorkoutsRequired =>
      'Authorize workout records before generating analysis';

  @override
  String get aiManageScopes => 'Manage';

  @override
  String get aiNotConfigured =>
      'The AI is not configured yet. Add an API key, endpoint and model to start';

  @override
  String get aiConfigure => 'Set up';

  @override
  String aiPlanReady(int count) {
    return 'Plan ready · $count workouts';
  }

  @override
  String get aiPlanImport => 'Open in plan editor';

  @override
  String get aiPlanImportTitle => 'Load the AI plan?';

  @override
  String aiPlanImportBody(int count) {
    return 'These $count workouts will replace the 28-day plan in the editor. Nothing is sent yet; review day by day before publishing.';
  }

  @override
  String get aiPlanImportConfirm => 'Load';

  @override
  String get aiPlanImported => 'Plan loaded; review it before publishing';

  @override
  String get aiPlanEmpty => 'The plan has no workouts within the next 28 days';

  @override
  String aiDroppedDays(int count) {
    return '$count days fell outside the range and were ignored';
  }

  @override
  String get statisticsTitle => 'Training stats';

  @override
  String get statisticsEntryNote => 'Distance and load by week, month, or year';

  @override
  String get statisticsWeek => 'Week';

  @override
  String get statisticsMonth => 'Month';

  @override
  String get statisticsYear => 'Year';

  @override
  String get statisticsAll => 'All';

  @override
  String get statisticsAllTime => 'All time';

  @override
  String get statisticsDistance => 'Distance';

  @override
  String get statisticsDuration => 'Duration';

  @override
  String get statisticsDistanceChart => 'Running distance (km)';

  @override
  String get statisticsDurationChart => 'Training time (min)';

  @override
  String get statisticsSummary => 'Period summary';

  @override
  String statisticsCount(int count) {
    return '$count runs in total';
  }

  @override
  String get statisticsEmpty => 'No runs in this period';

  @override
  String get statisticsLoadNote =>
      'Training load is the sum of daily TRIMP in the period';

  @override
  String get technicalTitle => 'Running technique';

  @override
  String get technicalNote =>
      'Grouped by pace zone; missing measurements stay blank';

  @override
  String get technicalIntensity => 'Zone';

  @override
  String get technicalCadence => 'Cadence';

  @override
  String get technicalStride => 'Stride';

  @override
  String get technicalGroundContact => 'Ground contact';

  @override
  String get technicalVerticalRatio => 'Vertical stride ratio';

  @override
  String get technicalFlightTime => 'Flight time';

  @override
  String get technicalContactFlightRatio => 'Contact / flight ratio';

  @override
  String get technicalBalance => 'Ground contact balance';

  @override
  String get technicalVerticalOscillation => 'Vertical oscillation';

  @override
  String get technicalEmpty => 'No running technique data yet';

  @override
  String get technicalPeriod => 'Period';

  @override
  String get technicalCompare => 'Compare';

  @override
  String get technicalCompareTitle => 'Workout comparison';

  @override
  String get technicalSelectFirst => 'First workout';

  @override
  String get technicalSelectSecond => 'Second workout';

  @override
  String get technicalWorkoutA => 'Workout A';

  @override
  String get technicalWorkoutB => 'Workout B';

  @override
  String get technicalMetric => 'Metric';

  @override
  String get technicalCompareEmpty =>
      'At least two workouts are needed for comparison';

  @override
  String get sleepTitle => 'Sleep status';

  @override
  String get sleepEmpty => 'No sleep data yet';

  @override
  String sleepNights(int count) {
    return '$count nights';
  }

  @override
  String get sleepAverageDuration => 'Average duration';

  @override
  String get sleepAverageBedtime => 'Average bedtime';

  @override
  String get sleepAverageWake => 'Average wake';

  @override
  String get sleepRegularity => 'Regularity';

  @override
  String get sleepDurationChart => 'Sleep duration';

  @override
  String get thresholdTitle => 'Current lactate threshold';

  @override
  String get thresholdEmpty => 'No lactate threshold data yet';

  @override
  String get thresholdHeartRate => 'Threshold HR';

  @override
  String get thresholdPace => 'Threshold pace';

  @override
  String thresholdMeasuredOn(String date) {
    return 'Measured $date';
  }

  @override
  String get trainingTrend => 'Training trend';

  @override
  String get trainingTrendNote =>
      'Load balance = long-term load − short-term load';

  @override
  String get trainingAdviceReady => 'You\'re in good shape — follow your plan';

  @override
  String get trainingAdviceNormal => 'Keep training, and watch your recovery';

  @override
  String get trainingAdviceTired => 'Fatigue is high — reduce load and recover';

  @override
  String get weeklyTraining => 'Last four weeks';

  @override
  String get weeklyDistance => 'Weekly distance';

  @override
  String get weeklyLoad => 'Weekly load';

  @override
  String get weeklyAverageNote => 'Average per week over the last 28 days';

  @override
  String get advancedData => 'Advanced data';

  @override
  String get advancedNotConnected =>
      'Not connected · adds HRV, stress, SpO2 and more';

  @override
  String advancedConnectedAs(String id) {
    return 'Connected · account $id';
  }

  @override
  String get advancedConnect => 'Connect advanced data';

  @override
  String get advancedDisconnect => 'Disconnect advanced data';

  @override
  String get advancedLoginTitle => 'Sign in to Zepp';

  @override
  String get advancedLoginHint =>
      'Advanced data only supports a Zepp email / phone number and password. Google, Apple, WeChat and other third-party sign-ins are not supported here.';

  @override
  String get advancedLoginWaiting => 'Waiting for sign-in…';

  @override
  String get advancedRegionChecking =>
      'Credentials found — checking the account region…';

  @override
  String get advancedThirdPartyBlocked =>
      'Advanced data only supports email / phone + password';

  @override
  String get advancedRegionUnreachable =>
      'Cannot reach Zepp\'s regional service right now. Check the network and retry.';

  @override
  String get advancedOtherAccount =>
      'That Zepp account is not the one this library belongs to; nothing was saved.';

  @override
  String get advancedLoginTimeout => 'Sign-in timed out. Please retry';

  @override
  String get advancedFallbackPage => 'Open fallback sign-in page';

  @override
  String get syncRange => 'Sync range';

  @override
  String syncRangeYears(int years) {
    return '$years years';
  }

  @override
  String get syncRangeHint =>
      'Used by the first sync and “backfill history”; later syncs only fetch the gap';

  @override
  String get syncHistoryNow => 'Backfill history';

  @override
  String get syncHistoryDone => 'History sync finished';

  @override
  String get planClearCloud => 'Clear plan on watch';

  @override
  String get planClearCloudTitle => 'Clear the plan on your watch?';

  @override
  String get planClearCloudBody =>
      'Removes every plan ZeppBridge sent for today and later. Other sources such as RQrun are not affected. This cannot be undone.';

  @override
  String get planClearCloudConfirm => 'Clear';

  @override
  String get planClearCloudDone => 'Watch plan cleared';

  @override
  String get planClearCloudPartial =>
      'Some windows are unconfirmed; the next sync will resend them';

  @override
  String get mcpTitle => 'Local AI (MCP)';

  @override
  String get mcpReadRange => 'Read range';

  @override
  String get mcpCategories => 'Data AI may read';

  @override
  String get mcpAllowWrites => 'Allow AI to write journal data';

  @override
  String get mcpAllowPublish => 'Allow AI to publish training plans';

  @override
  String get mcpCopyConfig => 'Copy MCP config';

  @override
  String get mcpMissingBinary =>
      'zeppbridge-mcp.exe not found. Run cargo build -p zeppbridge-mcp --release first.';

  @override
  String get mcpSaved => 'MCP permissions saved';

  @override
  String get mcpAllHistory => 'All history';

  @override
  String mcpDays(int days) {
    return 'Last $days days';
  }

  @override
  String get mcpWorkouts => 'Workouts';

  @override
  String get mcpHeartRate => 'Heart rate';

  @override
  String get mcpCadence => 'Cadence / stride';

  @override
  String get mcpSleep => 'Sleep';

  @override
  String get mcpRecovery => 'Recovery / HRV';

  @override
  String get mcpTraining => 'Training load';

  @override
  String get mcpBody => 'Body metrics';

  @override
  String get mcpRoute => 'Routes';

  @override
  String get mcpJournal => 'Journal';

  @override
  String get importLibrary => 'Import existing ZeppBridge data';

  @override
  String get importLibraryHint =>
      'Copies into this app\'s data folder and leaves the source untouched. Restart to apply';

  @override
  String get importPendingRestart =>
      'Imported — restart the app to finish migrating';

  @override
  String get openDataDir => 'Open data folder';

  @override
  String get clearLocalData => 'Clear local data';

  @override
  String get clearLocalDataBody =>
      'Deletes the local training library and authorization metadata. Cloud data is not affected. This cannot be undone.';

  @override
  String librarySummary(int workouts, int version) {
    return '$workouts workouts · schema v$version';
  }

  @override
  String get selectWorkoutHint =>
      'Pick a workout on the left to see its details';

  @override
  String get overviewDeltaNote => 'vs previous 30 days';

  @override
  String get overviewEmptyBody =>
      'Connect your Zepp account and sync to see your power, distance and training state here';

  @override
  String get overviewFormWindow => 'Last 90 days';

  @override
  String get detailStableSegment => 'Steady segment';

  @override
  String get bestFitness => 'Peak fitness in this period';

  @override
  String get weeklyRunVolume => 'Weekly running volume';

  @override
  String get weeklyRunVolumeNote =>
      'Last four calendar weeks, including this week';

  @override
  String get detailOfflineRoute => 'Offline route';

  @override
  String get detailPaceZonesEstimate =>
      'Estimated using average split pace and split duration';

  @override
  String get detailPaceOutsideZones => 'Outside the zones';

  @override
  String get detailSplitAscent => 'Ascent by split';

  @override
  String get latestTraining => 'Latest workout';

  @override
  String get planManage => 'Manage plans';

  @override
  String get advancedPredictionTarget => 'Target finish time';

  @override
  String get advancedPredictionFaster =>
      'Your target is faster than the predicted range';

  @override
  String get advancedPredictionWithin =>
      'Your target is within the predicted range';

  @override
  String get advancedPredictionSlower =>
      'Your target is slower than the predicted range';

  @override
  String get technicalPeriodCompare => 'Period comparison';

  @override
  String get technicalPickPaceZone => 'Pace zone';

  @override
  String get technicalPeriodNote =>
      'Both periods end today and use the same pace zone';

  @override
  String get runningReviewZoneLoad => 'Running load by intensity';

  @override
  String get raceCountdownTitle => 'Race countdown';

  @override
  String get raceCountdownEmpty => 'No upcoming races';

  @override
  String get technicalByWorkout => 'By workout';

  @override
  String get advancedPredictionOpen => 'Compare a goal time';

  @override
  String get advancedPredictionHistory => 'Results at this distance';

  @override
  String get advancedPredictionHistoryGoal => 'Past races that met the goal';

  @override
  String get advancedPredictionNoHistory =>
      'No same-distance results in this period';

  @override
  String get statisticsSport => 'Sport';

  @override
  String get statisticsSportEmpty => 'No workouts of this type in this period';

  @override
  String get detailHeartRateTrend => 'Heart rate';

  @override
  String get detailRecordedPower => 'Running power';

  @override
  String get detailAltitudeTrend => 'Elevation profile';

  @override
  String get detailRecordedTrend => 'Watch samples by elapsed time';

  @override
  String get technicalSelectFirstPeriod => 'First period';

  @override
  String get technicalSelectSecondPeriod => 'Second period';

  @override
  String get abilityRadarTitle => '5D running profile';

  @override
  String get abilityRadarSubtitle =>
      'Physiological & biomechanical balance across 5 dimensions';

  @override
  String get abilityDimEndurance => 'Endurance';

  @override
  String get abilityDimSpeed => 'Speed';

  @override
  String get abilityDimThreshold => 'Threshold';

  @override
  String get abilityDimStability => 'Pacing';

  @override
  String get abilityDimEconomy => 'Economy';

  @override
  String get abilityProfileBalanced => 'Well-balanced';

  @override
  String get abilityProfileAerobic => 'Endurance-led';

  @override
  String get abilityProfileSpeed => 'Speed-led';

  @override
  String get abilityProfileThreshold => 'Threshold-strong';

  @override
  String get abilityProfileSteady => 'Steady pacer';

  @override
  String get abilityProfileEconomical => 'Economical gait';

  @override
  String get abilityProfileInsufficient => 'Building baseline';

  @override
  String abilityFocusHint(String dimension) {
    return 'Focus area: $dimension';
  }

  @override
  String predictionPowerBasis(String power) {
    return 'Prediction power $power';
  }

  @override
  String get racePredictionSourcePower => 'Power kinetics';

  @override
  String get loadStatusCoachBalanced =>
      'Balanced load and recovery — steady progression zone';

  @override
  String get loadStatusCoachReady =>
      'Fresh & primed — fitness outweighs short-term fatigue';

  @override
  String get loadStatusCoachTired =>
      'Short-term fatigue leads fitness — ease off or recover';

  @override
  String get settingsSectionAccount => 'Account & sync';

  @override
  String get settingsSectionSync => 'Sync';

  @override
  String get settingsSectionAi => 'AI Coach';

  @override
  String get settingsSectionData => 'Data & privacy';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String settingsAiSubtitleReady(String model) {
    return 'Enabled · $model';
  }

  @override
  String get settingsAiSubtitleDisabled => 'Disabled';

  @override
  String get settingsAiSubtitleUnconfigured => 'API key not configured';

  @override
  String get settingsClearDataHint =>
      'Clears local library and auth metadata; cloud data stays';

  @override
  String get detailShowMoreMetrics => 'More metrics';

  @override
  String get detailHideMoreMetrics => 'Less metrics';

  @override
  String get detailSplitsTotal => 'Total';

  @override
  String get detailSplitColumn => 'Split';

  @override
  String get detailSplitDuration => 'Time';

  @override
  String get detailChartAvg => 'Avg';

  @override
  String get detailChartBest => 'Best';

  @override
  String get detailChartMax => 'Max';

  @override
  String get detailElevationGain => 'Ascent';

  @override
  String get detailElevationLoss => 'Descent';

  @override
  String get detailAerobicEfficiency => 'Aerobic eff.';

  @override
  String get detailViewAiAndQuality => 'AI review & quality';
}
