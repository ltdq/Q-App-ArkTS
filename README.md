# Q&A · HarmonyOS（ArkTS / ArkUI）

Kotlin/Compose 参考版 Q&A 的 HarmonyOS 原生复刻。工程目标 API 26（HarmonyOS SDK 26.0.1.130、`modelVersion 6.0.0`、hvigor 6.26.22），模拟器 1280×2832 / 密度 3.5 / API 26 实测。

> 当前状态：**完整 UI 已落地并上机验证**。原生 ArkUI 实现 Miuix 组件层、学习/题库/收藏全流程、Edge-to-Edge、浅/深色、手机/平板响应式、MiuixNav 翻页转场与共享元素飞行层。核心模型（UUID/JSON/SQLite/状态层）沿用已完成的核心层，见 [API.md](./API.md)；核心自测 **36/36 通过**。生成式 token 来自 `design/miuix-tokens.json`（`miuix/MiuixTokens.ets`、`miuix_color.json`、`resources` 派生色），不要手改生成物。

## 功能总览

- **学习页**：顶栏（题库名、收藏/管理收藏、题目目录）、题干卡（topic/heading + Markdown/LaTeX 富文本）、选项卡（A/B/C/D 单选、错误选项红 X、正确项实心蓝圈、答后锁定）、讲解卡（`答案 X` / `答对了，答案是 X` / `你选了 X，答案是 Y` + 解析）、滚动后顶栏玻璃底 + 模糊。作答后自动展开讲解、「查看/收起讲解」切换；上一题/下一题/末题「从头浏览」、首题禁用。
- **富文本**：轻量 Markdown（段落、换行、`**加粗**`、`__加粗__`、行内代码背景、围栏代码块、`#` 标题、列表、`$...$` / `$$...$$` LaTeX）与常用 LaTeX 命令（`\frac`、`\times`、`\div`、`\pm`、`\le`、`\ge`、`\neq`、`\approx`、`\cdot`、`\sqrt`、`\text`、上下标 `^`/`_` 的 baselineOffset Span 渲染；未知组合回退纯文本）。题目/题干/解析可本地复制；600 条解析缓存。
- **题库页（手机）**：搜索框（清空按钮）、题库/收藏分段（胶囊指示块滑动）、题库列表（当前项蓝字 + 对勾、`N 题`）、收藏列表（`N 个题单`、题单图标）、题库/题单行点击切换并进入学习页、长按弹锚定菜单（重命名/导出/移除；当前题库与题单按规则禁用导出，移除为危险红）。
- **搜索**：输入即搜（防抖/序号丢弃过期结果），同时匹配题库/题单名称与题目（`topic/stem/options/analysis/单选题`）；`· 来源` 标题 + 题干预览（2 行）+ `detail` 匹配详情；每页 64 条、滚动到底继续加载；无结果分别提示「没找到相关题库或题目」「没找到相关收藏」；分组切换不清搜索，导入/创建/打开弹层前清空搜索。点击搜索结果直接打开该题并回到学习页。
- **书签 / 题单**：书签按钮打开锚定菜单——`已有题单`（可展开，列出题单并勾选当前题；点击项切换归属并关闭菜单）与 `新建题单`（名称预填/可改，创建后把当前题加入新题单）；勾选/取消后 `收藏本题` ↔ `管理收藏` 状态即时更新。
- **题目目录**：手机端底部弹层（拖动条、标题、关闭按钮、搜索、题目列表：topic + 题干；当前题 `当前` 标记并自动滚动居中）；搜索过滤 + 无结果提示「没找到相关题目」；点击当前题仅关闭；点击其他题关闭并跳题（定位保留答案）；重开清空搜索；打开时禁用底层滚动与翻页。
- **创建题单**：收藏页 `+`（`创建题单`）或空库路径——名称输入、题目搜索、全选/取消全选、`已选 N 题`、手动勾选、空匹配提示「没找到相关题目」；名称非空即可创建（允许 0 题）。空库/无学习会话时从收藏 `+` 走名称对话框 `新建题单`。
- **导入 / 导出**：`+`（`导入 JSON`）使用系统 `DocumentViewPicker`（不限制后缀，全部文档可选；首次可能需同意「安全访问文件管理」），选文件后预填文件名（去路径/去 `.json`/解码 URI）弹「导入题库」；留空自动命名；导入完成 toast `已将 N 道题导入「名称」` 并加载为当前题库。导出使用 `DocumentSaveOptions` 预置 `名称.json`，选定目录后 `fileIo` 写回；导出 JSON 语义等价（省略默认字段）。
- **重命名 / 移除**：重命名对话框预填当前名、空白禁用保存；移除确认对话框（`移除「X」？` + 共享题目保留说明）、取消不生效、确认后列表/收藏/学习状态按核心层规则（active fallback、级联清理）更新。
- **平板/横屏（≥740vp）**：左侧玻璃侧栏（26% 宽、240–312vp；折叠为 44vp 圆形按钮 + `打开题库`，顶栏标题随侧栏位置过渡；搜索框、题库/收藏两个可折叠分组、`+` 导入/创建、当前项高亮；长按菜单与手机一致）；正文居中（maxWidth 820）、顶栏标题随侧栏 inset 偏移；右下玻璃浮动工具栏（上一题 / 查看讲解 / 下一题）；题目目录居中弹层（宽 70% ≤680vp、高 97%）；创建题单弹层宽 ≤560vp。
- **Edge-to-Edge**：全屏内容绘制到状态栏/手势条区域，见下文。
- **系统深色模式**：全部颜色取自 `MiuixColors`（自动随系统深浅色切换），系统栏图标颜色与背景同步；截图验证浅/深色。
- **键盘避让**：`KeyboardAvoidMode.RESIZE`；对话框/搜索框在键盘上方；`搜索` 键提交、输入法候选可点。
- **重启恢复**：当前题库/题单、题目位置、作答、收藏/题单、搜索页签状态等由核心层持久化，杀进程重启后恢复。
- **返回键**：`onBackPress` 依次关闭 对话框 / 创建题单 / 目录 / 书签菜单 / 长按菜单，题库页返回学习页（手机）。

