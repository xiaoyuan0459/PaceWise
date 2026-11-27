// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Smart Run AI';

  @override
  String get navOverview => 'Overview';

  @override
  String get navCompare => 'Compare';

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
  String get insightTitle => 'Smart insight';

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
  String get calibratedUnits => 'Units are normalized before comparison.';

  @override
  String get weeklyAverage => 'Weekly avg';

  @override
  String get fullyRecovered => 'Fully recovered';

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
      'Run a valid effort from 3K to marathon to see result power.';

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
      'Equivalent times from recent results and the Daniels / Riegel models.';

  @override
  String racePredictionBasis(String basis) {
    return 'Based on $basis';
  }

  @override
  String get racePredictionModelInfo =>
      'A recent result at the same distance comes first. Otherwise Daniels VDOT is used, and half/marathon predictions take the slower of Daniels and Riegel. The range reflects evidence freshness; it is not a guarantee.';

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
  String get performancePowerTrend => 'Result power trend';

  @override
  String get racePowerHr => 'HR power';

  @override
  String get racePowerResult => 'Result power';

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
      'Run a valid effort from 3K to marathon to unlock race predictions.';

  @override
  String get workoutDetailTitle => 'Workout details';

  @override
  String get instantPower => 'Instant power';

  @override
  String get instantPowerInfo =>
      'Estimated from this workout\'s stable-segment pace, heart rate and grade. It reflects that day only.';

  @override
  String get instantPowerEmpty =>
      'Not enough stable segments to estimate instant power for this workout.';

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
      'Fastest efforts found in your local workouts.';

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
  String get paceZonesEmpty => 'Sync more workouts to unlock pace zones.';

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
  String get loadStateReady => 'Race-ready';

  @override
  String get loadStateNormal => 'Normal training';

  @override
  String get loadStateTired => 'High fatigue';

  @override
  String get loadStateEmpty => 'No load data yet.';

  @override
  String get loadStateInfo =>
      'Fitness and fatigue follow the Banister model; form = fitness − fatigue.';

  @override
  String get formTrend => 'Form trend';

  @override
  String get allWorkouts => 'All workouts';

  @override
  String get viewAll => 'View all';

  @override
  String get loadMore => 'Load more';

  @override
  String get loadFailed => 'Could not load workouts. Try again.';

  @override
  String get noMoreWorkouts => 'No more workouts';

  @override
  String get workoutListEmpty => 'No workouts yet.';

  @override
  String get hrZones => 'Heart rate zones';

  @override
  String get hrZonesEmpty => 'No heart rate zone data.';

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
  String get detailNoRoute => 'This workout has no GPS route.';

  @override
  String get detailNoSplits => 'No kilometer splits recorded.';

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
  String get detailNotFound => 'This workout is no longer available.';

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
  String get planLoadFailed => 'Could not load the plan.';

  @override
  String get planEmptyBody =>
      'Tap any day to add a workout, then publish the plan to your Zepp watch.';

  @override
  String planSummary(int count, String duration) {
    return '$count sessions · $duration';
  }

  @override
  String get planRest => 'Rest';

  @override
  String get planUncertain =>
      'The watch side could not be confirmed last time. Publish again to line it up.';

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
  String get planNoSteps => 'Add at least one step.';

  @override
  String get planStepsRequired => 'Add at least one step first.';

  @override
  String get planInvalidNumber => 'Enter a valid number';

  @override
  String get planInvalidPace => 'Use m:ss, e.g. 5:30';

  @override
  String get planSwimNoPace => 'Swimming does not use pace targets.';

  @override
  String get planPublishNeedsAuth =>
      'Connect Zepp in Settings before publishing.';

  @override
  String get planPublishConfirmTitle => 'Publish to Zepp?';

  @override
  String get planPublishConfirmBody =>
      'These days will change. Publishing replaces whole 7-day windows, so every affected window starting today is re-sent.';

  @override
  String get planPreviewEmpty => 'No changes in these days.';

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
  String get planNoChanges => 'Nothing to publish.';

  @override
  String get planPublished => 'Published to Zepp';

  @override
  String get planPublishedBody =>
      'Your plan is on Zepp and will reach the watch on its next sync.';

  @override
  String get planPublishedPartial =>
      'Some weeks did not arrive; the next publish will retry them.';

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
      'Turn off to keep this workout out of performance power, race predictions and technical stats. The original record stays.';

  @override
  String get performanceIncludedFailed => 'Could not save. Please try again.';

  @override
  String get powerProgressTitle => 'Power change';

  @override
  String get powerProgressInfo =>
      'Instant power comes from a single workout; current power is smoothed over recent training.';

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
      'Reads training load and recovery, then suggests how to train this week.';

  @override
  String get expertPlannerDesc =>
      'Builds a watch-ready plan from your goal and recent training.';

  @override
  String get expertAnalystDesc =>
      'Goes through recent workouts and explains pace, heart rate and power changes.';

  @override
  String get expertRaceDesc =>
      'Turns race predictions and upcoming races into target pace and taper.';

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
  String get aiScopeLoad => 'Load and recovery';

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
  String get aiInputHint => 'Ask something, or let the coach write a plan…';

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
  String get aiManageScopes => 'Manage';

  @override
  String get aiNotConfigured =>
      'The AI is not configured yet. Add an API key, endpoint and model to start.';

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
    return '$count days fell outside the range and were ignored.';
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
  String get statisticsEmpty => 'No runs in this period.';

  @override
  String get statisticsLoadNote =>
      'Training load is the sum of daily TRIMP in the period.';

  @override
  String get technicalTitle => 'Cadence and stride';

  @override
  String get technicalNote =>
      'Grouped by pace zone; only runs with cadence or stride data are included.';

  @override
  String get technicalIntensity => 'Zone';

  @override
  String get technicalCadence => 'Cadence (spm)';

  @override
  String get technicalStride => 'Stride (cm)';

  @override
  String get technicalEmpty => 'No cadence or stride data yet.';

  @override
  String get trainingTrend => 'Training trend';

  @override
  String get trainingTrendNote => 'Form = fitness − fatigue; higher is better.';

  @override
  String get trainingAdviceReady => 'You\'re in good shape — follow your plan.';

  @override
  String get trainingAdviceNormal => 'Keep training, and watch your recovery.';

  @override
  String get trainingAdviceTired =>
      'Fatigue is high — reduce load and recover.';

  @override
  String get weeklyTraining => 'Last four weeks';

  @override
  String get weeklyDistance => 'Weekly distance';

  @override
  String get weeklyLoad => 'Weekly load';

  @override
  String get weeklyAverageNote => 'Average per week over the last 28 days.';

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
  String get advancedLoginTimeout => 'Sign-in timed out. Please retry.';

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
      'Used by the first sync and “backfill history”; later syncs only fetch the gap.';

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
      'Some windows are unconfirmed; the next sync will resend them.';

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
      'Copies into this app\'s data folder and leaves the source untouched. Restart to apply.';

  @override
  String get importPendingRestart =>
      'Imported — restart the app to finish migrating.';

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
}
