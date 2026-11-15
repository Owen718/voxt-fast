# Voxt Fast 主窗口重写：需求文档

状态：v1 已实现，2026-11-16（分支 ui-redesign）。范围是加速版（bundle id 以 `.fast` 结尾，`VoxtFastProfile.isActive`）的主窗口。

## 1. 产品定位和用户

Voxt Fast 是一个在 Mac 本机运行的语音输入法：按住快捷键说话，松开后文字插入光标处，可选用本地 LLM 把口语整理成书面文字。卖点只有两个：**快**（出字 64–98 ms，整理 0.2–0.7 s）和**数据不出电脑**。

用户是拿到安装包试用的同事。他们每天用几十次听写，但很少打开主窗口。打开主窗口通常只为四件事：

| 频率 | 任务 | 新界面里的位置 |
|---|---|---|
| 首次 | 开权限、下载模型、记住快捷键、试说一句 | 首页的状态条 + 试一试 |
| 偶尔 | 找回刚才说的话（插入失败、想复制） | 首页的最近记录、历史页 |
| 偶尔 | 改整理程度、换麦克风、加专有名词 | 设置页、词典页 |
| 很少 | 语言、开机启动、提示音、日志 | 设置页下半部分 |

## 2. 旧界面的问题（截图见 `scripts/ui-snapshot.sh` 生成的 old/*.png）

1. 侧边栏两层：点“设置”或“历史记录”后整个侧边栏被替换，要靠返回箭头回去，用户会迷路。
2. 首页是统计看板（总口述时间、翻译字数、7 天趋势、分支、词汇），新用户全是 0 和空图；真正挡路的问题（“权限未开启”）缩在左下角。
3. 暴露了加速版用不到的功能：翻译、转写、笔记、会议、文件、应用增强、远程服务商、代理、浏览器 URL 授权、语音结束指令、5 组快捷键。
4. 模型页对 2 个模型给 6 个筛选标签、“评分 4.6”“使用位置”等内部信息；ASR/LLM 分页，用户不知道两者的关系。
5. 浮窗样式用 4 个数值滑块（透明度、圆角、边缘间距）配一张大预览图，占了通用页一半。
6. 词典页 6 个只有图标的按钮。
7. 关于页的“检查更新”“Beta 更新”在加速版里无效（Sparkle 已关闭）。

## 3. 设计原则

1. **一层导航**：侧边栏固定 4 项，永远不换。
2. **先说状态**：首页第一眼回答“现在能不能用；不能用就给一个按钮修好”。
3. **只放加速版的功能**：听写 + 整理。其他功能不删代码，只是不在新界面出现；需要时从“设置 › 高级 › 打开完整设置”进入旧界面。
4. **原生 macOS**：系统字体、SF Symbols、`Form(.grouped)`、系统强调色，自动适配深色模式。不自绘卡片阴影、不做渐变。
5. **每个控件写明它做什么**：图标按钮必须有文字或 tooltip；术语第一次出现给一句说明。

## 4. 信息架构

窗口 760×540，最小 680×480。左侧固定侧边栏（约 180pt），右侧内容区。

```
侧边栏                      内容区
┌──────────────┐
│ ◎ 首页        │  状态条 / 快捷键 / 试一试 / 最近记录
│ ◷ 历史        │  搜索 + 按天分组的列表
│ Aa 词典       │  添加词条 + 列表
│ ⚙ 设置        │  一个分组长页面
│              │
│ Voxt Fast 0.3 │  ← 底部：版本号；有阻塞问题时显示一个橙点
└──────────────┘
```

旧的导航目标（`SettingsTab` / `.voxtSettingsNavigate` 通知）按下表映射，菜单栏和其他代码不用改：

| 旧 tab | 新页面 |
|---|---|
| report | 首页 |
| history | 历史 |
| dictionary | 词典 |
| general, model, feature, permissions, hotkey, about, appEnhancement | 设置（滚动到对应分组） |