## 工程结构

```text
ArkTS/
├── AppScope/                                   # bundleName org.cy.qna、显示名 Q&A、应用图标
├── build-profile.json5、hvigorfile.ts、oh-package.json5、hvigor/
├── entry/src/main/
│   ├── module.json5                            # EntryAbility；orientation: auto_rotation；设备 phone,tablet
│   └── ets/
│       ├── entryability/EntryAbility.ets       # 全屏窗口、透明系统栏、深浅色内容色同步、模型释放
│       ├── model/ data/ state/                 # 核心层（UUID/JSON/校验/SQLite 语义/StudyModel）
│       ├── util/
│       │   ├── Geometry.ets                    # RectVp / lengthToVp / localRect
│       │   └── RichTextParser.ets              # Markdown+LaTeX 轻量解析、上下标、纯文本预览
│       ├── miuix/                              # 原生 Miuix 组件层（见下）
│       │   ├── MiuixTokens.ets                 # 生成物：颜色/字体/形状/尺寸/间距/玻璃/动效/App/Nav token
│       │   ├── MiuixTheme.ets                  # token 再导出、弹簧曲线、阴影/玻璃描边/按压填充、clamp/lerp
│       │   ├── MiuixIcons.ets                  # 18 个单色 SVG 图标资源枚举 + MiuixIcon
│       │   ├── MiuixBasic.ets                  # Card/PressCard/IconButton/ButtonRole/DialogButton/Radio/Checkbox/Divider/FloatingToolbar/ActionCapsule
│       │   ├── MiuixTextField.ets              # MiuixTextField / MiuixSearchField
│       │   ├── MiuixSegmentedTabs.ets          # 胶囊分段控件（阴影层与裁切轨道分层）
│       │   ├── MiuixNavigationBar.ets          # 底部双项导航
│       │   ├── MiuixOverlay.ets                # Dialog/Sheet/Popup/MenuItem/DialogButtons
│       │   ├── MiuixSidePanel.ets              # 平板侧栏（44 圆形折叠 ↔ 完整面板）
│       │   └── MiuixNav.ets                    # MiuixDefault 转场语义 + 弹簧曲线（使用 MiuixNavTokens）
│       ├── components/
│       │   ├── RichText.ets                    # RichTextView（Span 富文本渲染）
│       │   ├── OptionRow.ets                   # 选项卡行（单选圈 / 红 X / 语义）
│       │   ├── LessonPage.ets                  # 学习页 + LessonGhost（MiuixNav 快照层）
│       │   ├── LessonActions.ets、PhoneBar.ets # 学习操作 / 手机底部栏（导航胶囊 + 操作胶囊 morph）
│       │   ├── LibraryRows.ets、LibraryList.ets、LibraryPage.ets、Sidebar.ets
│       │   ├── DirectorySheet.ets              # 题目目录弹层
│       │   ├── Dialogs.ets                     # 重命名/移除/导入/新建空题单
│       │   ├── CreateListSheet.ets             # 创建题单（选题）弹层
│       │   └── Menus.ets                       # 长按菜单 / 书签菜单
│       └── pages/Index.ets                     # 页面状态机：响应式、搜索、弹层、共享元素飞行层、手机 pager
│   └── resources/                              # 字符串、颜色（含 dark）、18 个 SVG 图标、启动图、分层图标
├── scripts/test-core.mjs                       # 核心自测（tsc + node:sqlite 执行真实核心代码）
├── test/                                       # 核心测试、SQLite 适配 shim、fixture
├── docs/fixtures/                              # smoke.json（5 题）、sample.json（173 题）
├── API.md                                      # 核心层 API 与交互约定
└── README.md
```

