# 能力成熟度清单（v3.3）

[English](capability-maturity.md)

> 每项能力在 core / 桌面 / CLI / MCP / 本机 REST 里接通到哪一步、任务范围（MCP `--scope task`）管不管得到、在哪些平台上验过、还有什么已知限制。「验证」一栏只写真跑过的，推断的不写。

## 一览

| 能力 | core | 桌面 | CLI | MCP | 本机 REST | 任务范围 |
|---|---|---|---|---|---|---|
| 高级数据同步 / 历史补拉 | ✓ | ✓ 手动、自动、首连后补 180 天 | ✓ `sync` | ✓ `sync_now`（调用 CLI 同步） | — | 拒绝 |
| 官方开放平台授权与拉取 | ✓ | ✓ 授权经 Cloudflare 中转 | ✓ 使用桌面授权同步和续期：`sync`、`sleep-history`、`workout-details` | `sync_now` 走 CLI | — | 不适用 |
| 导入（保留轨迹分段的 GPX、包含多场运动或力量组的 FIT、Strava 导出包、Apple 健康；Beta 实验室里的 unstrap 备份） | ✓ | ✓ | ✗ | — | — | 不适用 |
| 本地重解析 | ✓ | ✓ 启动时按修订号自动、设置里手动 | ✓ `reprocess` | — | — | 不适用 |
| 数据导出（JSON / CSV / 带分段的 GPX / 含力量组的 FIT；「带走我的一切」；Beta 实验室里的 unstrap zip） | ✓ | ✓ | ✓ `export`（JSON / CSV / GPX / FIT） | ✓ `export_data`（JSON，最多 366 天） | — | 拒绝 |
| 交给 AI（单个 `.md` 任务包） | ✓ | ✓ | ✗ | 和任务范围共享任务定义 | — | 是它的来源 |
| 只读查询：运动 / 指标 / 睡眠 / 饮食 / 生活事件 / 数据健康 / 基线 | ✓ | ✓ 各页面 | `status` 只给概况 | ✓ 16 个工具 | 部分：`/health`、`/workouts/{id}/series` | 只管 MCP |
| 履历写入：伤病、生活事件、比赛、跑鞋、运动感受、运动类型 | ✓ | ✓ 读写 | ✓ `shoes`、`races`、`set-type`、`hide`、`restore` | ✓ 六个写工具，每一次都记进「AI 最近的改动」、可撤销 | — | 拒绝 |
| 备份、校验、排队恢复 | ✓ | ✓ | ✗ | — | — | 不适用 |
| 训练计划起草 / 发到手表 | ✓ | ✓ 粘贴 AI 回复、默认模板库、辅助热身 / 力量参考、另存为 / 替换、已保存课表、周视图、单天精调 | ✗ | ✓ 起草；发布要打开「允许 AI 直接发布训练计划」 | — | 拒绝 |
| 赛事计划 / PB 追踪 | ✓ | ✓ 赛事增删改查、复盘、完赛成绩、PB 卡片、最近五次趋势 | ✗ | — | — | — |
| 跑后打分 | ✓ | ✓ 概览小卡、计划留档 | ✗ | ✓ `get_training_plan` 里读（`recentFeedback`），`annotate_workout` 写 | — | 拒绝 |
| 跑步分析与图表 | ✓ | ✓ Flutter 跑者 / 分析 / 训练 Hub、主导航子标签与滚动位置保留、同步失败顶部横幅与重试、未连接 Zepp 顶部引导、备赛调整策略与待验证状态、跑力百分位暂无可比数据说明、进阶预测暂不可用状态、六个月跑力图 / 表切换、PB 最佳 / 次佳、跑者固定摘要、训练筛选 / 搜索 / 月份折叠、空态连接 / 同步引导、加载失败重试、对比、分段配速 / 心率趋势、八项跑步技术指标与训练对比、睡眠摘要、乳酸阈值 | ✗ | — | — | — |
| 跑步分段强度与备赛参考 | ✓ | ✓ 户外配速区间、分段 TRIMP 与阈值心率分布、户外 / 跑台配速稳定度、平路长跑解耦、按近期周量展示减量情景 | ✗ | — | — | — |
| 疲劳负荷与恢复 | ✓ | ✓ 同尺度长期 / 短期 TRIMP、缺测留空、按个人睡眠 HRV 与静息心率基线评估恢复；今日指导结合昨夜恢复信号及截至昨天的负荷和跑力 | ✗ | — | — | — |
| AI 训练点评 / 每周总结 / 近 7 天分析 | — | ✓ 结构化训练方法提示词、分项数据授权、基础强度与耐久证据、回溯范围与训练目标、本地缓存、收藏、展开 / 周记录跳转、自动触发、快捷入口、重试 / 重新生成；周总结的训练、恢复与课表口径为同一个完整自然周 | ✗ | — | — | — |
| 训练质量评分 / 课表复盘 | ✓ | ✓ Flutter 记录详情、最近 28 天课表评估；课表区分完成、部分完成、漏练、数据不足，课量按每节完成比例汇总 | ✗ | — | — | — |
| 睡前日志与睡醒心情（Zepp App 同一份） | ✓ 同步时拉回全部；在这里记的只存本机 | ✓ 首页早安打卡、今日一问「昨晚」、睡眠页睡前因素、睡眠列表上改一晚 | ✗ | ✓ `get_sleep_detail` 里读（`bedtimeJournal`） | — | 不带 |
| 教练笔记（AI 记忆） | ✓ | ✓ 改 / 删 / 导出 Markdown；交给 AI 的 `.md` 自动带上 | ✗ | ✓ `propose_coach_note`（立即生效，可在「AI 最近的改动」里撤销） | — | 拒绝 |
| 账号归属（一个库一个账号） | ✓ | ✓ | ✓ 同步前核对 | — | — | 不适用 |