## 5. 页面需求

### 5.1 首页

从上到下：

1. **状态条**（一行，全宽）。按优先级只显示最重要的一个问题，后面跟“还有 N 项”：
   1. 缺麦克风权限 → 按钮“开启麦克风”
   2. 缺辅助功能权限 → 按钮“开启辅助功能”（说明：用来把文字插入其他应用）
   3. 当前语音模型未下载 → 按钮“下载（大小）”，下载中显示进度和取消
   4. 整理已开启但整理模型未下载 → 按钮“下载整理模型（大小）”和次要按钮“先关闭整理”
   5. 全部就绪 → 绿色“已就绪”，不显示按钮
2. **快捷键卡片**：大号按键图（如 `右 ⌘`）+ 一句用法（“按住说话，松开结束” / “按一下开始，再按一下结束”）+ 链接“更改”→ 设置页的快捷键。
3. **试一试**：一个多行文本框，占位文字“点这里，然后按住 右 ⌘ 说一句话”。它就是普通文本框，听写会把文字插进来，用来验证整条链路。
4. **最近记录**：最近 5 条听写（时间、文字两行截断、悬停出现“复制”）。空的时候显示一句“说的话会出现在这里”。底部链接“查看全部”→ 历史页。
5. ~~一行小字统计~~：已去掉。后端只能给出所有类型记录的合计，算不出“本周听写”的准确数字。

### 5.2 历史

- 顶部：搜索框；右侧“清空…”（二次确认）。
- 列表按天分组（今天、昨天、11 月 2 日）。每行：时间、文字（最多 3 行）、一行小字元信息：来源应用 · 语音时长 · 识别耗时 · 整理耗时（取 `focusedAppName`、`audioDurationSeconds`、`transcriptionProcessingDurationSeconds`、`llmDurationSeconds`，缺的项不显示）。
- 悬停出现“复制”“删除”。点一行展开全文（可选择复制）。
- 只显示听写记录（kind = normal）。分页加载，滚到底再取下一页。
- 不做“历史已关闭”的状态：运行时 `AppDelegate.historyEnabled` 固定返回 true，历史总是保存。

### 5.3 词典

- 一句说明：“添加人名、产品名和术语，识别时会优先写成这里的样子。”
- 添加行：输入框“词条”+ 可选“常被识别成”（替换词，逗号分隔）+ 按钮“添加”。回车提交。
- 列表：词条、替换词（灰色小字）、悬停出现“编辑”“删除”。搜索框在词条超过 20 条时出现。
- 底部开关：“自动学习新词”（`dictionaryAutoLearningEnabled`）。
- 分组、分类、一键导入、豆包词典同步不在新界面出现。

### 5.4 设置

一个 `Form(.grouped)` 长页面，分组标题可被导航定位（`ScrollViewReader` + id）。

**听写**
- 快捷键：录制控件（复用 `HotkeyRecorderView`），旁边“恢复默认”。改动写 `transcriptionHotkeyBindings` 并把 `hotkeyPreset` 设为 `custom`。
- 触发方式：分段控件“按住说话 / 按一下开关”（longPress / tap）。
- 识别语言：主语言选择；“其他语言”用现有的 `UserMainLanguageSelectionSheet`。
- 麦克风：下拉（“自动” + 设备列表），下面一个开关“戴蓝牙耳机时用内置麦克风”（默认开，对应 `VoxtFastUseBluetoothMicForDictation` 取反）＋一行说明：蓝牙耳机录音会切到低音质通话模式。
- 提示音：开关 + 音色下拉 + 试听按钮。
- 浮窗位置：分段控件“屏幕顶部 / 屏幕底部”。透明度、圆角、边距不在新界面出现。

**文字整理**
- 开关“说完后整理文字”，一行说明：用本地 Qwen3.5-4B 去掉口头禅、补标点，不离开这台电脑。
- 风格（单选列表，每项一句说明）：轻度整理（推荐）/ 精确 / 结构化 / 自定义。
- 选“自定义”时展开提示词编辑框和“恢复为轻度整理”。

