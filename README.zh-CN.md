# PaceWise（智跑 AI）

**把 Zepp / Amazfit 的训练数据变成看得懂、能推回手表的个人训练面板。**

当前版本：**0.1.0**（早期版本，功能和界面仍在完善）。

PaceWise 是 [ZeppBridge](https://github.com/lingcang728/ZeppBridge) 的 fork。底层 Rust 内核已合并上游 **3.3.0**，界面从上游的 Tauri/Vue 桌面端改为 **Flutter**，一套代码覆盖 Android 和 Windows。

> 本项目与 Zepp 官方无关，只用于你有权访问的账号和数据。Zepp 合作方资料、应用凭据和真实健康数据不会进入仓库。

## 下载

从 [GitHub Releases](https://github.com/xiaoyuan0459/PaceWise/releases/latest) 下载对应平台的包。每次正式发布附带 `SHA256SUMS`。

- **Android 10+** 安装签名 APK，支持 ARM64 和 x86-64。
- **Windows 10/11 x64** 完整解压 ZIP，再打开 `PaceWise/pacebridge.exe`。包内含本地 MCP 和运行库，网页授权使用系统的 WebView2 Runtime。

## 现在能做什么

### 数据接入

- **Zepp 官方授权**：浏览器 OAuth，令牌保存在系统凭据存储。
- **高级数据**：应用内登录 Zepp 邮箱 / 手机号 + 密码，读取官方接口没有的 HRV、压力、血氧等指标；同步时以高级数据为主、官方授权补充。
- **同步范围**：默认最近 1 年，可在设置里选 1 / 2 / 3 / 5 / 10 年，并随时「补全历史」；之后自动增量同步。
- **导入现有库**：可选择已有的 ZeppBridge 数据目录，复制到 PaceWise 自己的数据目录，源库保持不动。

### 训练分析

- 概览：当前跑力、跑量、平均配速、训练负荷、恢复状态与训练趋势。
- 体能与统计页支持按运动类型查看自然周期数据，也可查看周跑量、体能疲劳、睡眠和跑步强度分布。
- 跑力页提供 30 / 90 / 180 天跑力趋势、个人纪录和训练配速区间。支持对照 5K / 10K / 半马 / 全马的目标用时、预测区间和历史赛果。
- 训练详情展示离线轨迹、分段表、配速与心率区间，以及腕表有记录时的步频、步幅、海拔、跑步功率和跑姿图表。在线底图在用户点击后加载。
- 技术页按配速区间汇总八项指标，可对照两次近期训练或两个周期。
- 训练质量：按完成度、配速稳定、心率目标、负荷恢复和主观感受给出可解释评分与建议。

### 课表

- 按周编辑训练，逐步配置热身、主训练、间歇与放松。
- 整批推送到 Zepp 手表，按 7 天窗口滚动提交。
- **清空云端课表**：删除今天起 ZeppBridge 推送的全部课表，其它来源（如 RQrun）不受影响。
- **课表复盘**：最近 28 天完成率、课量、平均训练质量和逐日结果，跑完后给出调整建议。

### 本地 AI（MCP）

- 随应用提供 `zeppbridge-mcp`，可接入 Claude Desktop、Codex 等支持 MCP 的客户端。
- 权限简化为：读取日期范围、勾选可读数据类别、是否允许 AI 写入履历、是否允许 AI 发布课表。
- 配置和权限在应用「设置 → 本地 AI（MCP）」里生成和保存。

### 服务器集成

- 内置 ZeppBridge 内核可通过 CLI / Docker 服务向 **SparkyFitness** 提供只读记录。SparkyFitness 从 v1.13.0 起以实验性功能提供该集成，详见[连接指南](docs/guides/sparkyfitness.zh-CN.md)。

### 桌面端

- 窗口尺寸与位置记忆、关闭到托盘、托盘菜单、运行期间每 6 小时后台增量同步。
- 宽屏侧栏 + 训练列表主从布局；支持 Esc / Alt+← 返回。
- 数据维护：导入现有 ZeppBridge 库、打开数据目录、清除本地数据。

## 平台

| 平台 | 状态 |
|---|---|
| Android 10+ | Releases 提供签名 APK |
| Windows 10/11 x64 | Releases 提供便携 ZIP |

iOS、macOS、Linux 桌面不在当前范围。

## 构建与测试

Rust 内核：

```powershell
cd src-tauri
cargo fmt --all -- --check
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace --locked
```

Flutter 应用：

```powershell
cd app
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter build apk --debug
```

Windows：

```powershell
cd app
flutter build windows --release
```

首次构建 Windows 前，请在「设置 → 系统 → 开发者选项」打开**开发者模式**；否则 Flutter 无法为插件创建符号链接。

MCP 二进制：

```powershell
cd src-tauri
cargo build -p zeppbridge-mcp --release
```

应用会在 exe 同目录、`src-tauri/target/release` 和 `src-tauri/target/debug` 中查找 `zeppbridge-mcp.exe`。

## 数据与隐私

- 健康数据只保存在本机 SQLite；默认不上传原始健康数据。
- Zepp 官方令牌与高级数据 App Token 存在系统凭据存储，不写日志、不进导出。
- AI / MCP 只读取用户明确授权的数据范围；写入和发布课表分别有独立开关。
- 高级数据登录结束后清理 WebView 的 Cookie 与缓存。

## 与上游的关系

- 内核、官方/高级数据同步、归一化、训练计划推送等底层能力来自 ZeppBridge。
- 本 fork 保留了 Flutter 应用、训练分析派生表和存储优化，移除了上游的 Tauri/Vue 桌面层。
- 数据库 schema 已合并到 **v59**；从上游 v55 库或旧 PaceWise 库都能自动迁移。
- 版本号按 PaceWise 自己的节奏走，目前是 0.1.0。

## 文档

- [开发文档](docs/development/development.zh-CN.md)
- [自动打包与发布](docs/releases/README.md)
- [架构说明](docs/reference/architecture.zh-CN.md)
- [CLI 与 MCP](docs/reference/cli-and-mcp.zh-CN.md)
- [仓库规则](AGENTS.md)

## License

[MIT](LICENSE)。上游版权与第三方许可见 [NOTICE](NOTICE)。