图例：✓ 已接通；✗ 没接、要用得去桌面；— 按设计不做。

## 任务范围（MCP `--scope task`）

只对以 `--scope task` 启动的 MCP 生效（桌面打开「只给共享任务」时会加上它）。默认的 `full-readonly` 不受任务开关收窄，本机 REST 也不看任务。细则见[命令行与 MCP](cli-and-mcp.zh-CN.md) 的「访问范围」一节，这里只列每个工具的处理方式：

| 工具 | 任务范围里 |
|---|---|
| `list_workouts`、`get_workout_insight`、`get_workout_detail` | 只看授权的运动；排除的字段不出去（`get_workout_detail` 连心率区间、步幅这类能算回来的也去掉）；洞察基线按授权集重算 |
| `get_workout_series` | 精确轨迹一律不给；任务排除了任一字段的运动，逐点序列整个拒绝 |
| `get_metric_series`、`get_metric_records`、`list_sleep_sessions`、`get_sleep_detail` | 裁到授权日期窗；排除的指标拒绝、排除的字段不出现；归不进任何类别的指标拒绝 |
| `get_food_data` | 只给按天摄入合计（归身体类），不给逐条饮食 |
| `list_available_metrics`、`list_life_events`、`get_data_health`、`get_baselines` | 整库视角，整体拒绝 |
| `get_training_context`、`get_athlete_profile`、`get_training_plan`、`draft_training_plan`、`publish_training_plan`、`propose_coach_note` | 跨类别、跨日期或训练计划账本，整体拒绝 |
| 写入和动作工具（`save_*`、`annotate_workout`、`set_workout_type`、`sync_now`、`export_data`） | 整体拒绝 |

没选运动的任务（「最近 N 天」）窗口截止到今天，导出和 MCP 用同一个函数算（`ai_tasks::coverage::task_window`）。

## 平台

| 平台 | 验证到哪一步 |
|---|---|
| Windows 10 / 11 | 维护者本人账号日常使用；CI 检查与全部测试 |
| macOS（Apple 芯片） | CI 的 `macos-latest`：格式、检查、Clippy、全部测试通过，dmg / app.tar.gz 能打出来。维护者没有 Mac，真机表现靠贡献者反馈 |
| Linux（x86_64） | CI 验证编译和测试，发布提供 deb / rpm / AppImage / Flatpak，Docker 镜像有离线自检。Arch x86_64 可从 AUR 安装 `zeppbridge-git`；已在 Arch/Wayland 真机验证界面渲染、登录、同步与数据显示。见 [Linux 指南](../guides/linux.zh-CN.md) |

只有真机才验得出、还没系统验过的：Mac / Linux WebView 里的毛玻璃效果；Wayland 下把文件拖进 AI 对话框（拖文件插件在 Linux 走 X11）；「在资源管理器里显示」在 Mac 应叫「访达」、Linux 应叫「文件管理器」。Windows 的 MSI 不接受 `3.0.0-beta.N` 这种预发布版本号，而 CI 的 Windows 打包一次同时出 NSIS 和 MSI，所以只有 `3.0.0` 这种纯数字版本号才打得过。

## 已知限制

- **官方开放平台**：压力、血氧、经期、体重秤、房颤要另外向 Zepp 申请；长日期范围会被静默截断，所以按 ≤90 天分块拉；官方的每小时步数不全，以高级数据的逐分钟数据为主。详见[官方接口事实](official-api-facts.zh-CN.md)。
- **换账号**：一个 `data` 只装一个账号。设置里的「换个账号从头开始」会把当前 `data` 挪到 `data-before-时间`。两条渠道配置成不同账号时，桌面端将官方补充同步错误写入日志，CLI 在官方渠道结果中报告。
- **官方运动明细**：某条永久拿不到时会先放下，隔段时间再试。
- **自更新**：静默——打开就查，有新版本就在后台下载（验签），左上角标志外圈画进度、下好后亮一圈；用户点「更新」才替换，替换前先等同步 / 补拉结束。安装版走 NSIS（passive），便携版原地换 exe，Apple 芯片的 macOS 换 `.app`；Linux 交给包管理器或手动下载。便携版要求每次发版都带 `windows-x86_64-portable` 包（`scripts/release/package-portable.ps1`）。
- **升级**：单向，升上去回不去；回 2.x 只能用升级前快照，而快照在库确认完好后会自动删掉。