**模型**
- 语音识别：两行单选
  - Qwen3-ASR 1.7B（推荐）：更准，约 2.0 GB
  - Qwen3-ASR 0.6B：更快、更省内存，约 0.7 GB
  - 每行右侧：未下载→“下载”；下载中→进度条 + 取消；已下载→“删除”（当前使用中的不能删）。
- 文字整理：Qwen3.5-4B 一行，同样的下载/进度/删除。
- 一行说明：模型保存在本机，下载一次后离线可用。
- 文中所有模型大小都从 `remoteSizeText(repo:)` 读取，不写死。

**权限**
- 麦克风、辅助功能两行：状态（已开启/未开启）+ 按钮（“开启”或“打开系统设置”）。窗口重新获得焦点时刷新状态。

**通用**
- 开机时启动、在 Dock 显示图标、界面语言、没有输入框时自动复制到剪贴板。

**历史与隐私**
- 保留时长（下拉，缩短时先确认，因为会立即删除更早的记录）、保存录音音频（开关）。没有“保存历史”开关，理由同 §5.2。

**高级**（默认折叠）
- 导出诊断日志、重新运行新手引导、打开完整设置（旧界面，单独窗口）。

**关于**（页面底部，不是分组）
- “Voxt Fast 0.3.0 · 基于 Voxt · GitHub”。不放检查更新。

## 6. 不在本期范围

- 录音浮窗（`RecordingOverlay*`）和菜单栏菜单：保持原样。
- 新手引导：本期保留旧引导，下一期按“权限 → 模型 → 试一试”三步重写。
- 翻译、转写、笔记、会议、文件、应用增强、远程服务商、代理的界面：只能从“打开完整设置”进入。

## 7. 实现约定

- 新代码放在 `Voxt/Voxt/MainWindow/`，只在 `VoxtFastProfile.isActive` 时使用；非加速版仍打开旧 `SettingsView`。
- 只读写现有的数据层（UserDefaults 键、`FeatureSettingsStore`、`MLXModelManager`、`CustomLLMModelManager`、`TranscriptionHistoryStore`、`DictionaryStore`、`MicrophonePreferenceManager`、`HotkeyPreference`），不改后端逻辑。接口清单见 §9。
- 所有用户可见文字走 `AppLocalization.localizedString("English key")`，并在 `en.lproj`、`zh-Hans.lproj`、`ja.lproj` 的 `Localizable.strings` 末尾各加一段，用 `/* MainWindow: <页面名> */` 注释分隔。
- 代码风格：小文件（单文件一般不超过 300 行），注释少而准，不留调试开关，不写 AI 腔的说明。
- 验证：`scripts/ui-snapshot.sh OUT [tabs] [light|dark]` 编译并把各页画成 PNG（tabs 用旧 tab 名：report,history,dictionary,general）。每个页面要在浅色和深色下都截图检查。

## 8. 验收标准

1. 编译通过，`ui-snapshot.sh` 四个页面浅色、深色都正常显示，没有截断、重叠、空白大块。
2. 首页状态条在“缺权限 / 模型未下载 / 全部就绪”三种状态下文字和按钮正确（可用临时改 defaults 或代码分支截图验证）。
3. 设置页每个控件改动后，对应 UserDefaults 键或 store 确实变化；关掉窗口重开，值保持。
4. 菜单栏“首页”“历史”“词典”“通用（⌘,）”都能打开新窗口对应页面。
5. 中文、英文界面下没有未翻译的英文 key 漏出（日文可以部分回退英文）。

## 9. 数据接口速查

（摘自代码，行号以 `ui-redesign` 分支为准）