## 原生 Miuix 层与 token 使用

所有业务视图只通过 `MiuixColors / MiuixTypography / MiuixShape / MiuixSizes / MiuixSpacing / MiuixGlass / MiuixSprings / MiuixDurations / MiuixAppTokens / MiuixNavTokens`（`miuix/MiuixTokens.ets`，生成物）取色/字号/圆角/间距/动效；`miuix/MiuixTheme.ets` 提供：

- `miuixCurve(spring)`：统一把 `MiuixSpring` 转为 `curves.springMotion(response, damping)`；
- `miuixShadow(MiuixShadow)`：按 `shadow*Color/Alpha/Offset/Radius` token 组装阴影；
- `miuixGlassStroke()` / `miuixGlassHighlight()` / `miuixPressFill()`：对应 `glass.strokeColor` / `glass.highlight*` / `pressFill`（含深浅色）；
- `clampNumber / lerpNumber`、`MIUIX_TRANSPARENT`。

组件要点：

- 卡片用 `MiuixCard`（`surfaceContainer`、`corner` 圆角、玻璃高光描边、`shadow low`）；可点/长按行用 `MiuixPressCard`（按压 `pressFill`、`LongPressGesture` 450ms 防误触、`onMeasure` 上报窗口矩形供共享元素使用）。
- 玻璃按钮/工具栏/底栏/侧栏/弹层使用 `MiuixColors.barFill` / `sheetFill` / `glassStroke` / `glassHighlight` + `backdropBlur`；分段控件阴影层与裁切轨道分离，指示胶囊无脏灰内阴影；创建题单勾选框未选态用 `outline` 保证对比度。
- 图标均为 `resources/base/media/ic_*.svg` 单色，跟随 `MiuixColors.onSurface/primary/onPrimary` 等变化。
- 组件命名规避 ArkUI 内置属性冲突（如 `iconSize / buttonSize / isEnabled / diameter / bgColor / bottomInset`）；自定义组件外部不链式加属性（需要 id/尺寸时由 props 或原生容器包装）。
- 业务视图无硬编码色值/字号（`EntryAbility.ets` 仅保留透明系统栏与黑/白系统栏内容色）；剩余数字均为布局常数（拖拽条尺寸、预览行高、飞行起点补偿等）。

## MiuixNav 翻页与共享元素（ArkTS 可实现）

