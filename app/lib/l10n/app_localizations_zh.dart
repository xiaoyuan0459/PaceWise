// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appearanceTitle => '外观';

  @override
  String get appearanceTheme => '主题';

  @override
  String get appearanceSystem => '跟随系统';

  @override
  String get appearanceLight => '浅色';

  @override
  String get appearanceDark => '深色';

  @override
  String get appearanceSystemAccent => '使用系统强调色';

  @override
  String get appearanceSystemAccentHint => '将设备的强调色应用于控件和导航。';

  @override
  String get appearanceSystemAccentUnavailable => '此设备使用 PaceWise 配色。';

  @override
  String get appearanceSaveFailed => '无法保存外观设置，请重试。';

  @override
  String get chartReadout => '图表读数';

  @override
  String get appTitle => '智跑 AI';

  @override
  String get navOverview => '概览';

  @override
  String get navCompare => '对比';

  @override
  String get navRunner => '跑者';

  @override
  String get navAnalysis => '分析';

  @override
  String get navTraining => '训练';

  @override
  String get runnerRecords => '运动记录';

  @override
  String get runnerStatus => '我的状态';

  @override
  String get runnerStatistics => '运动统计';

  @override
  String get analysisFitness => '体能';

  @override
  String get analysisPower => '跑力';

  @override
  String get analysisTechnical => '技术';

  @override
  String get trainingRaces => '赛事';

  @override
  String get trainingLog => '日志';

  @override
  String get trainingPlan => '课表';

  @override
  String get logNoTraining => '这一天还没有训练';

  @override
  String get logNoTrainingBody => '选择其他日期，或同步新的训练记录。';

  @override
  String get logPlanned => '预估';

  @override
  String get logActual => '实际';

  @override
  String get logActualVsPlanned => '实际与预估';

  @override
  String get logAiAnalysis => 'AI 训练分析';

  @override
  String aiDayAnalysisPrompt(String date) {
    return '分析我在 $date 的训练，包括配速、心率、负荷和恢复。';
  }

  @override
  String get aiWeekAnalysisPrompt => '分析我最近 7 天的训练趋势、跑量、负荷、恢复和下一步建议。';

  @override
  String get aiWeeklySummaryPrompt => '每周总结提示词';

  @override
  String get logDayAnalysis => '单日点评';

  @override
  String get logWeekAnalysis => '近 7 天分析';

  @override
  String get logWeeklySummary => '每周总结';

  @override
  String get logAnalyzeDisabled => '至少同步一次训练后才能发起分析。';

  @override
  String get logDayAnalysisDisabled => '选择只有一次训练的日期即可打开点评。';

  @override
  String get logWeekAnalysisDisabled => '最近 7 天还没有训练记录。';

  @override
  String get logWeeklySummaryDisabled => '最近一个完整周还没有训练记录。';

  @override
  String get logNoPlan => '无课表';

  @override
  String get navRaces => '赛事';

  @override
  String get navSettings => '设置';

  @override
  String get noTrainingData => '还没有训练数据';

  @override
  String get connectZepp => '连接 Zepp';

  @override
  String get currentPower => '当前跑力';

  @override
  String get distance30d => '近 30 天跑量';

  @override
  String get averagePace => '平均配速';

  @override
  String get metricNoData => '暂无数据';

  @override
  String get comingSoon => '即将上线';

  @override
  String get localOnly => '数据只保存在本机';

  @override
  String get version => '版本';

  @override
  String get window30 => '30 天';

  @override
  String get window90 => '90 天';

  @override
  String get window180 => '180 天';

  @override
  String get analysisReady => '分析模块已就绪';

  @override
  String get waitingForBridge => '等待 Flutter 与 Rust 桥接';

  @override
  String get settingsAccount => '账号';

  @override
  String get syncNow => '立即同步';

  @override
  String get syncing => '正在同步…';

  @override
  String get syncDone => '同步完成';

  @override
  String get syncFailed => '同步失败';

  @override
  String get syncWindow90 => '最近 90 天';

  @override
  String get settingsNotConnected => '未连接';

  @override
  String get connectionBannerBody => '连接 Zepp 后可同步训练记录、统计和分析数据。';

  @override
  String get accountConnected => '已连接';

  @override
  String get settingsData => '数据';

  @override
  String get settingsDataDir => '数据目录';

  @override
  String get settingsAppData => '应用数据';

  @override
  String get settingsPrivacy => '隐私';

  @override
  String get settingsAbout => '关于';

  @override
  String get raceEmpty => '还没有赛事计划';

  @override
  String get raceAdd => '新增赛事';

  @override
  String get raceSummaryTitle => '赛事摘要';

  @override
  String raceHalfCount(int count) {
    return '$count 场半马';
  }

  @override
  String raceFullCount(int count) {
    return '$count 场全马';
  }

  @override
  String get racePbHalf => '半马 PB';

  @override
  String get racePbFull => '全马 PB';

  @override
  String get racePbEmpty => '还没有完赛成绩';

  @override
  String get raceRecentResults => '最近五次成绩';

  @override
  String get raceRecentResultsEmpty => '记录完赛成绩后可查看趋势';

  @override
  String get retry => '重试';

  @override
  String get close => '关闭';

  @override
  String get cancel => '取消';

  @override
  String get confirm => '确认';

  @override
  String get save => '保存';

  @override
  String get delete => '删除';

  @override
  String get edit => '编辑';

  @override
  String get last30Days => '最近 30 天';

  @override
  String get vsPrevious => '较上期';

  @override
  String get powerTrend => '当前跑力趋势';

  @override
  String get viewComparison => '查看对比';

  @override
  String get recentTraining => '最近训练';

  @override
  String get recentTrainingNote => '最近同步的训练 · 点击查看详情';

  @override
  String get workoutTypeRun => '跑步';

  @override
  String get workoutTypeTrailRun => '越野跑';

  @override
  String get workoutTypeTreadmill => '跑步机';

  @override
  String get workoutTypeWalk => '步行';

  @override
  String get workoutTypeRide => '骑行';

  @override
  String get workoutTypeSwim => '游泳';

  @override
  String get workoutTypeStrength => '力量训练';

  @override
  String get workoutTypeHike => '徒步';

  @override
  String workoutsCount(int count) {
    return '$count 次训练';
  }

  @override
  String get privacyTitle => '数据只保存在本机';

  @override
  String get privacyBody =>
      '训练数据保存在你的设备上。只有你主动点同步时，应用才从 Zepp 官方接口读取增量数据，不会在后台采集，也不会上传原始健康数据。';

  @override
  String get privacyOk => '知道了';

  @override
  String get privacySectionTitle => '隐私';

  @override
  String get privacySectionBody =>
      '训练数据保存在本机。只有你主动同步时，应用才从 Zepp 官方接口读取增量数据，不会在后台上传。';

  @override
  String get syncNotAuthorized => '连接 Zepp 账号后才能同步';

  @override
  String get syncWindowFirst => '首次同步最近 365 天';

  @override
  String get syncWindowLater => '同步最近 180 天';

  @override
  String get syncWindow180Short => '最近 180 天';

  @override
  String get syncWindowIncremental => '增量同步';

  @override
  String lastSyncAt(String time) {
    return '上次同步：$time';
  }

  @override
  String get neverSynced => '还没有同步过';

  @override
  String get metricPower => '当前跑力';

  @override
  String get metricDistance => '累计跑量';

  @override
  String get metricPace => '平均配速';

  @override
  String get metricLoad => '训练负荷';

  @override
  String get metricRecovery => '恢复状态';

  @override
  String get metricPowerInfo =>
      '当前跑力是每次训练即时跑力的 42 天滚动值，主要看心率与稳定段；成绩跑力用最近各距离最好成绩综合，两者用途不同。';

  @override
  String get metricDistanceInfo => '所选周期内跑步（含越野、跑步机）的距离总和。';

  @override
  String get metricPaceInfo => '按运动时间与距离计算的加权平均配速，越低越好。';

  @override
  String get metricLoadInfo => '由心率与运动时长计算的 TRIMP 累加，周均映射到 0–1000 分。';

  @override
  String get metricRecoveryInfo => '所选周期内当天恢复分达到充分恢复的占比。';

  @override
  String get metricInfoAction => '指标说明';

  @override
  String get thisPeriod => '本期';

  @override
  String get previousPeriod => '上期';

  @override
  String deltaUp(String value) {
    return '提升 $value';
  }

  @override
  String deltaDown(String value) {
    return '下降 $value';
  }

  @override
  String deltaMore(String value) {
    return '多 $value';
  }

  @override
  String deltaLess(String value) {
    return '少 $value';
  }

  @override
  String deltaFaster(String value) {
    return '快 $value 秒';
  }

  @override
  String deltaSlower(String value) {
    return '慢 $value 秒';
  }

  @override
  String get deltaFlat => '持平';

  @override
  String get deltaUnknown => '暂无可比数据';

  @override
  String get insightTitle => '本期变化';

  @override
  String insightPower(String value, String change) {
    return '跑力 $value，较上期$change。';
  }

  @override
  String insightDistance(String value, String change) {
    return '跑量 $value km，较上期$change。';
  }

  @override
  String insightPace(String value, String change) {
    return '平均配速 $value/km，较上期$change。';
  }

  @override
  String insightRace(int days, String name, String pace) {
    return '距离「$name」还有 $days 天，目标配速 $pace/km。';
  }

  @override
  String get insightNoRace => '还没有未完成的赛事计划；添加赛事后，这里会给出备赛建议。';

  @override
  String get insightEmpty => '同步训练数据后，这里会给出本期与上期的对比解读。';

  @override
  String get expand => '展开';

  @override
  String get collapse => '收起';

  @override
  String get dataIncomplete => '数据不完整';

  @override
  String get calibratedUnits => '不同来源的数据已统一单位后再对比';

  @override
  String get weeklyAverage => '周均';

  @override
  String get fullyRecovered => '恢复接近基线';

  @override
  String get loadEasy => '轻松';

  @override
  String get loadModerate => '适中';

  @override
  String get loadHard => '困难';

  @override
  String get raceName => '赛事名称';

  @override
  String get raceDate => '赛事日期';

  @override
  String get raceDistance => '赛事距离';

  @override
  String get raceTargetPace => '目标配速';

  @override
  String get raceResult => '完赛成绩';

  @override
  String get raceResultHint => '例如：1:45:30 或 42:10';

  @override
  String get raceResultInvalid => '请使用 h:mm:ss 或 m:ss';

  @override
  String get raceResultPace => '完赛配速';

  @override
  String get raceNameHint => '例如：城市马拉松';

  @override
  String get raceDistanceHint => '例如：42.195';

  @override
  String get racePaceHint => '例如：4:30';

  @override
  String get raceNewTitle => '新增赛事计划';

  @override
  String get raceEditTitle => '编辑赛事计划';

  @override
  String get raceSaved => '赛事计划已保存';

  @override
  String get raceDeleted => '赛事计划已删除';

  @override
  String get raceDeleteTitle => '删除这个赛事计划？';

  @override
  String get raceDeleteBody => '删除后不可恢复。';

  @override
  String get raceEnded => '已结束';

  @override
  String get raceToday => '今天';

  @override
  String raceDaysLeft(int days) {
    return '还有 $days 天';
  }

  @override
  String get raceReview => '复盘';

  @override
  String get raceReviewTitle => '赛事复盘';

  @override
  String get raceReviewTargetPace => '目标配速';

  @override
  String get raceReviewActualPace => '比赛日配速';

  @override
  String get raceReviewActualDistance => '比赛日距离';

  @override
  String get raceReviewNoRecord => '没有找到比赛当天的训练记录。';

  @override
  String raceReviewFaster(String value) {
    return '比目标快 $value 秒';
  }

  @override
  String raceReviewSlower(String value) {
    return '比目标慢 $value 秒';
  }

  @override
  String get raceReviewEven => '与目标持平';

  @override
  String get raceNameInvalid => '请填写 1-30 字的赛事名称。';

  @override
  String get raceDateInvalid => '赛事日期不能早于今天。';

  @override
  String get raceDistanceInvalid => '距离需在 0.1-100 km 之间。';

  @override
  String get racePaceInvalid => '配速格式应为 X:XX，如 4:30。';

  @override
  String accountConnectedAs(String name) {
    return '已连接：$name';
  }

  @override
  String get accountNeedsReauth => '授权已过期，请重新连接';

  @override
  String get accountDisconnect => '断开连接';

  @override
  String get accountDisconnected => '已断开连接';

  @override
  String get authStartFailed => '无法开始授权，请重试。';

  @override
  String get accountDisconnectTitle => '断开 Zepp 账号？';

  @override
  String get accountDisconnectBody => '断开后将无法同步训练数据，已有数据仍保存在本机。';

  @override
  String get authWaiting => '等待浏览器授权…';

  @override
  String get authHint => '已在浏览器打开授权页，完成后回到应用即可。';

  @override
  String get authOpenFailed => '无法打开浏览器，请复制链接手动打开。';

  @override
  String get authCopyLink => '复制链接';

  @override
  String get authLinkCopied => '链接已复制';

  @override
  String get authSuccess => '账号已连接';

  @override
  String get authDenied => '授权被拒绝';

  @override
  String get authExpired => '授权已过期，请重试';

  @override
  String get authFailed => '授权失败，请重试';

  @override
  String get performancePowerEmpty => '跑出 3K 到全马的有效成绩后，这里会给出成绩跑力';

  @override
  String get performanceWindowNote => '最近 180 天对比前 180 天';

  @override
  String get powerEstimated => '心率估算';

  @override
  String performanceBasis(String distance, String time) {
    return '基于 $distance $time';
  }

  @override
  String get racePredictions => '成绩预测';

  @override
  String get racePredictionNote => '按近期成绩与 Daniels / Riegel 模型推算的等效成绩';

  @override
  String racePredictionBasis(String basis) {
    return '预测依据：$basis';
  }

  @override
  String get racePredictionModelInfo =>
      '优先参考同距离近期成绩。跨距离采用 Daniels 等价成绩，半马和全马取 Daniels 与 Riegel 中较慢的估计。个人 Riegel 指数需要不同日期和距离的完赛成绩。范围按证据时效及模型分歧估算，尚未做本地赛果校准。';

  @override
  String get racePredictionSourceRace => '比赛成绩';

  @override
  String get racePredictionSourceRecent => '近期成绩';

  @override
  String get racePredictionSourceModel => '模型推算';

  @override
  String get predictionDistanceColumn => '距离';

  @override
  String get predictionTimeColumn => '预测成绩';

  @override
  String get predictionPaceColumn => '配速';

  @override
  String get predictionConfidenceColumn => '可信度';

  @override
  String predictionRange(String range) {
    return '区间 $range';
  }

  @override
  String get predictionBasisTitle => '预测依据';

  @override
  String get performancePowerTrend => '成绩跑力趋势';

  @override
  String get racePowerHr => '心率跑力';

  @override
  String get racePowerResult => '成绩跑力';

  @override
  String get racePrediction5K => '5K';

  @override
  String get racePrediction10K => '10K';

  @override
  String get racePredictionHalf => '半程马拉松';

  @override
  String get racePredictionMarathon => '全程马拉松';

  @override
  String get racePredictionEmpty => '跑出 3K 到全马的有效成绩后解锁成绩预测';

  @override
  String get workoutDetailTitle => '训练详情';

  @override
  String get instantPower => '即时跑力';

  @override
  String get instantPowerInfo => '由这次训练稳定段的配速、心率和坡度估算，只代表当天的状态。';

  @override
  String get instantPowerEmpty => '这次训练没有足够的稳定段，无法估算即时跑力';

  @override
  String instantPowerStable(String time) {
    return '稳定段 $time';
  }

  @override
  String instantPowerConfidence(String level) {
    return '可信度 $level';
  }

  @override
  String get confidenceHigh => '高';

  @override
  String get confidenceMedium => '中';

  @override
  String get confidenceLow => '低';

  @override
  String get racePower => '成绩跑力';

  @override
  String get racePowerInfo =>
      '用最近 180 天各距离最好成绩综合出的 Daniels VDOT，优先使用近期和 5K–10K 证据。';

  @override
  String get personalRecords => '个人纪录';

  @override
  String get personalRecordsNote => '从本机训练里找出的最快成绩';

  @override
  String get personalRecordEmpty => '暂无有效成绩';

  @override
  String personalRecordSecond(String time) {
    return '次佳 $time';
  }

  @override
  String get personalRecordRace => '比赛成绩';

  @override
  String get personalRecordWatch => '手表记录';

  @override
  String get recordDistance1600 => '1.6K';

  @override
  String get recordDistance3K => '3K';

  @override
  String get recordDistance5K => '5K';

  @override
  String get recordDistance10K => '10K';

  @override
  String get recordDistanceHalf => '半程马拉松';

  @override
  String get recordDistanceMarathon => '全程马拉松';

  @override
  String get paceZones => '配速区间';

  @override
  String get paceZonesNote => '根据成绩跑力换算的 Daniels 训练强度；没有成绩时用心率当前跑力兜底。配速为参考范围。';

  @override
  String paceZonesBasis(String power) {
    return '基于心率当前跑力 $power';
  }

  @override
  String paceZonesRaceBasis(String power) {
    return '基于成绩跑力 $power';
  }

  @override
  String get paceZonesEmpty => '同步更多训练后解锁配速区间';

  @override
  String get paceZoneEasy => '轻松跑 E';

  @override
  String get paceZoneMarathon => '马拉松 M';

  @override
  String get paceZoneThreshold => '乳酸阈值 T';

  @override
  String get paceZoneAnaerobic => '无氧耐力 A';

  @override
  String get paceZoneInterval => '最大摄氧 I';

  @override
  String get paceZoneRepetition => '速度反复 R';

  @override
  String get loadState => '训练状态';

  @override
  String get loadStateFitness => '体能';

  @override
  String get loadStateFatigue => '疲劳';

  @override
  String get loadStateForm => '状况';

  @override
  String get loadStateReady => '近期负荷偏低';

  @override
  String get loadStateNormal => '负荷大致平衡';

  @override
  String get loadStateTired => '近期负荷偏高';

  @override
  String get loadStateEmpty => '负荷数据不足';

  @override
  String loadStateAsOf(String date) {
    return '截至 $date';
  }

  @override
  String get loadStateInfo =>
      '体能和疲劳是日均 TRIMP 的长期与短期负荷模型，分别使用 45 天和 15 天的衰减时间常数。最近 14 天至少需要 10 个有效日。';

  @override
  String get formTrend => '状况趋势';

  @override
  String get allWorkouts => '全部训练';

  @override
  String get viewAll => '查看全部';

  @override
  String get loadMore => '加载更多';

  @override
  String get loadFailed => '加载失败，请重试';

  @override
  String get noMoreWorkouts => '没有更多了';

  @override
  String get workoutListEmpty => '暂无训练记录';

  @override
  String get workoutListEmptyHint => '连接 Zepp 并同步首次训练后即可查看记录。';

  @override
  String get workoutFilterAllTypes => '全部类型';

  @override
  String get workoutFilterAllMonths => '全部月份';

  @override
  String get workoutSearchHint => '搜索训练';

  @override
  String get workoutCloseSearch => '关闭搜索';

  @override
  String get workoutClearSearch => '清除搜索';

  @override
  String get workoutClearFilters => '清除全部筛选';

  @override
  String get workoutFilterEmpty => '没有符合当前筛选条件的训练';

  @override
  String get workoutCollapseMonth => '折叠月份';

  @override
  String get workoutExpandMonth => '展开月份';

  @override
  String get hrZones => '心率区间';

  @override
  String get hrZonesEmpty => '没有心率区间数据';

  @override
  String get detailSummary => '训练摘要';

  @override
  String get detailSplits => '每公里分段';

  @override
  String get detailRoute => '轨迹';

  @override
  String get detailShowMap => '显示地图';

  @override
  String get detailMapPrivacy => '地图瓦片来自 OpenStreetMap，只有点击「显示地图」后才会加载。';

  @override
  String get detailNoRoute => '这次训练没有 GPS 轨迹';

  @override
  String get detailNoSplits => '没有记录每公里分段';

  @override
  String get detailDistance => '距离';

  @override
  String get detailDuration => '总时长';

  @override
  String get detailMovingTime => '运动时长';

  @override
  String get detailPace => '配速';

  @override
  String get detailAvgHr => '平均心率';

  @override
  String get detailMaxHr => '最大心率';

  @override
  String get detailCadence => '步频';

  @override
  String get detailStride => '步幅';

  @override
  String get detailGroundContact => '触地时间';

  @override
  String get detailVerticalOscillation => '垂直振幅';

  @override
  String get detailVerticalRatio => '移动参数';

  @override
  String get detailElevation => '爬升';

  @override
  String get detailCalories => '消耗';

  @override
  String get detailTrainingLoad => '训练负荷';

  @override
  String get detailPartial => '尾段';

  @override
  String get detailNotFound => '这条训练记录已不可用';

  @override
  String detailSplitLabel(int index) {
    return '第 $index 公里';
  }

  @override
  String get navPlan => '课表';

  @override
  String get planRefresh => '刷新';

  @override
  String get planPublish => '发布到 Zepp';

  @override
  String get planRetry => '重试';

  @override
  String get planClose => '关闭';

  @override
  String get planCancel => '取消';

  @override
  String get planSave => '保存';

  @override
  String get planLoadFailed => '课表加载失败';

  @override
  String get planEmptyBody => '点任意一天添加训练，排好后发布到 Zepp 手表';

  @override
  String get planMyPlan => '我的课表';

  @override
  String get planDefaultTemplates => '默认课表';

  @override
  String get planEmptyTitle => '还没有课表';

  @override
  String get planEmptyHint => '创建一份适合自己的课表，或从默认课表开始';

  @override
  String get planCreate => '创建课表';

  @override
  String get planStartTemplate => '从默认课表开始';

  @override
  String get planAskAi => '让 AI 生成课表';

  @override
  String get planTemplateSingle => '单次课表';

  @override
  String get planTemplateSingleDesc => '快速安排一次完整训练';

  @override
  String get planTemplateShort => '短距离课表';

  @override
  String get planTemplateShortDesc => '5–10 公里目标的四周训练块';

  @override
  String get planTemplateHalf => '半程马拉松课表';

  @override
  String get planTemplateHalfDesc => '12–14 周半马训练周期';

  @override
  String get planTemplateFull => '全程马拉松课表';

  @override
  String get planTemplateFullDesc => '14–16 周全马训练周期';

  @override
  String get planTemplatePeriod => '周期';

  @override
  String get planTemplateWeeks => '周';

  @override
  String get planTemplateWeekStructure => '每周结构';

  @override
  String get planTemplateTarget => '目标';

  @override
  String get planTemplateUse => '使用此模板';

  @override
  String get planTemplateLoadNote => '当前编辑器先载入前 4 周，完整周期可在预览中查看。';

  @override
  String get auxiliaryPlansTitle => '辅助课表';

  @override
  String get auxiliaryWarmupTitle => '动态热身';

  @override
  String get auxiliaryWarmupDescription => '跑步或质量课前的短时活动度与激活 routine。';

  @override
  String get auxiliaryWarmupFocus => '活动度与激活';

  @override
  String get auxiliaryWarmupEasyJog => '轻松慢跑';

  @override
  String get auxiliaryWarmupMobility => '摆腿与踝关节绕环';

  @override
  String get auxiliaryWarmupDrills => '高抬腿与后踢腿';

  @override
  String get auxiliaryWarmupStrides => '放松加速跑';

  @override
  String get auxiliaryWarmupCooldown => '慢走与呼吸调整';

  @override
  String get auxiliaryWarmupPreview => '预览热身';

  @override
  String get auxiliaryUseWarmup => '使用此热身';

  @override
  String get auxiliaryStrengthTitle => '力量训练';

  @override
  String get auxiliaryStrengthDescription => '适合跑者的简单全身力量训练。';

  @override
  String get auxiliaryStrengthPreview => '预览力量训练';

  @override
  String get auxiliaryStrengthSquats => '深蹲 · 3 × 10';

  @override
  String get auxiliaryStrengthCalfRaises => '提踵 · 3 × 12';

  @override
  String get auxiliaryStrengthSingleLegDeadlift => '单腿硬拉 · 每侧 3 × 8';

  @override
  String get auxiliaryStrengthGluteBridge => '臀桥 · 3 × 12';

  @override
  String get auxiliaryStrengthPlank => '平板支撑 · 3 × 30 秒';

  @override
  String get auxiliaryStrengthSidePlank => '侧平板 · 每侧 3 × 20 秒';

  @override
  String get auxiliaryStrengthReferenceOnly =>
      '仅供参考。当前 Zepp 发布支持跑步、骑行和游泳，因此这套力量训练不会推送到手表。';

  @override
  String get planTemplateSaveAsTitle => '保存当前课表？';

  @override
  String get planTemplateSaveAsBody =>
      '将当前课表保存到「已保存课表」后再载入模板，或直接替换编辑器内容。发布到手表前不会发送任何内容。';

  @override
  String get planTemplateSaveAs => '另存为新课表';

  @override
  String get planTemplateReplaceTitle => '替换当前课表？';

  @override
  String get planTemplateReplaceBody => '这会替换编辑器中的当前安排，发布到手表前不会发送任何内容。';

  @override
  String get planTemplateReplace => '替换当前课表';

  @override
  String get planTemplateLoaded => '模板已载入课表编辑器';

  @override
  String get planSavedPlans => '已保存课表';

  @override
  String get planSnapshotsEmptyTitle => '还没有已保存课表';

  @override
  String get planSnapshotsEmptyBody => '使用模板前可先保存当前课表。';

  @override
  String planSnapshotDefaultName(Object date) {
    return '我的课表 · $date';
  }

  @override
  String get planSnapshotLoad => '载入';

  @override
  String get planSnapshotDelete => '删除';

  @override
  String get planSnapshotSaved => '当前课表已保存';

  @override
  String get planSnapshotLoaded => '已保存课表已载入';

  @override
  String get planSnapshotDeleted => '已保存课表已删除';

  @override
  String get planSnapshotDeleteTitle => '删除已保存课表？';

  @override
  String get planSnapshotDeleteBody => '这只会删除本地副本，不会改变编辑器中的当前课表。';

  @override
  String get planTemplateSingleTarget => '一次完整训练';

  @override
  String get planTemplateShortTarget => '5–10 公里比赛';

  @override
  String get planTemplateHalfTarget => '21.1 公里比赛';

  @override
  String get planTemplateFullTarget => '42.2 公里比赛';

  @override
  String planTemplateWeek(int number) {
    return '第 $number 周';
  }

  @override
  String get planTemplateEasy => '轻松跑';

  @override
  String get planTemplateTempo => '节奏跑';

  @override
  String get planTemplateLong => '长距离跑';

  @override
  String get planTemplateEasyFocus => '有氧基础';

  @override
  String get planTemplateTempoFocus => '阈值控制';

  @override
  String get planTemplateLongFocus => '耐力';

  @override
  String get planTemplateEasyDesc => '保持可以对话的强度，步频放松。';

  @override
  String get planTemplateTempoDesc => '充分热身后保持稳定阈值强度，再慢跑放松。';

  @override
  String get planTemplateLongDesc => '在舒适、可控的强度下增加持续运动时间。';

  @override
  String get planTemplateSingleDescLong => '包含热身、主训练和放松的均衡一课。';

  @override
  String planSummary(int count, String duration) {
    return '共 $count 节 · $duration';
  }

  @override
  String get planRest => '休息';

  @override
  String get planUncertain => '上次没有确认手表那边的结果，再发布一次就能对齐';

  @override
  String get planWeekInSync => '已同步';

  @override
  String get planWeekNotSent => '待推送';

  @override
  String get planWeekUncertain => '状态不确定';

  @override
  String planIssuesBanner(int count) {
    return '$count 个问题会挡住发布';
  }

  @override
  String get planIssuesReview => '查看问题';

  @override
  String get planIssuesTitle => '先处理这些问题';

  @override
  String get planEditWorkout => '编辑训练';

  @override
  String get planAddWorkout => '添加训练';

  @override
  String get planDeleteWorkout => '删除这天的训练';

  @override
  String get planSport => '运动';

  @override
  String get planSportRunning => '跑步';

  @override
  String get planSportCycling => '骑行';

  @override
  String get planSportPoolSwim => '泳池游泳';

  @override
  String get planSportOpenWater => '公开水域';

  @override
  String get planVariant => '子类型';

  @override
  String get planVariantOutdoor => '户外';

  @override
  String get planVariantIndoor => '室内';

  @override
  String get planVariantTreadmill => '跑步机';

  @override
  String get planVariantTrack => '田径场';

  @override
  String get planVariantTrail => '越野';

  @override
  String get planVariantMountain => '山地';

  @override
  String get planName => '训练名称';

  @override
  String get planNameRequired => '给这节训练起个名字';

  @override
  String get planFocus => '训练目的';

  @override
  String get planFocusHint => '例如：强化耐力';

  @override
  String get planFocusRequired => '写一句训练目的';

  @override
  String get planDescription => '训练要点';

  @override
  String get planDescriptionRequired => '写下训练要点';

  @override
  String get planSteps => '步骤';

  @override
  String get planAddStep => '添加步骤';

  @override
  String get planAddRepeat => '添加重复组';

  @override
  String get planRepeat => '重复组';

  @override
  String get planRepeatTimes => '次数';

  @override
  String planStepLabel(int index) {
    return '第 $index 步';
  }

  @override
  String get planStepKind => '类型';

  @override
  String get planStepRemove => '删除这一步';

  @override
  String get planKindWarmup => '热身';

  @override
  String get planKindActive => '主课';

  @override
  String get planKindInterval => '间歇';

  @override
  String get planKindRecovery => '恢复';

  @override
  String get planKindRest => '休息';

  @override
  String get planKindCooldown => '放松';

  @override
  String get planDuration => '时长';

  @override
  String get planUnitLabel => '单位';

  @override
  String get planUnitSeconds => '秒';

  @override
  String get planUnitMinutes => '分钟';

  @override
  String get planUnitHours => '小时';

  @override
  String get planUnitMeters => '米';

  @override
  String get planUnitKilometers => '公里';

  @override
  String get planTarget => '目标';

  @override
  String get planTargetOpen => '不设目标';

  @override
  String get planTargetHeartRate => '心率';

  @override
  String get planTargetPace => '配速';

  @override
  String get planTargetPower => '功率';

  @override
  String get planHrLow => '心率下限';

  @override
  String get planHrHigh => '心率上限';

  @override
  String get planPaceFast => '较快配速';

  @override
  String get planPaceSlow => '较慢配速';

  @override
  String get planPowerLow => '功率下限';

  @override
  String get planPowerHigh => '功率上限';

  @override
  String get planNoSteps => '至少加一步';

  @override
  String get planStepsRequired => '先加至少一步再保存。';

  @override
  String get planInvalidNumber => '填一个有效数字';

  @override
  String get planInvalidPace => '配速写成 5:30';

  @override
  String get planSwimNoPace => '游泳不设配速目标';

  @override
  String get planPublishNeedsAuth => '先在设置里连接 Zepp，才能推送课表';

  @override
  String get planPublishConfirmTitle => '确认推送到 Zepp？';

  @override
  String get planPublishConfirmBody =>
      '下面这些天会有变化。推送按 7 天一个窗口整体替换，从今天起受影响的窗口都会重发。';

  @override
  String get planPreviewEmpty => '下面这些天没有变化';

  @override
  String get planPreviewWarnings => '有些名字或目标超出手表显示范围，课表仍会发布。';

  @override
  String get planChangeAdded => '新增';

  @override
  String get planChangeRemoved => '移除';

  @override
  String get planChangeReplaced => '替换';

  @override
  String get planPublishNow => '推送';

  @override
  String get planClearConfirmTitle => '确认清空这些天？';

  @override
  String get planClearConfirmBody => '这次发布会删掉手表上已推送过的训练。';

  @override
  String get planClearConfirm => '确认清空并推送';

  @override
  String get planNoChanges => '没有需要推送的变化';

  @override
  String get planPublished => '已推送到 Zepp';

  @override
  String get planPublishedBody => '课表已经同步到 Zepp，手表下次连接会收到。';

  @override
  String get planPublishedPartial => '有的周没有送达，下次发布会自动补发';

  @override
  String get planPublishFailed => '推送失败';

  @override
  String get planStateSent => '已送达';

  @override
  String get planStateRejected => '被拒绝';

  @override
  String get planStateUnknown => '结果不确定';

  @override
  String get planIssueBadDate => '日期格式不对';

  @override
  String get planIssueRange => '训练日期不在计划范围内';

  @override
  String get planIssueEmpty => '这节训练至少要有一个步骤';

  @override
  String get planIssuePastDate => '不能排到过去';

  @override
  String get planIssueTooFar => '排得太远了，最多 8 周';

  @override
  String get planIssueSameDay => '同一天两条训练还没核实过';

  @override
  String get planIssueSport => '手表收不下这种运动';

  @override
  String get planIssueVariant => '这个子类型不适合当前运动';

  @override
  String get planIssueName => '名字为空或太长';

  @override
  String get planIssueNameTruncated => '名字超过 14 个字，手表上会截断';

  @override
  String get planIssueFocus => '缺少训练目的';

  @override
  String get planIssueFocusLong => '训练目的太长';

  @override
  String get planIssueDescription => '缺少训练要点';

  @override
  String get planIssueDescriptionLong => '训练要点太长';

  @override
  String get planIssueTooManySteps => '步骤太多';

  @override
  String get planIssueWorkoutTooLong => '这节训练太长了';

  @override
  String get planIssueRepeat => '重复次数不对';

  @override
  String get planIssueNestedRepeat => '重复组里不能再套重复组';

  @override
  String get planIssueStepKind => '不认识的步骤类型';

  @override
  String get planIssueDuration => '这一步的时长不对';

  @override
  String get planIssueDistance => '这一步的距离不对';

  @override
  String get planIssueTarget => '目标写法不对';

  @override
  String get planIssueHeartRate => '心率超出范围';

  @override
  String get planIssuePace => '配速超出范围';

  @override
  String get planIssuePower => '功率超出范围';

  @override
  String get planIssueSwimPace => '游泳不支持配速目标';

  @override
  String get planIssueNoteLong => '步骤说明太长';

  @override
  String get planIssueRest => '休息日写法读不懂';

  @override
  String get planIssueGeneric => '这节训练有一处需要调整';

  @override
  String get qualityTitle => '训练质量';

  @override
  String get qualityInfo =>
      '按计划完成度、配速稳定、心率目标、负荷恢复和主观感受综合评分；缺失项不补零，分数只用于复盘训练执行。';

  @override
  String get qualityScore => '质量分';

  @override
  String get qualityConfidence => '评估可信度';

  @override
  String get qualityCompletion => '完成度';

  @override
  String get qualityPacing => '配速稳定';

  @override
  String get qualityHeartRate => '心率目标';

  @override
  String get qualityLoadRecovery => '负荷与恢复';

  @override
  String get qualityFeedback => '主观感受';

  @override
  String get qualityNoData => '数据不足，暂时无法评分';

  @override
  String get qualityPaceBasisMainSet => '配速稳定只统计主课段，首尾热身 / 放松不计入。';

  @override
  String get qualityPaceBasisWholeRun => '没有可用的计划分段，配速稳定按整次训练统计。';

  @override
  String get qualityPaceBasisVariableSession =>
      '这次配速变化较大，可能包含间歇或变速；没有计划依据时不扣配速稳定分。';

  @override
  String get qualityPaceBasisInterval => '间歇跑按课表强度评估，不把快慢交替当作配速不稳。';

  @override
  String get qualityPaceBasisUnavailable => '主课段不足两个完整分段，暂不评估配速稳定。';

  @override
  String get detailWarmup => '热身';

  @override
  String get detailMainSet => '主课';

  @override
  String get detailCooldown => '放松';

  @override
  String get detailUnlabeled => '未标注';

  @override
  String get detailMainSetPace => '主课配速';

  @override
  String get detailMainSetHr => '主课心率';

  @override
  String qualityCompletionValue(Object value) {
    return '完成 $value';
  }

  @override
  String get gradeExcellent => '优秀';

  @override
  String get gradeGood => '良好';

  @override
  String get gradeFair => '一般';

  @override
  String get gradePoor => '需调整';

  @override
  String get gradeUnknown => '数据不足';

  @override
  String get suggestionShortSession => '本次课量偏少，下次按时间安排留出完整训练窗口。';

  @override
  String get suggestionOverSession => '本次超出计划较多，注意额外负荷和恢复。';

  @override
  String get suggestionPacingVariable => '配速波动偏大，稳定跑可尝试前慢后稳。';

  @override
  String get suggestionHrOffTarget => '平均心率偏离目标区间，下次先核对热身和强度。';

  @override
  String get suggestionSubjectiveFatigue => '自评体力偏低，下一次同类训练前优先恢复。';

  @override
  String get suggestionRecoveryNeeded => '负荷偏高或恢复不足，建议降低强度或安排休息。';

  @override
  String get suggestionMaintainProgress => '执行稳定，保持当前训练节奏。';

  @override
  String get suggestionMoreData => '补全心率、分段或计划信息后再评估。';

  @override
  String get planReviewTitle => '课表复盘';

  @override
  String planReviewSubtitle(int days) {
    return '最近 $days 天';
  }

  @override
  String get planReviewScore => '课表评分';

  @override
  String get planReviewCompletion => '完成率';

  @override
  String get planReviewVolume => '课量完成';

  @override
  String get planReviewAvgQuality => '平均质量';

  @override
  String planReviewCompleted(int count) {
    return '已完成 $count 节';
  }

  @override
  String planReviewMissed(int count) {
    return '漏练 $count 节';
  }

  @override
  String planReviewExtra(int count) {
    return '额外 $count 节';
  }

  @override
  String get workoutFilterPageEmpty => '已加载的记录中暂无匹配项';

  @override
  String planReviewPartial(int count) {
    return '部分完成 $count 节';
  }

  @override
  String planReviewUnverified(int count) {
    return '数据不足 $count 节';
  }

  @override
  String get planReviewDetails => '查看逐日评估';

  @override
  String get planReviewEmpty => '还没有已送达的课表记录';

  @override
  String get planReviewInsufficient => '完成几节课表后，这里会给出完成率、课量和质量评估。';

  @override
  String get reviewDone => '完成';

  @override
  String get reviewMissed => '漏练';

  @override
  String get reviewPartial => '部分完成';

  @override
  String get reviewUnverified => '数据不足';

  @override
  String get reviewExtra => '额外';

  @override
  String get reviewNone => '休息';

  @override
  String get insightAdherenceStrong => '课表完成度高，训练节奏稳定。';

  @override
  String get insightAdherenceOk => '大部分课表已完成，注意补上漏练。';

  @override
  String get insightAdherenceLow => '课表完成率偏低，先调整可执行的总量。';

  @override
  String get insightExtraSessions => '出现了计划外训练，留意累计负荷。';

  @override
  String get insightQualityLow => '已完成训练的平均质量偏低。';

  @override
  String get insightVolumeLow => '实际课量低于计划，下次留出更完整的时间。';

  @override
  String get insightPlanEffective => '本轮课表执行有效，可以循序渐进。';

  @override
  String get insightInsufficientData => '可评估的已送达课表不足。';

  @override
  String get reviewSuggestionKeepRegularSchedule => '把关键训练固定在更容易完成的日期。';

  @override
  String get reviewSuggestionReviewExtraLoad => '减少计划外高强度训练，给恢复留空间。';

  @override
  String get reviewSuggestionReduceIntensityOrRecover => '下一轮适当降低强度，先恢复再推进。';

  @override
  String get reviewSuggestionAdjustPlanToTime => '按可支配时间缩短课表，避免长期漏练。';

  @override
  String get reviewSuggestionProgressGradually => '保持完成度，再逐步增加训练量。';

  @override
  String get reviewSuggestionMoreData => '先发布并完成几节可对照的课表。';

  @override
  String get weekdayMon => '周一';

  @override
  String get weekdayTue => '周二';

  @override
  String get weekdayWed => '周三';

  @override
  String get weekdayThu => '周四';

  @override
  String get weekdayFri => '周五';

  @override
  String get weekdaySat => '周六';

  @override
  String get weekdaySun => '周日';

  @override
  String get navAi => 'AI';

  @override
  String get racesEntryNote => '比赛目标、日期与目标配速';

  @override
  String get performanceIncluded => '纳入跑力计算';

  @override
  String get performanceIncludedNote => '关闭后，这次训练不会参与成绩跑力、比赛预测和技术统计，原始记录仍保留';

  @override
  String get performanceIncludedFailed => '保存失败，请重试';

  @override
  String get powerProgressTitle => '跑力变化';

  @override
  String get powerProgressInfo => '即时跑力来自单次训练，当前跑力按最近训练平滑。';

  @override
  String get powerHistoryTitle => '六个月跑力分析';

  @override
  String get powerHistoryNote => '最近 180 天的成绩跑力；列表视图展示月度均值。';

  @override
  String get powerHistoryChart => '图示';

  @override
  String get powerHistoryList => '列表';

  @override
  String get powerHistoryMonthlyAverage => '月度均值';

  @override
  String get powerHistoryEmpty => '跑力历史不足，暂不能进行六个月分析。';

  @override
  String get powerPercentileTitle => '百分位';

  @override
  String get powerPercentileUnavailable => '暂无可比数据。需要经过验证的参考样本后才能显示百分位。';

  @override
  String paceZonesTrainingBasis(String power) {
    return '近期训练成绩推算 · $power';
  }

  @override
  String get morningTitle => '今日训练指导';

  @override
  String get morningUnavailable => '暂时无法读取晨间数据';

  @override
  String get morningInsufficient => '今日恢复证据不足';

  @override
  String get morningInsufficientAdvice => '如安排了跑步，先轻松热身，再按实际体感决定是否继续关键课。';

  @override
  String get morningEaseOff => '优先轻松训练或休息';

  @override
  String get morningEaseOffAdvice =>
      '恢复信号的偏离相互印证，或与近期负荷偏高同时出现。考虑缩短训练、改成轻松跑，或顺延强度课。';

  @override
  String get morningWarmup => '先轻松热身，再决定强度';

  @override
  String get morningWarmupAdvice =>
      '结合下方证据和主观疲劳复核。体感、呼吸或心率反应和平时相比有变化时，缩短训练或降低强度。';

  @override
  String get morningFollowPlan => '可按原计划起跑';

  @override
  String get morningFollowPlanAdvice =>
      '晨间信号与近期负荷处在可参考范围。维持原计划的强度和课量，并按热身体感调整。';

  @override
  String get morningDone => '今日已有训练记录';

  @override
  String get morningDoneAdvice => '先复盘已完成的训练和实际体感，再根据恢复情况安排下一节。';

  @override
  String get morningSleep => '昨夜主睡眠';

  @override
  String get morningShortSleep => '昨夜主睡眠少于 6 小时';

  @override
  String get morningElevatedLoad => '近期负荷高于长期水平';

  @override
  String get morningAwake => '昨夜清醒时长';

  @override
  String get morningHrv => '睡眠 HRV';

  @override
  String get morningSleepHr => '睡眠静息心率';

  @override
  String get morningRestingHr => '睡眠汇总静息心率';

  @override
  String get morningOutsideToday => '今日偏离常见范围';

  @override
  String get morningOutsideWeek => '近期中位数偏离';

  @override
  String morningLastSleep(String date) {
    return '最近记录的睡眠醒来日为 $date';
  }

  @override
  String morningSignalHistory(String baseline, int count, String recent) {
    return '前 28 天基线 $baseline（$count 晚） · 前 7 天中位数 $recent';
  }

  @override
  String morningLoadContext(
    String date,
    String longTerm,
    String shortTerm,
    String change,
  ) {
    return '截至 $date，长期负荷 $longTerm，短期疲劳负荷 $shortTerm · 长期负荷 7 天变化 $change';
  }

  @override
  String get morningStaleLoad => '负荷来自较早的记录，仅供历史对照。';

  @override
  String morningPowerContext(
    String date,
    String value,
    String change,
    String effortDate,
  ) {
    return '截至 $date，心率跑力 $value · 7 天变化 $change · 最近有效训练 $effortDate';
  }

  @override
  String get runningReviewTitle => '跑步强度与稳定性';

  @override
  String get runningReviewUnavailable => '暂时无法读取跑步分析';

  @override
  String get runningReviewNoData => '这个周期内可用的分段不足';

  @override
  String get runningReviewStability => '配速稳定度';

  @override
  String get runningReviewStabilityNote =>
      '按整公里分段计算变异系数（CV），每周显示中位数。优先比较同课型、同路况的训练。';

  @override
  String get runningReviewRoad => '户外';

  @override
  String get runningReviewTreadmill => '跑台';

  @override
  String runningReviewStabilityValue(String value, int count) {
    return '$value% · $count 次';
  }

  @override
  String get runningReviewPaceZones => '户外配速区间';

  @override
  String get runningReviewRaceSource => '完赛与训练';

  @override
  String get runningReviewTrainingSource => '近期训练估计';

  @override
  String get runningReviewHeartRateSource => '心率跑力参考';

  @override
  String runningReviewCoverage(String basis, String coverage) {
    return '$basis · 整公里分段覆盖 $coverage';
  }

  @override
  String runningReviewLoad(String value, String coverage) {
    return '分段估算 TRIMP $value · 心率覆盖 $coverage';
  }

  @override
  String get runningReviewHr => '设备阈值心率分带';

  @override
  String get runningReviewNoThreshold => '需要近 90 天的设备阈值心率和有效分段心率';

  @override
  String runningReviewHrBasis(String value, String date) {
    return '阈值 $value bpm · $date · 按整公里分段';
  }

  @override
  String get runningReviewDurability => '长跑心率／速度解耦';

  @override
  String get runningReviewDurabilityEmpty => '需要至少 45 分钟稳定平路跑，并有完整分段心率和坡度数据';

  @override
  String runningReviewDurabilityValue(String value, int count) {
    return '后段相对前段的变化中位数 $value% · $count 次平路长跑';
  }

  @override
  String raceAdjustmentVolumeBasis(String baseline, String recent) {
    return '前四周周跑量中位数 $baseline km，最近完整 7 天 $recent km。右侧是各情景的周跑量。';
  }

  @override
  String get raceAdjustmentTitle => '备赛调整';

  @override
  String get raceAdjustmentNoRace => '添加赛事后可对比不同赛前调整策略。';

  @override
  String get raceAdjustmentFullRest => '充分休息';

  @override
  String get raceAdjustmentReduce50 => '减量 50%';

  @override
  String get raceAdjustmentReduce20 => '减量 20%';

  @override
  String get raceAdjustmentPending => '待验证';

  @override
  String get raceAdjustmentUnavailable => '恢复时间估算需要经过模型验证，当前不展示估算天数。';

  @override
  String get advancedPredictionTitle => '进阶成绩预测';

  @override
  String get advancedPredictionStatus => '暂不可用';

  @override
  String get advancedPredictionBody => '需要跨比赛距离、地形和训练历史完成样本外验证。模型验证前不展示估算数值。';

  @override
  String get powerLevel => '跑力水平';

  @override
  String get powerLevelBeginner => '入门';

  @override
  String get powerLevelBasic => '基础';

  @override
  String get powerLevelAdvanced => '进阶';

  @override
  String get powerLevelStrong => '强健';

  @override
  String get powerLevelElite => '精英';

  @override
  String get aiTitle => 'AI 教练';

  @override
  String get expertCoach => '训练教练';

  @override
  String get expertPlanner => '课表设计师';

  @override
  String get expertAnalyst => '跑步分析师';

  @override
  String get expertRace => '比赛策略师';

  @override
  String get expertCoachDesc => '评估训练负荷、恢复和状态，给出本周怎么练的建议';

  @override
  String get expertPlannerDesc => '根据目标和最近训练，生成一份可推送到手表的课表';

  @override
  String get expertAnalystDesc => '逐条看最近的训练记录，分析配速、心率和跑力变化';

  @override
  String get expertRaceDesc => '结合成绩预测和赛事计划，安排目标配速与赛前减量';

  @override
  String get aiClearChat => '清空对话';

  @override
  String get aiClearChatTitle => '清空这段对话？';

  @override
  String get aiClearChatBody => '只会删掉本机上的聊天内容，不影响课表和训练记录。';

  @override
  String get aiSettingsTitle => 'AI 设置';

  @override
  String get aiSettingsIntro =>
      'AI 通过 OpenAI 兼容接口调用。Key 只保存在本机安全存储，每次提问时才随请求发给你填写的服务商。';

  @override
  String get aiEnabled => '启用 AI';

  @override
  String get aiEnabledHint => '关闭后不会发起对话、自动分析或每周总结请求。';

  @override
  String get aiTestConnection => '测试连接';

  @override
  String get aiTesting => '正在测试…';

  @override
  String get aiTestSuccess => '连接成功';

  @override
  String get aiTestFailed => '连接失败，请检查 Key、接口地址和模型。';

  @override
  String get aiDeleteKey => '删除已保存的 Key';

  @override
  String get aiDeleteKeyTitle => '删除 API Key？';

  @override
  String get aiDeleteKeyBody => '删除后 AI 对话和自动分析将停止，直到重新配置 Key。';

  @override
  String get aiKeyDeleted => 'API Key 已删除';

  @override
  String get aiApiKey => 'API Key';

  @override
  String get aiApiKeyHint => '粘贴你的 API Key';

  @override
  String get aiApiKeySaved => '已保存，留空表示不修改';

  @override
  String get aiBaseUrl => '接口地址';

  @override
  String get aiBaseUrlHint => 'OpenAI 兼容地址，例如 https://api.openai.com/v1';

  @override
  String get aiModel => '模型';

  @override
  String get aiModelHint => '例如 gpt-4o-mini、deepseek-chat';

  @override
  String get aiLookback => '分析最近多少天';

  @override
  String get aiDays => '天';

  @override
  String get aiDataScopes => '授权给 AI 的数据';

  @override
  String get aiDataScopesHint => '只发送勾选的数据。每次提问时现做一份快照，应用不会把对话存到云端。';

  @override
  String get aiScopeWorkouts => '训练记录';

  @override
  String get aiScopeHeartRate => '心率';

  @override
  String get aiScopeLoad => '训练负荷与状态';

  @override
  String get aiScopeRecovery => '睡眠与恢复';

  @override
  String get aiScopePerformance => '跑力与成绩预测';

  @override
  String get aiScopePlan => '现有课表';

  @override
  String get aiScopeRaces => '赛事计划';

  @override
  String get aiScopeGoal => '我的目标与偏好';

  @override
  String get aiGoal => '我的目标';

  @override
  String get aiGoalHint => '例如：11 月半马跑进 1:45，每周能练 4 次';

  @override
  String get aiCustom => '自定义指令';

  @override
  String get aiCustomHint => '追加在当前专家的提示词后面，例如：回答简短一点';

  @override
  String get aiAutoWorkoutReview => '自动训练点评';

  @override
  String get aiAutoWorkoutReviewHint => '新训练同步完成后自动生成并缓存点评。';

  @override
  String get aiWeeklySummary => '每周总结';

  @override
  String get aiWeeklySummaryHint => '周结束后的首次启动时生成上一周总结。';

  @override
  String get aiWorkoutReviewPrompt => '训练点评提示词';

  @override
  String get aiResetDefault => '恢复默认';

  @override
  String get aiReviewTitle => 'AI 训练点评';

  @override
  String aiReviewCached(String date) {
    return '生成于 $date';
  }

  @override
  String get aiReviewDisabledBody => 'AI 分析未开启。启用 AI 并配置 API Key 后可生成点评。';

  @override
  String get aiReviewSettings => '打开 AI 设置';

  @override
  String get aiReviewGenerating => '正在生成点评…';

  @override
  String get aiReviewFailed => '点评生成失败';

  @override
  String get aiReviewEmptyBody => '根据这次训练的指标生成教练点评。';

  @override
  String get aiReviewDataInsufficient => '这次训练的可用数据还不足以生成 AI 点评。';

  @override
  String get aiReviewGenerate => '生成点评';

  @override
  String get aiReviewRegenerate => '重新生成';

  @override
  String get aiReviewComparison => '同类对比';

  @override
  String get aiReviewAssessment => '整体评估';

  @override
  String get aiReviewRecommendations => '下一步建议';

  @override
  String get aiReviewEvidence => '数据依据';

  @override
  String get aiReviewLimitations => '数据限制';

  @override
  String get aiFavorite => '收藏';

  @override
  String get aiUnfavorite => '取消收藏';

  @override
  String get aiWeeklySummaryTitle => '每周总结';

  @override
  String get aiWeeklySummaryEmptyBody => '为最近一个完整周生成总结。';

  @override
  String get aiWeeklySummaryGenerate => '生成总结';

  @override
  String get aiWeeklySummaryRegenerate => '重新生成';

  @override
  String get aiViewWeek => '查看本周';

  @override
  String get aiWeeklySummaryGenerating => '正在生成总结…';

  @override
  String get aiWeeklySummaryFailed => '每周总结生成失败';

  @override
  String get aiWeeklySummaryNoData => '最近一个完整周还没有训练记录。';

  @override
  String get aiWeeklyAnalysisTitle => '近 7 天分析';

  @override
  String get aiWeeklyAnalysisEmptyBody => '生成最近 7 天的训练分析。';

  @override
  String get aiWeeklyAnalysisGenerate => '分析近 7 天';

  @override
  String get aiWeeklyAnalysisRegenerate => '重新生成';

  @override
  String get aiWeeklyAnalysisGenerating => '正在分析近 7 天…';

  @override
  String get aiWeeklyAnalysisFailed => '近 7 天分析生成失败';

  @override
  String get aiWeeklyAnalysisNoData => '最近 7 天还没有训练记录。';

  @override
  String get aiWeeklyAnalysisVolume => '跑量';

  @override
  String get aiWeeklyAnalysisLoad => '负荷';

  @override
  String get aiWeeklyAnalysisNextSteps => '下一步';

  @override
  String get aiRecentReviewsTitle => '最近 AI 点评';

  @override
  String get aiSummaryKeySessions => '关键训练';

  @override
  String get aiSummaryRecovery => '恢复与睡眠';

  @override
  String get aiSummaryAdherence => '课表执行';

  @override
  String get aiSummaryProgressRisks => '进步与风险';

  @override
  String get aiSummaryNextWeek => '下周重点';

  @override
  String get aiSummaryLimitations => '数据限制';

  @override
  String get aiSave => '保存';

  @override
  String get aiSaved => 'AI 设置已保存';

  @override
  String get aiKeyRequired => '请先填写 API Key';

  @override
  String get aiEmptyTitle => '和 AI 教练聊聊';

  @override
  String get aiEmptyBody => 'AI 只会看到你在设置里授权的数据；生成的课表要先在课表页确认，才会推到手表。';

  @override
  String get aiSampleStatus => '评估我最近的训练状态';

  @override
  String get aiSamplePlan => '帮我排下 4 周课表';

  @override
  String get aiSampleAnalyze => '分析我最近一次长跑';

  @override
  String get aiDisclaimer => 'AI 的建议仅供参考；有伤病或不适请先咨询医生。';

  @override
  String get aiThinking => '思考中…';

  @override
  String get aiInputHint => '问点什么';

  @override
  String get aiConfigureFirst => '先配置 API Key';

  @override
  String get aiSend => '发送';

  @override
  String get aiStop => '停止';

  @override
  String get aiScopeNone => '还没有授权任何数据';

  @override
  String aiScopeSummary(int count) {
    return '已授权 $count 项数据';
  }

  @override
  String get aiScopeWorkoutsRequired => '请先授权训练记录后再生成分析';

  @override
  String get aiManageScopes => '管理授权';

  @override
  String get aiNotConfigured => '还没有配置 AI。填入 API Key、接口地址和模型后就能对话';

  @override
  String get aiConfigure => '配置';

  @override
  String aiPlanReady(int count) {
    return '已生成课表 · $count 条训练';
  }

  @override
  String get aiPlanImport => '载入课表';

  @override
  String get aiPlanImportTitle => '载入 AI 课表？';

  @override
  String aiPlanImportBody(int count) {
    return '会把这 $count 条训练放进课表编辑器，替换今天起 28 天的安排。还没有推送，可以逐天检查后再推。';
  }

  @override
  String get aiPlanImportConfirm => '载入';

  @override
  String get aiPlanImported => '已载入课表，检查后即可推送';

  @override
  String get aiPlanEmpty => '生成的课表没有落在今天起 28 天内的训练';

  @override
  String aiDroppedDays(int count) {
    return '有 $count 天超出范围，已忽略';
  }

  @override
  String get statisticsTitle => '运动统计';

  @override
  String get statisticsEntryNote => '按周、月、年查看跑量与训练负荷';

  @override
  String get statisticsWeek => '周';

  @override
  String get statisticsMonth => '月';

  @override
  String get statisticsYear => '年';

  @override
  String get statisticsAll => '总';

  @override
  String get statisticsAllTime => '全部时间';

  @override
  String get statisticsDistance => '距离';

  @override
  String get statisticsDuration => '时长';

  @override
  String get statisticsDistanceChart => '跑步距离（公里）';

  @override
  String get statisticsDurationChart => '训练时长（分钟）';

  @override
  String get statisticsSummary => '本期统计';

  @override
  String statisticsCount(int count) {
    return '共计跑步 $count 次';
  }

  @override
  String get statisticsEmpty => '所选周期还没有跑步数据';

  @override
  String get statisticsLoadNote => '训练负荷为所选周期内每日 TRIMP 之和';

  @override
  String get technicalTitle => '跑步技术';

  @override
  String get technicalNote => '按配速区间汇总；缺失测量保持为空';

  @override
  String get technicalIntensity => '强度';

  @override
  String get technicalCadence => '步频';

  @override
  String get technicalStride => '步幅';

  @override
  String get technicalGroundContact => '触地时间';

  @override
  String get technicalVerticalRatio => '垂直步幅比';

  @override
  String get technicalFlightTime => '腾空时间';

  @override
  String get technicalContactFlightRatio => '触地腾空比';

  @override
  String get technicalBalance => '触地平衡';

  @override
  String get technicalVerticalOscillation => '垂直振幅';

  @override
  String get technicalEmpty => '还没有跑步技术数据';

  @override
  String get technicalPeriod => '周期';

  @override
  String get technicalCompare => '对比';

  @override
  String get technicalCompareTitle => '训练对比';

  @override
  String get technicalSelectFirst => '选择第一次训练';

  @override
  String get technicalSelectSecond => '选择第二次训练';

  @override
  String get technicalWorkoutA => '训练 A';

  @override
  String get technicalWorkoutB => '训练 B';

  @override
  String get technicalMetric => '指标';

  @override
  String get technicalCompareEmpty => '至少需要两次训练才能对比';

  @override
  String get sleepTitle => '睡眠状态';

  @override
  String get sleepEmpty => '还没有睡眠数据';

  @override
  String sleepNights(int count) {
    return '$count 晚';
  }

  @override
  String get sleepAverageDuration => '平均时长';

  @override
  String get sleepAverageBedtime => '平均入睡';

  @override
  String get sleepAverageWake => '平均起床';

  @override
  String get sleepRegularity => '规律分';

  @override
  String get sleepDurationChart => '睡眠时长';

  @override
  String get thresholdTitle => '当前乳酸阈值';

  @override
  String get thresholdEmpty => '还没有乳酸阈值数据';

  @override
  String get thresholdHeartRate => '阈值心率';

  @override
  String get thresholdPace => '阈值配速';

  @override
  String thresholdMeasuredOn(String date) {
    return '测量于 $date';
  }

  @override
  String get trainingTrend => '训练趋势';

  @override
  String get trainingTrendNote => '负荷差 = 长期负荷 − 短期负荷';

  @override
  String get trainingAdviceReady => '状态良好，可以按计划训练';

  @override
  String get trainingAdviceNormal => '正常训练，注意休息与恢复';

  @override
  String get trainingAdviceTired => '疲劳偏高，建议减量恢复';

  @override
  String get weeklyTraining => '过去四周';

  @override
  String get weeklyDistance => '周均跑量';

  @override
  String get weeklyLoad => '周均负荷';

  @override
  String get weeklyAverageNote => '近 28 天平均到每周';

  @override
  String get advancedData => '高级数据';

  @override
  String get advancedNotConnected => '未连接 · 补全 HRV、压力、血氧等指标';

  @override
  String advancedConnectedAs(String id) {
    return '已连接 · 账号 $id';
  }

  @override
  String get advancedConnect => '连接高级数据';

  @override
  String get advancedDisconnect => '断开高级数据';

  @override
  String get advancedLoginTitle => '登录 Zepp';

  @override
  String get advancedLoginHint =>
      '高级数据只支持 Zepp 邮箱 / 手机号 + 密码登录，不支持 Google、Apple、微信等第三方登录。';

  @override
  String get advancedLoginWaiting => '等待登录…';

  @override
  String get advancedRegionChecking => '已读取登录凭据，正在确认区域…';

  @override
  String get advancedThirdPartyBlocked => '高级数据只支持邮箱 / 手机号 + 密码登录';

  @override
  String get advancedRegionUnreachable => '暂时无法连接 Zepp 区域服务，请检查网络后重试。';

  @override
  String get advancedOtherAccount => '登录的 Zepp 账号与当前库不是同一个，已取消保存。';

  @override
  String get advancedLoginTimeout => '登录超时，请重试';

  @override
  String get advancedFallbackPage => '打开备用登录页';

  @override
  String get syncRange => '同步范围';

  @override
  String syncRangeYears(int years) {
    return '$years 年';
  }

  @override
  String get syncRangeHint => '首次同步和补全历史使用；之后只补增量';

  @override
  String get syncHistoryNow => '补全历史';

  @override
  String get syncHistoryDone => '历史同步完成';

  @override
  String get planClearCloud => '清空云端课表';

  @override
  String get planClearCloudTitle => '清空手表上的课表？';

  @override
  String get planClearCloudBody =>
      '会删掉今天起 ZeppBridge 推送到手表的全部课表；RQrun 等其它来源不受影响。此操作不可恢复。';

  @override
  String get planClearCloudConfirm => '确认清空';

  @override
  String get planClearCloudDone => '已清空云端课表';

  @override
  String get planClearCloudPartial => '部分窗口结果不确定，下次同步会自动补发';

  @override
  String get mcpTitle => '本地 AI（MCP）';

  @override
  String get mcpReadRange => '读取范围';

  @override
  String get mcpCategories => '允许读取的数据';

  @override
  String get mcpAllowWrites => '允许 AI 写入履历';

  @override
  String get mcpAllowPublish => '允许 AI 发布课表';

  @override
  String get mcpCopyConfig => '复制 MCP 配置';

  @override
  String get mcpMissingBinary =>
      '还没找到 zeppbridge-mcp.exe，请先运行 cargo build -p zeppbridge-mcp --release。';

  @override
  String get mcpSaved => '已保存 MCP 权限';

  @override
  String get mcpAllHistory => '全部历史';

  @override
  String mcpDays(int days) {
    return '最近 $days 天';
  }

  @override
  String get mcpWorkouts => '运动记录';

  @override
  String get mcpHeartRate => '心率';

  @override
  String get mcpCadence => '步频 / 步幅';

  @override
  String get mcpSleep => '睡眠';

  @override
  String get mcpRecovery => '恢复 / HRV';

  @override
  String get mcpTraining => '训练负荷';

  @override
  String get mcpBody => '身体指标';

  @override
  String get mcpRoute => '轨迹';

  @override
  String get mcpJournal => '履历';

  @override
  String get importLibrary => '导入现有 ZeppBridge 数据';

  @override
  String get importLibraryHint => '复制到本应用的数据目录，源库保持不动；重启后生效';

  @override
  String get importPendingRestart => '已导入，请重启应用完成迁移';

  @override
  String get openDataDir => '打开数据目录';

  @override
  String get clearLocalData => '清除本地数据';

  @override
  String get clearLocalDataBody => '会删除本机的训练库与授权元数据，不会影响云端数据。此操作不可恢复。';

  @override
  String librarySummary(int workouts, int version) {
    return '共 $workouts 条训练 · schema v$version';
  }

  @override
  String get selectWorkoutHint => '从左侧选择一次训练查看详情';

  @override
  String get overviewDeltaNote => '较前 30 天';

  @override
  String get overviewEmptyBody => '连接 Zepp 账号并同步后，这里会显示你的跑力、跑量和训练状态';

  @override
  String get overviewFormWindow => '近 90 天';

  @override
  String get detailStableSegment => '稳定段';

  @override
  String get bestFitness => '周期最佳体能';

  @override
  String get weeklyRunVolume => '周跑步训练量';

  @override
  String get weeklyRunVolumeNote => '最近四个自然周，含本周';

  @override
  String get detailOfflineRoute => '离线轨迹';

  @override
  String get detailPaceZonesEstimate => '按分段平均配速和分段时长估算';

  @override
  String get detailPaceOutsideZones => '区间之外';

  @override
  String get detailSplitAscent => '分段爬升';

  @override
  String get latestTraining => '最近一次训练';

  @override
  String get planManage => '管理课表';

  @override
  String get advancedPredictionTarget => '目标完赛用时';

  @override
  String get advancedPredictionFaster => '目标快于模型预测区间';

  @override
  String get advancedPredictionWithin => '目标落在模型预测区间内';

  @override
  String get advancedPredictionSlower => '目标慢于模型预测区间';

  @override
  String get technicalPeriodCompare => '周期对比';

  @override
  String get technicalPickPaceZone => '配速区间';

  @override
  String get technicalPeriodNote => '两个周期均以今天结束，同一配速区间对比';

  @override
  String get runningReviewZoneLoad => '跑步各强度训练负荷';

  @override
  String get raceCountdownTitle => '赛事倒计时';

  @override
  String get raceCountdownEmpty => '暂无待参加的赛事';

  @override
  String get technicalByWorkout => '按训练';

  @override
  String get advancedPredictionOpen => '比较目标成绩';

  @override
  String get advancedPredictionHistory => '同距离历史成绩';

  @override
  String get advancedPredictionHistoryGoal => '历史达标场次';

  @override
  String get advancedPredictionNoHistory => '这段时间暂无同距离完赛成绩';

  @override
  String get statisticsSport => '运动类型';

  @override
  String get statisticsSportEmpty => '本期没有该类型的运动';

  @override
  String get detailHeartRateTrend => '心率';

  @override
  String get detailRecordedPower => '跑步功率';

  @override
  String get detailAltitudeTrend => '海拔变化';

  @override
  String get detailRecordedTrend => '按运动时间展示腕表采样';

  @override
  String get technicalSelectFirstPeriod => '第一个周期';

  @override
  String get technicalSelectSecondPeriod => '第二个周期';

  @override
  String get abilityRadarTitle => '五维跑力分析';

  @override
  String get abilityRadarSubtitle => '从心肺耐力、速度与步态动力学拆解能力结构';

  @override
  String get abilityDimEndurance => '有氧耐力';

  @override
  String get abilityDimSpeed => '速度潜力';

  @override
  String get abilityDimThreshold => '乳酸阈值';

  @override
  String get abilityDimStability => '配速稳态';

  @override
  String get abilityDimEconomy => '跑步经济';

  @override
  String get abilityProfileBalanced => '均衡发展型';

  @override
  String get abilityProfileAerobic => '耐力优势型';

  @override
  String get abilityProfileSpeed => '速度爆发型';

  @override
  String get abilityProfileThreshold => '阈值推进型';

  @override
  String get abilityProfileSteady => '稳态节奏型';

  @override
  String get abilityProfileEconomical => '高效经济型';

  @override
  String get abilityProfileInsufficient => '数据积累中';

  @override
  String abilityFocusHint(String dimension) {
    return '优先强化：$dimension';
  }

  @override
  String predictionPowerBasis(String power) {
    return '预测跑力 $power';
  }

  @override
  String get racePredictionSourcePower => '跑力动力学';

  @override
  String get loadStatusCoachBalanced => '刺激与恢复均衡，处于稳步变强区间';

  @override
  String get loadStatusCoachReady => '恢复充分，体能领先疲劳，适合重点课表或赛事';

  @override
  String get loadStatusCoachTired => '短期疲劳高于体能储备，建议降速稳态或休整';

  @override
  String get settingsSectionAccount => '账号与同步';

  @override
  String get settingsSectionSync => '同步设置';

  @override
  String get settingsSectionAi => 'AI 教练';

  @override
  String get settingsSectionData => '数据与隐私';

  @override
  String get settingsSectionAbout => '关于应用';

  @override
  String settingsAiSubtitleReady(String model) {
    return '已启用 · $model';
  }

  @override
  String get settingsAiSubtitleDisabled => '已关闭';

  @override
  String get settingsAiSubtitleUnconfigured => '未配置 API Key';

  @override
  String get settingsClearDataHint => '清空本机训练库与授权记录，不影响云端';

  @override
  String get detailShowMoreMetrics => '展开更多数据';

  @override
  String get detailHideMoreMetrics => '收起更多数据';

  @override
  String get detailSplitsTotal => '总计';

  @override
  String get detailSplitColumn => '分段';

  @override
  String get detailSplitDuration => '用时';

  @override
  String get detailChartAvg => '平均';

  @override
  String get detailChartBest => '最佳';

  @override
  String get detailChartMax => '最大';

  @override
  String get detailElevationGain => '总爬升';

  @override
  String get detailElevationLoss => '总下降';

  @override
  String get detailAerobicEfficiency => '有氧效率';

  @override
  String get detailViewAiAndQuality => 'AI 训练点评与质量评分';
}