- 主窗口：`MenuWindowCoordinator.openMainWindow(target:)`；导航通知 `.voxtSettingsNavigate`，userInfo 键 `tab`/`section`。
- 快捷键：`HotkeyPreference.loadTranscriptionBindings/saveTranscriptionBindings`，`HotkeyBinding{hotkey, behavior}`，`TriggerBehavior.tap/longPress`，`HotkeyPreference.displayString(for:distinguishModifierSides:)`，录制 `HotkeyRecorderView`。`HotkeyManager` 监听 UserDefaults 变化自动生效。
- 语音模型：`FeatureSettingsStore.update { $0.transcription.asrSelectionID = .mlx(repo) }`；`MLXModelManager.downloadModel(repo:)`、`cancelDownload(repo:)`、`deleteModel(repo:)`、`state(for:)`、`isModelDownloaded(repo:)`、`remoteSizeText(repo:)`；`stateByRepo` 不是 @Published，需要监听 `installationRevision` 或定时刷新。可选模型 `VoxtFastProfile.asrModelRepos`。
- 整理：`transcription.llmEnabled`；`FeatureSettingsStore.saveTranscriptionPrompt(_:presetID:)`；预设 `FeaturePromptPresetCatalog.presets(for: .enhancement)`（precise / light / structured），自定义 id `"custom"`；模型 `CustomLLMModelManager`（同样的 download/delete/state 接口），仓库 `VoxtFastProfile.llmModelRepo`。
- 语言：`userMainLanguageCodes`；`UserMainLanguageOption.storedSelection(from:)` / `storageValue(for:)`。
- 麦克风：`AudioInputDeviceManager.availableInputDevices()`；`MicrophonePreferenceManager.setFocusedDevice/setAutoSwitchEnabled`，改完 post `.voxtSelectedInputDeviceDidChange`；蓝牙键 `VoxtFastUseBluetoothMicForDictation`。
- 浮窗：`overlayPosition`（top/bottom），改完 post `.voxtOverlayAppearanceDidChange`。
- 权限：`SettingsPermissionGrantResolver.isGranted(.microphone/.accessibility)`；请求见 `PermissionsSettingsView.swift:308-339`；`PermissionGuidance.openSettings(for:)`。
- 历史：`TranscriptionHistoryStore.loadEntries(kind:query:limit:offset:completion:)`、`delete(id:)`、`clear(kind:)`、`updateRetentionPolicy()`；复制用 `HistoryCorrectionPresentation.correctedText(for:snapshots:)`。键 `historyEnabled`、`historyRetentionPeriod`、`historyAudioStorageEnabled`。
- 词典：`DictionaryStore.entries`、`createManualEntry(...)`、`updateEntry(...)`、`delete(id:)`；键 `dictionaryAutoLearningEnabled`。
- 通用：`launchAtLogin` + `AppBehaviorController.setLaunchAtLogin(_:)`；`showInDock` + `AppDelegate.shared?.synchronizeAppActivationPolicy()`；`interfaceLanguage` + `.voxtInterfaceLanguageDidChange`；`interactionSoundsEnabled`、`interactionSoundPreset`、`InteractionSoundPlayer().playPreview(preset:)`；`autoCopyWhenNoFocusedInput`。
- 引导：`AppDelegate.openOnboardingWindow(step:)`。

## 10. 实现后的补充约定（交叉审查后加入）

- 保存听写快捷键前，与翻译、改写、会议、笔记的快捷键比对；冲突时拒绝保存并说明被哪个功能占用。这些功能在新界面里看不到，但快捷键仍然有效。
- 快捷键录制在应用失去焦点、窗口失去焦点时结束，避免全局快捷键一直被屏蔽。
- 会丢数据的操作都先确认：删除单条历史或词条、用预设覆盖自定义提示词、缩短保留时长。
- 选择语音模型时同时更新听写、翻译、改写三处的 ASR 选择；“使用中”的模型不能删除。
- 截图：`scripts/ui-snapshot.sh` 在锁屏下也能用。页面内不要直接用 ScrollView/List/Form，滚动由 `PageContainer` 负责。