用户关心的两个动效均用**原生 ArkUI + 自研 Miuix 层**实现，没有引入第三方依赖；ArkTS 完全能实现，实测见下方证据。

### 1) MiuixNav（`miuix/MiuixNav.ets`）

参数来自 canonical token `MiuixNavTokens`（`programmaticDuration=500`、`springResponse=0.8`、`springDamping=0.95`、`enterWidthRatio=1.0`、`coveredParallaxRatio=0.25`、`coveredAlphaFalloff=0.1`、`expansionInitialScale/CornerRadius`、`opaqueDepth`，由上游 `NavTransitions.kt / NavMotion.kt / NavDriver.kt` 语义整理）：

- `MiuixNavDefault.topX / coveredX / coveredOpacity` 实现 **MiuixDefault** 语义：Push 时新页（Top 层）从尾侧按整宽滑入，旧页（Covered 层）向相反方向视差 `0.25 × 宽度 × progress`、透明度 `1 - 0.1 × progress`；Pop 反向（当前页整宽向尾侧滑出，上一页从反方向 1/4 处视差回到原位并恢复透明度）。
- 曲线使用 `curves.springMotion(0.8, 0.95)`（`miuixNavCurve()`），程序化时长字段与 token 一致地传入 `AnimateParam.duration`（ArkUI 文档：springMotion 下 duration 不生效，实际由弹簧响应/阻尼决定，落位约 0.6–0.7s）。
- **学习页切题**（上一题/下一题/从头浏览/目录跳题/搜索结果跳题）：`LessonPage` 把内容层与旧页快照层 `LessonGhost` 叠放。旧页快照按旧题/旧答案静态渲染同款卡片（不滚动、不响应触摸），Push 时旧题左移 1/4 并淡出、新题整宽从右滑入；Pop 时旧题右滑出、新题从左 1/4 视差入场。返回/前进方向由题目位置（含末题→首题回绕、跨库）决定。同一个题内的查看/收起讲解与作答反馈仍用原有淡入/展开动画。
- **手机学习页 ↔ 题库页**：把原来 `Swiper` 换成自绘 pager（`phoneWorkspace` 内两个整宽层 + `PanGesture`）。题库页始终为 Top 层、学习页为 Covered 层，按同一个 progress 映射：题库页 `x = W × (1 − q)`，学习页 `x = −0.25 × W × q`、透明度 `1 − 0.1 × q`。手势左滑/右滑跟手更新 `q`，松手按速度/阈值用弹簧落到目标；底部导航选中与操作胶囊随阈值切换；`overlayOpen()` 时禁用跟手（弹层覆盖拦截）。程序化切页（点底部导航、选库/打开搜索结果、返回键）走同一 MiuixNav 曲线。
- 旧 `Swiper` 及 44vp 小滑入动画已移除。

### 2) 共享元素飞行层（`Index.ets` 的 `flightOverlay`）

`geometryTransition` 在“学习/题库双页同时挂载、且不是同一节点的可见性切换”场景下无法可靠绑定（两个页面同时存在、行与标题是不同组件），因此采用**自绘共享层**：

- 源行/目标元素通过 `onMeasure`（或布局公式）拿到窗口矩形；在根 Stack 最上层渲染克隆 Text（`sharedFlightTitle` / `sharedFlightStem`），用与页面相同的 `miuixNavCurve()` 在同一 `animateTo` 中动画 `position.x / position.y / scale`（`scale` 以左上角为原点）。
- 飞行期间隐藏源与目标真实元素：`hideBankId` → 行名称、`hideHitId` → 搜索结果题干预览、`hideLessonTitle` / `hideLessonStem` → 学习页标题 / 题干；完成后 `onFinish` 清除隐藏状态与克隆层。若选库/打开失败或新操作打断则 `abortFlight` 回滚（`flightSeq` 序号保护）。
- **题库/题单名称 → 学习页顶栏标题**：源为行名称位置（16pt），目标为顶栏标题（20pt，`titleLine` 行高，缩放系数 `16/20`），落位后与真实标题重合。选择当前题库、切换其他题库、题单均走该路径。
- **搜索结果题干 → 学习页题干**：源为结果行题干预览位置（16pt），目标为题干区（22pt 题干样式、最大宽度 820 居中），缩放 `16/22`，全文一次性参与飞行；落位后真实题干显示。
- 为了让共享飞行与页面转场对齐：选库/打开搜索结果时，先置 `suppressLessonNav=true` 并隐藏源/目标，再让核心层操作在下一轮事件循环（~50ms，保证 props 已传到 `LessonPage`）执行；成功后同时启动页面 MiuixNav 与飞行层（同一弹簧曲线），并抑制 `LessonPage` 再叠加一次内部切题转场。
- 与 Compose `SharedTransitionLayout + Modifier.shared` 的差异：克隆元素是文本层（按目标字号缩放），不是完整布局 bounds-morph；题干克隆在飞行初段可能短暂覆盖卡片区域；快照层为静态顶部快照（不保留滚动偏移/交互态）；渐进尺寸/圆角变形未做。目录当前卡片的 morph 未实现（目录仍用 Sheet 滑入/滑出 + 关闭后学习页 MiuixNav），列为已知差异。

### 验证帧（真实模拟器）

- 学习页切题 Push / Pop 中段帧：`/tmp/navmid_0.12.jpg`、`/tmp/navmid_0.28.jpg`、`/tmp/popmid_0.10.jpg`、`/tmp/popmid_0.26.jpg`；深色 Push 中段帧：`/tmp/final_dark_nav_mid.jpg`。
- 手机 学习→题库 / 题库→学习 页面 MiuixNav 中段帧：`/tmp/page_tolib_0.10.jpg`、`/tmp/page_tolib_26b.jpg`、`/tmp/bankflight_0.12.jpg`、`/tmp/bankflight_0.28.jpg`。
- 题库名共享飞行中段帧：`/tmp/bankflight2_042.jpg`（我的题库）、`/tmp/bankflight3_042.jpg`（sample）、`/tmp/bankflight_sample.jpg`（修正抑制后单层滑入）。
- 搜索结果题干共享飞行中段帧：`/tmp/hitflight2_030.jpg`。
- 目录跳题（带键盘搜索 + 关闭目录 + Pop 转场）：`/tmp/dirjump_025.jpg`。
- 宽屏（≤用户可视）Push 中段帧：`/tmp/wide_next_mid.jpg`；宽屏折叠为 44 圆形：`/tmp/final_wide_collapsed.png`。
- 静态终态：`/tmp/swipe_left_lib.png`（浅色题库）、`/tmp/final_wide_study.png`（横屏浅色）、`/tmp/final_dark_study.png`、`/tmp/final_dark_library.png`、`/tmp/final_dark_wide2.png`、`/tmp/final_sanity_light.png`。

说明：首版 `Swiper` 切题/切页帧与共享飞行对齐问题已修复（见上文“抑制内部转场”）；`/tmp/page_tolib_*.jpg`、`/tmp/bankflight_*.jpg` 为中间帧记录，其中旧帧存在双层滑动问题，最终构建以 `final_*` 与深色/宽屏验证为准。

## Edge-to-Edge 与安全区

- `EntryAbility.onWindowStageCreate`：`windowStage.getMainWindowSync()` → `setWindowLayoutFullScreen(true)`，系统栏 `statusBarColor/navigationBarColor = '#00000000'`（透明），并依据系统颜色模式设置 `statusBarContentColor/navigationBarContentColor`（深色模式白字、浅色黑字）；`onConfigurationUpdate` 重新应用；`onDestroy` 调用 `releaseStudyModel()`。`module.json5` 增加 `orientation: auto_rotation`。
- `Index` 初始化 `initSafeAreas(context)`：`window.getLastWindow` + `win.on('avoidAreaChange')`，读取 `TYPE_SYSTEM / TYPE_CUTOUT / TYPE_NAVIGATION_INDICATOR` 的 top/bottom/left/right，取最大并除以 `display.getDefaultDisplaySync().densityPixels` 存为 `@State safeTop/safeBottom/safeLeft/safeRight`；`onRootAreaChange` 时再次刷新，`aboutToDisappear` 解绑。实测竖屏 `safeTop≈38.86vp、safeBottom≈28vp`，横屏 `safeLeft≈24vp、safeBottom≈28vp、safeTop=0`。
- 各层通过 props 使用安全区：`LessonPage`（顶栏 padding/top 高度、滚动内容 top/bottom、宽屏左侧 inset + 标题偏移）、`LibraryPage`（整页左右/顶部 padding、列表底部留白）、`PhoneBar`（左右/底部 padding，宽度按 `winW-safeLeft-safeRight`）、`DirectorySheet/CreateListSheet`（底部 inset）、`Sidebar`（`safeLeft+12, safeTop+8` 定位）、工具栏（右/下 padding）、`MiuixPopup`（insetTop/Bottom/Left/Right 参与翻转与 clamp）。
- 效果：根 Stack `/tmp/edge_empty3.png`（早期空库）、`/tmp/final_wide_study.png`、`/tmp/final_dark_study.png` 等可见页面背景铺满状态栏与手势条区域，底部白条消失，系统栏内容色随深浅色切换。

## 构建与安装

```bash
cd /home/cy/Project/Q-App-Dev/ArkTS
source /home/cy/OHOS/env.sh
ohpm install --all
hvigorw --mode module -p product=default -p module=entry@default -p buildMode=debug assembleHap --no-daemon
```

产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`（约 1.6 MB，未签名）。最终构建仅剩 `Will skip sign 'hos_hap'` 提示，**无 ArkTS 警告/错误**（`readUri/writeUri` 的 `fileIo` 调用已加 catch 规范化；`ping` 等历史警告已不存在）。`build/`、`.hvigor/`、`oh_modules/`、`.test-build/` 已加入 `.gitignore`。

模拟器/真机安装与运行（本机模拟器 `127.0.0.1:5555`，API 26，1280×2832）：

```bash
hdc -t 127.0.0.1:5555 install -r entry/build/default/outputs/default/entry-default-unsigned.hap
hdc -t 127.0.0.1:5555 shell aa start -a EntryAbility -b org.cy.qna
# 旋转（CLT emulator）：
cd /home/cy/OHOS/harmonyos/command-line-tools/emulator
./Emulator -instance qapp -rotation left    # 横屏
./Emulator -instance qapp -rotation right   # 竖屏
# 截图：hdc -t 127.0.0.1:5555 shell snapshot_display -f /data/local/tmp/x.jpeg + file recv
```

> 真机/模拟器测试均在本地设备进行；HAP 未签名，真机需自行配置签名。

## 核心自测

```bash
source /home/cy/OHOS/env.sh
node scripts/test-core.mjs
```

最终结果：**36/36 通过**（~0.2s）。脚本把与 `@kit` 无关的 `.ets` 复制为 `.ts`，用 SDK 自带 tsc 严格编译，并以 Node 24 `node:sqlite` 直接执行真实 `Library/StudyModel`，覆盖 UUID v7、严格 JSON/§4 文案/173 题往返、heading/matches/matchDetail、导入命名/重名/失败不改数据、题单共享题目与 listIds、toggleList、active fallback 与级联清理、搜索分页 64/来源优先级、状态层加载/订阅/toast/串行/跨库打开/重启恢复/不可变快照。详见 `scripts/test-core.mjs`。

## 设备验证记录（API 26 模拟器，最终构建 16:31 及 16:14 构建）

> 验证图片/帧保存在开发机 `/tmp`，下表/下文中的 `/tmp/...` 为本轮测试的临时记录；代表性终态截图与转场验证帧已归档到 [`docs/captures/`](./docs/captures)：`final-study.png`、`final-library.png`、`shared-element-flight.png`、`question-turn-transition.png`、`dark-study.jpg`、`dark-library.jpg`、`wide-light.jpg`、`wide-dark.jpg`、`wide-collapsed.jpg`。

- 安装/启动、重启恢复（活动题库 sample·存储器连接、我的题库、题单、答案）、空库页面（早期构建 `/tmp/edge_empty3.png`）。
- 文件选择器导入 `smoke.json`（5 题）与 `sample.json`（173 题）：浏览器路径进入 Download、选择文件、预填名去 `.json`、导入 toast、自动切换为当前题库；选库时停在题库页并刷新列表（`当前题库 sample` + `173 题`）。
- 导出：长按题库行 → `导出题库` → 系统保存面板预置 `我的题库.json` → 选择 Download → 确认，文件写入设备 `Download/我的题库.json`（2395 B）；回传解析与 `smoke.json` 语义一致（type/stem/options/answer/analysis 逐项相等）。导出后系统面板与 app 状态正常。
- 搜索：`存储器`/`CPU` 命中（`topic · sample` + 题干 + 详情）；`zzzz` 分别提示「没找到相关题库或题目」「没找到相关收藏」；分组切换保持查询；`sample` 仅题库名命中；清空按钮恢复全部；`单选题` 共 178 条结果分 3 页（64/64/50）滚动到底连续加载，验证第 59、123、172 条题干均出现（`/tmp/lib_search_end.png`）。
- 学习页：答错（A 红 X、正确项 C 实心蓝圈、讲解 `你选了 A，答案是 C`）、收起/查看讲解、答对（`答对了，答案是 A`）、下一题/上一题/末题 `从头浏览`/首题禁用；q4 LaTeX `15/2`、`2¹⁰−1`、`0.1111₂` 渲染（`/tmp/q4.png`）；答题后警告与讲解渲染、富文本行内代码/上标/下标/代码块正常。
- 书签/题单：新建题单（输入「重点回顾」→ 创建）后书签变 `管理收藏`，菜单内 `已有题单` 展开显示 `重点回顾` 勾选（`/tmp/f_bookmark_expanded.png`）；点击列表项取消归属并关闭菜单（书签回 `收藏本题`），再勾选恢复。复习题集（2 题）创建与选中切库/切题正确。
- 收藏页移除：长按题单 → 移除 → 确认对话框（`移除「重点回顾」？` + 说明），取消保留、确认后 `0 个题单` 且无占位提示；题库仍保留（`/tmp/lib_remove_dialog.png`、`/tmp/lib_favs_empty.png`）。
- 创建题单弹层：输入名称、搜索 `运算`（命中 1）、全选→`已选 1 题`/`取消全选`、清空搜索后全选→`已选 5 题`、取消全选→`0 题`、逐项勾选 2 题→创建（`12 题`/名称正确、未自动切换当前题库）（`/tmp/create_sheet1.png`、`/tmp/create_sheet_selected.png`、`/tmp/lib_after_createlist.png`）。
- 目录：打开居中当前题、「当前」标记、搜索 `运算`/`CPU` 过滤、清空恢复、重开搜索为空、点击其他题跳转（学习页更新）、点击当前题仅关闭且保留答案、打开时底层题目内容无手势/滚动干扰（键盘下 sheet 随 winH 收缩：`/tmp/dir_search.png`、`/tmp/after_dirjump.png`、`/tmp/dirjump_025.jpg`）。
- 共享元素：题库行名称飞入顶栏（同一题库/切换题库/题单）、搜索结果题干飞入题干区（末态 q0/q1 文字与选项一致，修复了 `RichTextView` ForEach key 只含长度导致同构题干不刷新的问题）；飞行期间源/目标隐藏，结束后标题/题干正确显示。
- MiuixNav：切题 Push/Pop 中段帧可见旧页左/右移动与 1/4 视差、新页整宽滑入/滑出（浅色与深色）；手机 学习↔题库 点按与左右滑动（左滑进题库、右滑回学习、小拖自动回弹、阈值切换底栏）；弹层打开时 pager 不触发（覆盖层拦截）。
- 平板/横屏：侧栏展开/折叠（44×44 圆形 + `打开题库`，标题左移至 88vp 留 8vp 间距，正文居中）、分组折叠/展开、侧栏搜索与无结果提示、侧栏选库（切到我的题库后标题/题目/答案状态正确）、长按菜单/重命名/导出（宽屏排版正常）、目录 70% 宽居中、创建题单 ≤560 宽、浮动工具栏查看讲解/下一题、宽屏 MiuixNav 切题（`/tmp/wide_directory.png`、`/tmp/wide_create_sheet.png`、`/tmp/final_wide_collapsed.png`、`/tmp/wide_next_mid.jpg`）。
- 系统深色：通过 Settings 切换「深色模式 → 全天开启」，全屏黑底、深色玻璃侧栏/卡片、系统栏白字（`/tmp/final_dark_wide2.png`、`/tmp/final_dark_study.png`、`/tmp/final_dark_library.png`）；浅色恢复后 `final_sanity_light.png`。

## 已知限制 / 未覆盖项

- **目录当前卡 bounds-morph 未实现**：目录打开/关闭使用 Sheet 滑入滑出，关闭后跳题使用 MiuixNav；未做当前题卡片从目录行到学习页题干的 morph（参考实现的 `Expansion` 语义未移植）。
- **共享层为近似实现**：克隆为文本层缩放而非完整布局 bounds-morph（题干克隆初段可能覆盖卡片）；快照层只截取顶部视图、不保留原滚动位置/作答交互；未使用 `geometryTransition`（双页常驻无法可靠绑定）；一次性完成，不支持中途反向打断（新操作会取消旧飞行并回滚，属简化处理）。
- **MiuixNav**：仅对齐 `MiuixDefault` 的进入/退出/视差/透明度语义；上游的连续手势栈、预测性返回（back stack runtime）、多级页面卡片堆叠未移植；程序化时长因 ArkUI spring 曲线不生效而由 `springResponse/springDamping` 决定（约 0.6–0.7s），`programmaticDuration` 仅按 token 传入。
- 空库路径：`NewListEmpty` 对话框和移除全部题库/题单后的空态在当前最终构建未重新逐项走查（早期构建已验证空库默认题库页与空题单创建流程；逻辑仍走核心层）。
- `onBackPress` 仅实现并检查了基础返回（键盘由系统先收起）；对话框/菜单逐级关闭与系统返回手势的组合未在最终构建逐项验证。
- 键盘：只在已配置的中文输入法下验证（首次需同意权限/完成向导）；英文输入、候选词提交未系统覆盖。
- 系统文件选择器/保存面板为系统 UI，路径与首次授权提示依赖设备状态；未做文件名冲突覆盖策略测试。
- 仅提供未签名 HAP；未配置签名/上架；未在真机（仅模拟器 API 26）验证；多窗口、分屏、折叠屏形态未测；极端长题干/大题库滚动性能未压测。
- 核心层既有说明：UUID v7 随机位为 `Math.random()`；JSON 校验严格拒绝重复键/BOM；数据库 schema 仅 v1 `CREATE TABLE IF NOT EXISTS`；搜索分页在内存过滤（数万题规模需索引）。

## 数据与实现说明

- 持久化：`@kit.ArkData` `relationalStore`，库名 `library.db`（`StoreConfig.securityLevel = S1`），操作使用事务；表 `banks/questions/options/bank_questions` + 索引；级联清理与 active fallback 在事务内显式完成，不依赖外键开关。
- UUID：规范小写 36 字符 TEXT 存库（与 16 字节 BLOB 字节序等价，可 `ORDER BY`）；v7 同毫秒单调序列、必要时借位时间戳。
- 搜索：不依赖 FTS5；`questions.rowid` 作创建顺序与分页游标（每页 64），按 `topic/stem/options/analysis` 与 `"单选题"` 标签匹配；来源按 `is_list, bank id` 最小。
- 状态层：`AppState` 不可变快照 + 订阅；操作串行排队；toast 通道；`getStudyModel(context)` 单例，`releaseStudyModel()` 挂 `EntryAbility.onDestroy`。UI 入口 `Index.ets` 通过 `getStudyModel` 订阅；文件选择/读写（`@kit.CoreFileKit` picker/fileIo）与 toast（`getPromptAction().showToast`）由 UI 层接入，失败 fallback 由核心层给出。详见 [API.md](./API.md)。
