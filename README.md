# Q&A · HarmonyOS（ArkTS / ArkUI）

Kotlin/Compose 参考版 Q&A 的 HarmonyOS 原生复刻。工程目标 API 26（HarmonyOS SDK 26.0.1.130、`modelVersion 6.0.0`、hvigor 6.26.22），模拟器 1280×2832 / 密度 3.5 / API 26 实测。

> 当前状态：**完整 UI 已落地并上机验证**。原生 ArkUI 实现 Miuix 组件层、学习/题库/收藏全流程、Edge-to-Edge、浅/深色、手机/平板响应式、与 Kotlin 对齐的平行翻页（无覆盖/视差/淡出）与单克隆共享元素飞行层。核心模型（UUID/JSON/SQLite/状态层）沿用已完成的核心层，见 [API.md](./API.md)；核心自测 **36/36 通过**。生成式 token 来自 `design/miuix-tokens.json`（`miuix/MiuixTokens.ets`、`miuix_color.json`、`resources` 派生色），不要手改生成物。

## 纯 ArkTS 自绘 Miuix（开发中，实验入口）

> 目标与架构见 [docs/miuix-canvas.md](./docs/miuix-canvas.md)。当前旧 `miuix/`（ArkUI 组件 + 系统材质）仍是 Q-App 默认实现，新引擎在独立实验入口验证，不改变 `EntryAbility`。

- 新目录 `entry/src/main/ets/miuix/canvas/`：`MiuixCanvasCore`（离屏场景渲染 + 像素回读 + 像素缓存）、`MiuixScene`（MiuixScaffold 槽位脚手架）、`MiuixNodes`（Column/Row/Text/Spacer/Draw/Stack 声明式布局与命中，`MiuixInputArea` 输入区域），Renderer `pointerDown/Move/Up` 指针会话、`MiuixGlassSheet`（手绘玻璃 BottomSheet，header/content 节点化）、`MiuixBlur`（纯 ArkTS 可分离盒式模糊/渐进模糊/alpha 淡出）、`MiuixDraw`、`MiuixCanvasHost`（触摸派发/重绘）；`MiuixGlyphs` + `MiuixComponents`（Surface/Card/Icon/IconButton/Divider/Radio/Checkbox/Button/TextButton/TextField/SearchField/TopAppBar/SegmentedTabs 自绘组件）、`MiuixDialog`（手绘模糊底 + 像素缓存的自绘对话框与 DialogButtons）、`MiuixMenu`（浮层玻璃菜单）、`MiuixScroll`（通用纵向滚动容器）、`MiuixGlassBox`（可复用手绘玻璃容器）、`MiuixGlassMaterial`（上游 Miuix Glass 色层配方 + 边缘光）、`MiuixGlassShadow`（Float/Regular 手绘阴影）、`MiuixBars`（导航胶囊/操作胶囊/浮动工具栏/自定位手机底栏）、`MiuixGlassWidgets`（圆形玻璃图标按钮、玻璃分段标签）；生成器新增 light/dark `MiuixCanvasColors.ets`。
- 实验入口一 `pages/MiuixLab.ets` + `MiuixLabAbility`：接入真实 `StudyModel`：展示真实题目/选项/解析，支持作答、正确/错误高亮、查看/收起讲解、上一题/下一题，底部学习操作胶囊与 `MiuixScroll` 内容滚动；目录 BottomSheet 使用真实题目列表（173 题窗口化构建）、搜索与点选聚焦；点击 Sheet 关闭按钮/遮罩关闭、点击顶栏目录图标打开；**不调用系统 blur/材质/滤镜 API**，也不使用 Canvas `.filter`。当前题干与解析为 `richPlainText` 纯文本样式（Markdown/LaTeX 富文本样式与顶栏书签尚未迁移）。
- 统一实验入口 `pages/MiuixApp.ets` + `MiuixAppAbility`：一个 Canvas 内合并真实学习页与真实题库/收藏页，底部玻璃手机栏“学习/题库”即时切换，题库页顶部标签、长按管理、加号导入/新建入口与学习页作答/解析/目录均可直接使用；题库行点击切回学习页，系统返回键按（Sheet/菜单/对话框 → 学习页）逐级处理。切页保留学习作答状态，暂无平行 pager 动画。
- 题库搜索：输入查询调用真实 `model.search`（140ms 防抖），题干预览/匹配详情命中行窗口化构建并支持加载更多；点击命中在统一入口跳回学习页对应题目。
- 启动：构建安装后 `hdc -t 127.0.0.1:5555 shell aa start -a MiuixAppAbility -b org.cy.qna`（统一入口）；`aa start -a MiuixLabAbility -b org.cy.qna`（学习页）；`aa start -a MiuixLibraryLabAbility -b org.cy.qna`（题库/收藏页）。实验页设置 `KeyboardAvoidMode.RESIZE`，键盘弹出时画布与底栏随视口压缩。
- 已知：AGSL 级别自定义 shader 在 API 26 的纯 ArkTS 2D 中不存在（`ShaderEffect` 仅固定渐变/图像/合成；自定义片元 shader 需 XComponent + 原生 GLES，非纯 ArkTS；ArkGraphics3D 自定义 GLSL 只用于 3D）。模拟器实测：首次打开≈375ms（生成缓存）；关闭直写≈3ms；缓存命中重开直写≈10ms（离屏旧路径≈80ms）；输入期间每键重绘≈2–4ms；拖动滚动热帧≈11–15ms，松手重算 Header 渐进带一次≈150–165ms。组件层已有 Surface/Card/IconButton/SearchField/TextField/Button/TextButton/Dialog/Scroll/Menu/NavigationBar/ActionCapsule/PhoneBar/GlassBox 等自绘组件，题库/收藏实验页已接真实 `StudyModel`（题库/题单列表、当前项、重命名/移除、导入文件选择器、新建空题单）；按钮/对话框/输入框/长按菜单/底部玻璃栏已实机验证，Checkbox 仍仅通过编译；自绘玻璃对话框缓存命中后直写≈6–11ms，首次打开≈72–102ms；菜单首次≈36–44ms；底部玻璃手机栏首次约≈60ms，滚动后重建≈34–38ms，输入期直写≈1–2ms/键。统一入口 `MiuixAppAbility` 已合并真实学习页与题库/收藏页，题库搜索已接真实 model.search 命中/分页入口；玻璃表面已按上游 miuix-glass 复刻材质色层、scrim 采样顺序、边缘光与 Float/Regular 阴影；新增圆形玻璃图标按钮、玻璃分段标签、tonal 选中指示器与 GlassDialogButton 风格对话框按钮（AGSL 折射/方向光、NoiseCoefficient、squircle、动态取色 tint 未复刻）。尚未完成：新建题单选题目流程、导入结果实机、书签、富文本、GlassTopAppBar 滚动渐进顶栏、GlassTextField/GlassCard 的完整 Glass 化、侧栏/宽屏、平行翻页；按压动效/光标选区/无障碍、通用 Scroll 惯性、实时增量模糊与预热仍在进行。默认 `EntryAbility` 仍为旧实现。
- 实验截图归档工作区 `captures/arkts/latest/`（`miuix-canvas-lab-*.jpeg`、`miuix-canvas-library-*.jpeg`、`miuix-canvas-menu.jpeg`、`miuix-canvas-phonebar*.jpeg`、`miuix-canvas-library-real-*.jpeg`、`miuix-canvas-study-*.jpeg`、`miuix-app-*.jpeg`、`miuix-glass-*.jpeg`、`miuix-glass-iconbutton.jpeg`、`miuix-glass-tabs.jpeg`、`miuix-glass-dialog-buttons.jpeg`、`miuix-canvas-library-search-hits.jpeg`）。

## 功能总览

- **学习页**：顶栏（题库名、收藏/管理收藏、题目目录）、题干卡（topic/heading + Markdown/LaTeX 富文本）、选项卡（A/B/C/D 单选、错误选项红 X、正确项实心蓝圈、答后锁定）、讲解卡（`答案 X` / `答对了，答案是 X` / `你选了 X，答案是 Y` + 解析）、滚动后顶栏玻璃底 + 模糊。作答后自动展开讲解、「查看/收起讲解」切换；上一题/下一题/末题「从头浏览」、首题禁用。
- **富文本**：轻量 Markdown（段落、换行、`**加粗**`、`__加粗__`、行内代码背景、围栏代码块、`#` 标题、列表、`$...$` / `$$...$$` LaTeX）与常用 LaTeX 命令（`\frac`、`\times`、`\div`、`\pm`、`\le`、`\ge`、`\neq`、`\approx`、`\cdot`、`\sqrt`、`\text`、上下标 `^`/`_` 的 baselineOffset Span 渲染；未知组合回退纯文本）。题目/题干/解析可本地复制；600 条解析缓存。
- **题库页（手机）**：搜索框（清空按钮）、题库/收藏分段（胶囊指示块滑动）、题库列表（当前项蓝字 + 对勾、`N 题`）、收藏列表（`N 个题单`、题单图标）、题库/题单行点击切换并进入学习页、长按弹锚定菜单（重命名/导出/移除；当前题库与题单按规则禁用导出，移除为危险红）。
- **搜索**：输入即搜（防抖/序号丢弃过期结果），同时匹配题库/题单名称与题目（`topic/stem/options/analysis/单选题`）；`· 来源` 标题 + 题干预览（2 行）+ `detail` 匹配详情；每页 64 条、滚动到底继续加载；无结果分别提示「没找到相关题库或题目」「没找到相关收藏」；分组切换不清搜索，导入/创建/打开弹层前清空搜索。点击搜索结果直接打开该题并回到学习页。
- **书签 / 题单**：书签按钮打开锚定菜单——`已有题单`（可展开，列出题单并勾选当前题；点击项切换归属并关闭菜单）与 `新建题单`（名称预填/可改，创建后把当前题加入新题单）；勾选/取消后 `收藏本题` ↔ `管理收藏` 状态即时更新。
- **题目目录**：手机端底部弹层（拖动条、标题、关闭按钮、搜索、题目列表：topic + 题干；当前题 `当前` 标记并自动滚动居中）；打开时当前题**整卡克隆**（MiuixCard 表面 + topic/题干）从学习页当前题卡 bounds 飞到目录当前行整卡 bounds，学习页选项/讲解按 Kotlin `cards` 进度渐隐、目录非当前行围绕当前行让位淡入，关闭时整卡反向飞回、选项/讲解渐显（`MiuixSprings.directoryOpen/.directoryClose`）；搜索过滤 + 无结果提示「没找到相关题目」；点击当前题关闭并反向 morph；点击其他题关闭（下滑+遮罩淡出、选项恢复）同时学习页平行切题；重开清空搜索；打开/收起动画期间禁用底层滚动与翻页。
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
│       │   ├── MiuixTokens.ets                 # 生成物：颜色/字体/形状/尺寸/间距/玻璃/动效（含 question/page/shared 弹簧）/App token
│       │   ├── MiuixTheme.ets                  # token 再导出、弹簧曲线、阴影/玻璃描边/按压填充、clamp/lerp
│       │   ├── MiuixIcons.ets                  # 18 个单色 SVG 图标资源枚举 + MiuixIcon
│       │   ├── MiuixBasic.ets                  # Card/PressCard/IconButton/ButtonRole/DialogButton/Radio/Checkbox/Divider/FloatingToolbar/ActionCapsule
│       │   ├── MiuixTextField.ets              # MiuixTextField / MiuixSearchField
│       │   ├── MiuixSegmentedTabs.ets          # 胶囊分段控件（阴影层与裁切轨道分层）
│       │   ├── MiuixNavigationBar.ets          # 底部双项导航
│       │   ├── MiuixOverlay.ets                # Dialog/Sheet(含 closing 收起动画)/Popup/MenuItem/DialogButtons
│       │   ├── MiuixSidePanel.ets              # 平板侧栏（44 圆形折叠 ↔ 完整面板）
│       │   └── MiuixNav.ets                    # 平行翻页 helper（Push/Pop 整宽同向平移）+ question/page/shared 弹簧曲线
│       ├── components/
│       │   ├── RichText.ets                    # RichTextView（Span 富文本渲染）
│       │   ├── OptionRow.ets                   # 选项卡行（单选圈 / 红 X / 语义）
│       │   ├── LessonPage.ets                  # 学习页 + LessonGhost（切题平行滑动的旧页快照层）
│       │   ├── LessonActions.ets、PhoneBar.ets # 学习操作 / 手机底部栏（导航胶囊 + 操作胶囊 morph）
│       │   ├── LibraryRows.ets、LibraryList.ets、LibraryPage.ets、Sidebar.ets
│       │   ├── DirectorySheet.ets              # 题目目录弹层（居中当前行 + 当前行内容矩形上报）
│       │   ├── Dialogs.ets                     # 重命名/移除/导入/新建空题单
│       │   ├── CreateListSheet.ets             # 创建题单（选题）弹层（closing/onClosed 收起动画）
│       │   └── Menus.ets                       # 长按菜单 / 书签菜单
│       └── pages/Index.ets                     # 页面状态机：响应式、搜索、弹层、共享元素飞行层、手机 pager
│   └── resources/                              # 字符串、颜色（含 dark）、18 个 SVG 图标、启动图、分层图标
├── scripts/test-core.mjs                       # 核心自测（tsc + node:sqlite 执行真实核心代码）
├── test/                                       # 核心测试、SQLite 适配 shim（样例读工作区 examples/计算机组成原理.json）
├── docs/                                        # porting-spec / ui-kit / miuix-native 共享契约
├── API.md                                      # 核心层 API 与交互约定
└── README.md
```

## 原生 Miuix 层与 token 使用

所有业务视图只通过 `MiuixColors / MiuixTypography / MiuixShape / MiuixSizes / MiuixSpacing / MiuixGlass / MiuixSprings / MiuixDurations / MiuixAppTokens`（`miuix/MiuixTokens.ets`，生成物）取色/字号/圆角/间距/动效；`miuix/MiuixTheme.ets` 提供：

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

## 平行翻页与共享元素（ArkTS 原生实现）

翻页与共享元素均用**原生 ArkUI + 自研 Miuix 层**实现（无第三方依赖）。动画全部取自 canonical token `MiuixSprings`（由 `design/miuix-tokens.json` 生成，`curves.springMotion(response, damping)`，不使用固定 duration），与 Kotlin 参考一致：

- 切题：`MiuixSprings.question (0.31, 0.95)` ↔ Kotlin `LessonPage.kt:131-141` 的 `GlassMotion.springOf(.95f, .31f)`；
- 手机页面：`MiuixSprings.page (0.24, 0.95)` ↔ `QnaApp.kt` `animateScrollToPage` / `PagerDefaults.flingBehavior`；
- 共享元素：`MiuixSprings.shared (0.29, 0.94)` ↔ `Motion.kt:23` 的 `travel`。

> 早先按上游 miuix-nav `MiuixDefault` 做的“新页滑入 + 旧页 1/4 视差 + alpha 衰减”覆盖式转场与 `MiuixNavTokens` 已全部移除；canonical token 已由 root 改为 Kotlin 参数（删除 `miuixNav`，新增 `motion.spring.question/shared`），当前实现与 Kotlin 同为**平行式**：新旧页同时整宽反向移动，无覆盖叠影、无视差、无透明度变化。

### 1) 学习页切题（`components/LessonPage.ets`）

- 对齐 Kotlin `AnimatedContent`：`slideInHorizontally(question) { it * direction } togetherWith slideOutHorizontally(question) { -it * direction }`，**无 alpha**。
- `LessonPage` 用内容层 + 旧页静态快照 `LessonGhost`（按旧题/旧答案渲染同款卡片，不滚动、不响应触摸）叠放：
  - Push（下一题/从头浏览回绕/目录或搜索跳向更后题）：旧页从 `0 → -W`、新页从 `+W → 0`，同时整宽平移；旧页与新页在 `W*(1-progress)` 处相邻，无重叠；`W = winW`（`viewportWidth`），宽屏同样整窗平移（侧栏在上层固定）。
  - Pop（上一题/跳向更前题）：旧页 `0 → +W`、新页 `-W → 0`，对称平行。
  - 方向由题目位置决定（含末题→首题回绕与跨题库）；`LessonGhost` 在落定后移除。同题内的“查看/收起讲解”与作答反馈仍用原有淡入/展开动画。
- 曲线只用 `miuixNavQuestionCurve()`（`MiuixSprings.question`）；来自题库页打开/切库时由 `suppressLessonNav` 抑制内部切题转场（由外层 pager + 共享元素负责）。

### 2) 手机学习页 ↔ 题库页（`pages/Index.ets` 自绘 pager）

- 对齐 Kotlin `HorizontalPager`：两页始终同时存在、并排平移。`q ∈ [0,1]` 为题库页展开比例：学习层 `x = -W*q`、题库层 `x = W*(1-q)`，**两者 `opacity = 1`，无覆盖/视差/淡出**。
- 手势：pager 上的 `PanGesture(Horizontal)` 跟手更新 `q`（左滑进题库/右滑回学习），松手按位置阈值 + 速度决定目标页并用 `miuixNavPageCurve()`（`MiuixSprings.page`）落定；底栏选中与操作胶囊随阈值切换；`overlayOpen()` 时拒绝跟手；程序化切页（底部导航点按、返回键、选库/打开搜索结果、空库/导入自动切换）走同一 `page` 弹簧。旧 `Swiper` 与 44vp 小滑入动画已移除。

### 3) 共享元素（单克隆飞行层，`Index.ets` 的 `nameFlightOverlay` / `flightOverlay`）

`geometryTransition` 无法用于“双页常驻 + 不同节点”的共享，因此采用**根 Stack 最上层自绘克隆 + 隐藏真实元素**的方案，并严格保证**任一时刻画面上只有一份该共享元素**（真实行名/标题/题干两处同时隐藏，仅 overlay 克隆可见；静止时只恢复当前页对应的那份真实元素）：

- **题库/题单行名称 ↔ 学习页顶栏标题（task-8：真实矩形 + 双层 Text 交叉淡化）**
  - 真实矩形来源（不再用公式落点）：学习页顶栏标题 `Text`（`LessonPage` 的 `lessonTitle`）`onAreaChange` 上报 `globalPosition/width/height`（`onTitleRect` → `Index.titleRect/titleRectValid`）；题库行名称 `Text`（`BankRow` 名称）`onAreaChange` 上报（`onNameRect` → `LibraryList` 只上报当前活动行 → `Index.activeRowRect/activeRowId`）；点击行时 `BankRow.onSelect(rowRect, nameRect)` 把该行名称矩形一并上抛。`onAreaChange.globalPosition` 不包含祖先 `.translate`，上报的即静止布局矩形，宽度/行高/省略均与真实元素一致。
  - 克隆（`nameFlightOverlay`，`id: sharedNameA/B`）：**双层 `Text` 共用同一插值位置/宽度**（`nameLayerX/Y/W = lerp(源矩形, 目标矩形, progress)`，progress 为 `nameT` 并 clamp 0..1），源样式层 `opacity = 1 - progress`、目标样式层 `opacity = progress`。样式档位：`0` = 顶栏标题（`title3` 20pt Medium onSurface）、`1` = 当前行名（`body1` 16pt Normal primary 蓝）、`2` = 非当前行名（16pt Normal onSurface）。字号/字重/颜色靠两层交叉淡化连续过渡，不再做 `16/20` 缩放；无 `lineHeight` 覆盖，宽高由真实属性自然布局，落点与真实元素一致。
  - 触发路径与源/目标样式：点行选库（同库 `sourceActive=true`；切库 `sourceActive=false`，目标为切换后的顶栏标题）→ `beginRowToTitleNameFlight`；底部导航/返回键/搜索切库（`startPagerBankFlight`）进入题库页 `beginTitleToRowNameFlight`（标题 → 活动行名 primary）、回到学习页 `beginRowToTitleNameFlight(..., true)`（活动行名 primary → 标题）；**手势拖动** `beginDragShare` 以 A=标题/B=活动行名起步，`updateDragShare` 直接设 `nameT=q`（跟手即交叉淡化），松手/取消 `settlePager` 沿 `MiuixSprings.shared (.29/.94)` 落向 `destination=1`（B 行名）或 `0`（A 标题）；取消/回弹回源同理。
  - 搜索命中切页（`openHit`）：命中与当前活动题库同库且活动行仍在列表可见时，**同时**启动题干克隆和“活动行名 → 顶栏标题”名称克隆（两套独立状态/序号，可并行）；若搜索词过滤掉活动行（如搜 `CPU` 时题库名 `sample` 不匹配）或命中其他题库，则名称不克隆，按退化规则隐藏旧行名并直接显示新页标题（同一时刻仍只有一份）。
  - 交接（`settleNameFlight`）：在 `shared` 弹簧 `onFinish` 的**同一同步回调**内执行 `applyNameRestHides()`（恢复目标真实元素）并置 `nameFlight=false`（移除克隆），ArkUI 合并为同一帧布局绘制——目标真实元素此前已按真实矩形/最终样式渲染，克隆最后一帧与其同坐标同样式，**同帧切换为唯一真实元素**，不存在 16ms 重叠/加倍/错位/变色（未采用“先显示真实再延时移除”的方案）。
  - 降级：目标行不可见（搜索过滤/tab 不符/滚出可视区）或无正确矩形时 `activeRowRectForFlight` 返回 null，不显示克隆，`applyDragHides` 按阈值只保留一份真实元素；`abortNameFlight` 取消并恢复 `applyNameRestHides()`。
- **搜索结果题干 ↔ 学习页题干**（16pt 预览 ↔ 22pt 题干，克隆 `16/22` 缩放）：`openHit` 开始时隐藏命中行题干预览（`hideHitId`）与学习页题干（`hideLessonStem`），只留单一题干克隆飞向学习页题干区；`settleStemFlight` 同样在 `onFinish` 同帧恢复目标题干并移除克隆。页面切换过程中若搜索命中包含当前题，也通过 `applyPagerStemHides` 只显示目标页那一份真实题干（无克隆），避免两页题干同时出现。
- 隐藏与次数保护：名称飞行与题干飞行各自使用 `nameSeq` 与 `flightSeq`，`onFinish` 旧回调不清理新飞行；`applyNameRestHides` / `applyStemRestHides` 分离，静止时由 `applyRestHides` 合并；`abortNameFlight`/`abortStemFlight` 在失败、新操作或旋转时回滚并恢复静止态单一元素；`suppressLessonNav` 防止切库/打开命中时叠加内部切题转场；`hideHitId/hideLessonStem/applyPagerStemHides` 处理题干唯一性。
### 4) 与 Compose / 上游 miuix-nav 的差异与实测结论

- **ArkTS 完全可实现**：平行翻页用 `translate/动画` 双页或快照层 + 弹簧，共享元素用自绘克隆层 + `onMeasure/onRect` 矩形 + 隐藏真实元素，Touch 跟手用 `PanGesture`；全部已在本机模拟器逐帧验证。
- Kotlin `SharedTransitionLayout + Modifier.shared(boundsTransform = travel)` 会持续跟踪真实布局 bounds 并在页面移动时插值；我们的克隆跟踪标题/行名的**静止布局矩形**，页面本身移动由平行转场负责。跟手期间克隆按 `q` 线性插值，松手用 `shared` 弹簧收尾（Kotlin 在 `inLibrary` 越过阈值时由 Compose 弹簧驱动）；这是简化点，效果与方向一致。
- 题库名克隆已改为**真实 `onAreaChange` 矩形 + 双层 Text 交叉淡化**，不再用缩放/公式落点（task-8）；交叉淡化中段两层样式同时半透明可见，会短暂呈现两种字号/字重的叠影（源 16pt 蓝 ↔ 目标 20pt onSurface），但颜色/字重/位置连续、落点与真实元素同帧切换无突变。搜索结果题干克隆仍是文本层缩放（`16/22`，公式矩形；初段可能多换行一行），题干未做双层交叉淡化。
- 尚未移植上游 miuix-nav 的连续手势栈、预测性返回（back stack runtime）、多级页面堆叠。
- **目录当前题 ↔ 目录当前行 morph（见 §5）**：整卡克隆含 MiuixCard 表面（`cardFill`/20 圆角/玻璃描边/低阴影）、heading、`当前` 标签（随 progress 淡入）与 2 行纯文本题干预览；真实两卡隐藏。克隆不带 Markdown/LaTeX 富文本排版与匹配详情（目录打开时搜索为空）；属近似实现。
- 目标行/命中行不在可视范围或不在当前 tab/搜索匹配时，共享飞行降级（不克隆）；题目/题单行不可见时只隐藏正确的一份真实元素，不会同时出现两个元素。搜索命中同库时名称克隆要求活动行在过滤后的列表中仍可见；被过滤时只有题干克隆。

验证帧摘要（带窗口 qappqa，HDC `127.0.0.1:5555`）：已逐帧确认学习页 Push/Pop 整宽平行、手机 pager 双向/手势/返回/搜索切题、单克隆题库名交接（真实矩形、双层交叉淡化、同帧落位）与题干共享层、目录整卡 morph/选项讲解渐隐/行让位、目录与创建题单 BottomSheet 收起、宽屏/侧栏；验证帧归档在工作区 `captures/arkts/`。详细项见下方“设备验证记录”。

### 5) 目录当前题整卡 ↔ 目录当前行整卡 morph / 选项渐隐 / 行让位（task-9；task-7 起点）

对齐 Kotlin `DirectoryMotion` + `LessonPage` 的 `cards`：打开/关闭目录时整卡飞行、学习页选项/讲解渐隐渐显、目录非当前行围绕当前行让位淡入。打开用 `MiuixSprings.directoryOpen (0.37, 0.96)`、关闭用 `MiuixSprings.directoryClose (0.34, 0.96)`；选项/讲解用 Linear tween 230ms（未答）/ 310ms（已答）；打开时点击右上角即触发选项/讲解渐隐，List 首次布局后约 32ms 上报目标并启动整卡克隆（无 160ms 固定等待）。

- **矩形来源**（全部 `onAreaChange` 真实布局矩形，`globalPosition` 不含祖先 `.translate`）：
  - 学习页：`LessonPage.questionCard()` 外包 `Column`（`id: questionCardWrap`）`onAreaChange` → `onCardRect`（整张题卡 bounds，含卡片 padding）；内部内容列仍上报 `onFaceRect`（`questionFace`）。`Index` 缓存 `lessonCardRect/lessonCardValid`、`lessonFaceRect/lessonFaceValid`。`hideCard` 隐藏整卡（含表面/内容）但保留布局。
  - 目录当前行：`DirectorySheet` 不再固定等 160ms+60ms；List 首次 `onAreaChange` 后 16ms 调用 `centerCurrent()` 瞬时居中、再 16ms 递增 `centerTick` 重建当前行强制上报（总约 32ms）：内容列 `onFaceRect`→`onCurrentContentRect`；`MiuixPressCard.onRect`→`onCurrentCardRect`（整行卡片 bounds，含 padding/圆角表面）；`Index` 缓存 `directoryFaceRect/directoryCardRect`，两者均有效才在 `maybeStartDirectoryOpenMorph()` 启动打开 morph（当前行被搜索过滤/未渲染则无矩形，自动跳过 morph）。
  - **目录行让位/淡入**：`DirectorySheet` 计算 `unit = 当前行整卡实测高度 + DIRECTORY_ROW_GAP(10vp)`（`rowUnit` 初值 126vp，onRowRect 实测更新），非当前行 `distance = index - position`。`progress = directoryRowProgress`（0 收拢隐藏 → 1 自然全显）：`translateY = distance * unit * (progress² - 1)`、`alpha = clamp(progress*2, 0, 1)`（当前行豁免平移/淡入）。打开时在 `onDirectoryCurrentRect` 首次上报后 `ensureDirectoryRowsShown()` 用 `directoryOpen` 弹簧把 progress 0→1（行从当前行位置展开/淡入）；关闭/跳题/`closeAllOverlays` 设为 0（`directoryClose` 弹簧）。因 ForEach 同 key 复用不会重跑子项，动效状态放入 `@Observed class DirectoryYieldState`（`progress/unit`）并用 `@ObjectLink` 传入 `DirectoryRow`，属性变化即时驱动非当前行 translate/opacity；当前行整卡隐藏改为直接 `@Prop hideCard` 并纳入该行 ForEach key（`hideCurrentCard`/`hideCurrentContent` 进 key），父级置位/复位即在同一渲染帧重建为隐藏/可见行，避免 @Watch→@ObjectLink 跨帧导致落位空白闪帧。
- **整卡克隆层**：`Index.directoryMorphOverlay`（根 Stack 最后、位于 Sheet 之上）包含：
  - `directoryMorphCard`：空 `Column`，宽高/位置 = `morphCardX/Y/W/H` 从学习页题卡 bounds 插值到目录当前行整卡 bounds；样式与 MiuixCard/MiuixPressCard 一致：`MiuixColors.cardFill`、`MiuixShape.card` 圆角、`MiuixGlass.strokeWidth` + `miuixGlassStroke()` 玻璃描边、`miuixShadow(MiuixGlass.low)` 低阴影。
  - `directoryMorphClone`：内容列 = heading Row（body2 Medium primary lineHeight 20，`layoutWeight(1)` + `当前` footnote1 muted，`morphCurrentAlpha` 随打开 0→1 / 关闭 1→0）+ 纯文本题干（`richPlainText`；打开时 2 行、关闭时 3 行），位置/宽度 `morphX/Y/W` 从学习页内容列矩形插值到目录当前行内容列矩形，`morphFont 22→16`、`morphLine 22*1.56→16*1.4`、`morphGap 8→6`。落位形状与目录行 `QuestionFace` 一致。
  - 飞行期间同时隐藏**真实两卡**：`hideLessonCard=true`（学习页整卡 opacity 0）、`hideDirectoryCard=true`（目录当前行整卡通过直接 `hideCard` prop/key opacity 0）；另保留 `hideLessonFace/hideDirectoryContent`。落位时 `finishDirectoryMorph()` 在 `onFinish` 同一同步回调内恢复真实目标卡（`hideCard=false` 令行 key 变化、同帧重建可见）并移除克隆（`morphActive=false`）——打开落位显示目录当前行真实卡（含 `当前` 标签）、关闭落位显示学习页真实题卡；克隆末态已与目标同构，避免“空白一帧/闪现”；`morphSeq` 防旧回调；打开中立即关闭时 `startDirectoryCloseMorph` 从当前克隆状态反向飞回。
- **选项/讲解渐隐（Kotlin cards 公式）**：`Index.cardsProgress`（初值 1）→ `LessonPage @Prop cardsProgress`：
  - 打开 `openDirectory()` 立即 Linear tween `1→0`（`duration = 当前题已答 ? MiuixDurations.sheetAnswered(310) : MiuixDurations.sheet(230)`）；关闭 `closeDirectory()` 与整卡回飞同时 Linear tween `0→1`；`jumpFromDirectory` 也 tween 到 1；`closeAllOverlays`/`onDirectoryClosed` 复位为 1。
  - `optionsEnd = 当前题有讲解(已作答) ? 0.73 : 1`；外层选项卡透明度 `clamp(cards / (optionsEnd * 0.55), 0, 1)`（`optionsCardWrap` Row）；每个选项（含分隔线）`start = count<=1 ? 0 : 0.43*index/(count-1)`，`alpha = clamp((cards/optionsEnd - start)/0.57, 0, 1)`（`OptionRow` 外 Column）；讲解卡 `alpha = clamp((cards - 0.52)/0.48, 0, 1) * explainAnim`（保留原有查看/收起讲解 reveal 与上移）；未作答题无讲解卡。`cardsProgress=1` 时所有公式 clamp 为 1，静止态真实选项/讲解完整显示。未加 blur。
- **关闭路径**：关闭按钮、点击遮罩、返回键、点击当前行都走 `Index.closeDirectory()`（Sheet 播 `directoryClose` 下滑 + 克隆反向飞回 + 选项/讲解 tween 0→1 + 行收拢）；`jumpFromDirectory` 按需求保留“Sheet 收起 + 学习页平行切题”，不做整卡 morph（同时选项 tween 到 1、行收拢）；旋转/断点 `closeAllOverlays` 使 Sheet 收起并复位 `cardsProgress=1`/行 progress=0/清理 hide（不做 morph）。
- **已知近似/限制**：克隆内容为 topic + 纯文本题干（飞行中不带 Markdown/LaTeX 富文本排版）；打开时 2 行题干/`当前` 标签与目标行一致，关闭时恢复 3 行/隐藏标签；匹配详情在目录打开时搜索为空，不参与 morph；目录行让位用“当前行实测卡片高 + 行间距”统一近似，中段行会重叠并在 progress² 下展开；选项/讲解不逐项 blur；`jumpFromDirectory` 与 `closeAllOverlays` 不做 morph。

### 6) BottomSheet 收起动画（task-7）

- `MiuixSheet` 新增 `@Prop closing` + `@Watch`：打开用 `MiuixSprings.directoryOpen` 动画 `anim 0→1`（`miuixCurve`，无固定 320ms）；`closing=true` 时用 `MiuixSprings.directoryClose` 动画 `anim→0`：遮罩 `opacity=clamp(anim,0,1)` 淡出、面板 `translateY=(1-anim)*sheetHeight` 下滑；`onFinish`（并带 900ms 兜底定时器，防止极端情况下卡住）回调 `onClosed`，父级才卸载并清 `closing`；收起期间 `hitTestBehavior=None` 且遮罩/关闭按钮不再重复触发；动画期间 `Index.overlayOpen()` 保持 true（锁 pager/滚动）。
- 所有关闭路径：目录关闭按钮、点击遮罩、系统返回键、点击当前行、`jumpFromDirectory`、`closeAllOverlays`（旋转/断点）、创建题单关闭按钮/遮罩/返回键/创建成功（`confirmCreateList`）都先置 `*Closing=true` 播收起动画，等 `onClosed` 再设 `*Open=false` 卸载；创建成功时列表在 Sheet 下滑过程中已更新。打开使用对应弹簧，不再直接卸载。

### 7) 讲解展开/收起、Glass 与搜索框（task-10）

- **讲解展开/收起**：`LessonPage.displayedAnswer` 保留正在退场的答案（即使 `currentAnswer()` 已为 null），`if (displayedAnswer !== null)` 渲染讲解卡；展开时 `explainAnim 0→1`、收起时 `1→0` 用 Linear 200ms（`MiuixDurations.popupMorphBlur`，对齐 Kotlin `GlassMotion.popupMorphBlur`），`onFinish` 才清空 `displayedAnswer` 卸载卡片；收起过程中 heading/解析/卡片仍可见并随 `opacity`/12vp `translateY` 退场；`explainSeq` 防止快速切换旧回调误清理。无 Kotlin `cardFade` 的逐帧 blur。
- **Glass / 渐进模糊**：`MiuixSheet`/Dialog/Popup 使用 `MiuixGlass.materialBlurDialog/materialBlurPopup`（60）与原生 `backdropBlur`，导航栏/工具栏/侧栏用 `materialBlurPuredThin`（20），漫游顶栏用 40；卡片/搜索框不自身模糊（对齐上游 GlassCard/GlassTextField）。**渐进模糊**：ArkUI 无公开 runtime/AGSL 接口，也没有渐变背景模糊；曾用 `linearGradientBlur` 给目录列表顶部做前景渐变带，但滚动时会错误模糊可见行且明显增加首帧延迟，已按用户反馈移除。保留玻璃表面与目录 Sheet 的圆角/描边/高光/阴影；若需要真·header 浮层逐级背景模糊，需平台提供自定义着色器（当前 SDK 不可用）。
- **BottomSheet 延伸**：`MiuixSheet` 新增 `contentUnderBottomInset`；目录/创建题单内容 Column 不再整体底部避让，List 填满至屏幕底边（`directorySheet`/`directoryList` bounds 到 2832），用 `contentEndOffset(bottomInset + 12/8)` 保留尾部滚动余量，因此列表卡片可伸到系统手势条/底部导航条下方，且最后一项仍可滚出。`MiuixSheet` 关闭仍用 `directoryClose` 下滑+遮罩淡出、打开用 `directoryOpen`。
- **搜索框/输入框**：`MiuixSearchField`/`MiuixTextField` 聚焦时用 `MiuixDurations.fast` 平滑过渡到 `MiuixSizes.textFieldFocusBorderWidth`（2vp）primary 边框；放大镜 `searchFieldIconSize` 20、清除按钮 `searchFieldClearButtonSize` 36、圆角 16、背景/占位/内边距保持原设计；目录内搜索同样生效。
- **Token**：canonical 增加 `glass.materialBlur*`、`size.textFieldFocusBorderWidth/searchFieldIconSize/searchFieldClearButtonSize`、`motion.duration.popupMorphBlur`；生成物已同步。

## Edge-to-Edge 与安全区

- `EntryAbility.onWindowStageCreate`：`windowStage.getMainWindowSync()` → `setWindowLayoutFullScreen(true)`，系统栏 `statusBarColor/navigationBarColor = '#00000000'`（透明），并依据系统颜色模式设置 `statusBarContentColor/navigationBarContentColor`（深色模式白字、浅色黑字）；`onConfigurationUpdate` 重新应用；`onDestroy` 调用 `releaseStudyModel()`。`module.json5` 增加 `orientation: auto_rotation`。
- `Index` 初始化 `initSafeAreas(context)`：`window.getLastWindow` + `win.on('avoidAreaChange')`，读取 `TYPE_SYSTEM / TYPE_CUTOUT / TYPE_NAVIGATION_INDICATOR` 的 top/bottom/left/right，取最大并除以 `display.getDefaultDisplaySync().densityPixels` 存为 `@State safeTop/safeBottom/safeLeft/safeRight`；`onRootAreaChange` 时再次刷新，`aboutToDisappear` 解绑。实测竖屏 `safeTop≈38.86vp、safeBottom≈28vp`，横屏 `safeLeft≈24vp、safeBottom≈28vp、safeTop=0`。
- 各层通过 props 使用安全区：`LessonPage`（顶栏 padding/top 高度、滚动内容 top/bottom、宽屏左侧 inset + 标题偏移）、`LibraryPage`（整页左右/顶部 padding、列表底部留白）、`PhoneBar`（左右/底部 padding，宽度按 `winW-safeLeft-safeRight`）、`DirectorySheet/CreateListSheet`（底部 inset）、`Sidebar`（`safeLeft+12, safeTop+8` 定位）、工具栏（右/下 padding）、`MiuixPopup`（insetTop/Bottom/Left/Right 参与翻转与 clamp）。
- 效果：页面背景铺满状态栏与手势条区域，底部白条消失，系统栏内容色随深浅色切换；BottomSheet 内容（列表）也延伸到手势条下方，并以 `contentEndOffset(bottomInset + padding)` 保留尾部滚动余量。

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

最终结果：**36/36 通过**（~0.2s；样例来自工作区 `examples/计算机组成原理.json`，源码仓库不保留样例 JSON）。脚本把与 `@kit` 无关的 `.ets` 复制为 `.ts`，用 SDK 自带 tsc 严格编译，并以 Node 24 `node:sqlite` 直接执行真实 `Library/StudyModel`，覆盖 UUID v7、严格 JSON/§4 文案/173 题往返、heading/matches/matchDetail、导入命名/重名/失败不改数据、题单共享题目与 listIds、toggleList、active fallback 与级联清理、搜索分页 64/来源优先级、状态层加载/订阅/toast/串行/跨库打开/重启恢复/不可变快照。详见 `scripts/test-core.mjs`。

## 设备验证记录（API 26 模拟器，带窗口 qappqa `127.0.0.1:5555`）

> 验证截图/录屏与示例 JSON 不随源码仓库提交，统一归档在工作区根目录 `captures/kotlin/`、`captures/arkts/` 与 `examples/`（`smoke.json`、`计算机组成原理.json`）；README 不保存临时路径。

- 基础流程：安装/启动/重启恢复、空库页面、文件选择器导入 `examples/smoke.json` 与 `examples/计算机组成原理.json`（预填名、toast、自动切换）、导出（`Download/我的题库.json`）、搜索分页（64/64/50）、作答/讲解/上下题/从头浏览/首题禁用、书签/新建题单/移除/重命名、收藏分组、目录搜索/居中/跳题、宽屏侧栏/工具栏、深浅色与 Edge-to-Edge。
- 平行翻页：学习页 Push/Pop 与手机学习↔题库 pager 均为双页整宽平行位移（question .31/.95、page .24/.95），无覆盖/视差/淡出；底部导航、返回键、手势拖动/松手/回弹、选库/搜索命中全部验证。
- 共享元素：题库行名↔顶栏标题为真实 `onAreaChange` 矩形 + 双层 Text 交叉淡化（shared .29/.94），落位同帧揭示真实元素并移除克隆；底部导航/手势/行点击/返回/搜索命中均覆盖；搜索结果题干单克隆飞行；目标行被过滤时降级仅题干或无克隆。
- 目录整卡 morph：打开时选项/讲解按 Kotlin cards 公式 Linear 渐隐（230/310ms），真实学习题卡与目录当前行整卡隐藏，整卡克隆从题卡 bounds 飞至当前行整卡 bounds（含 `当前` 标签与 2 行题干）；关闭/遮罩/返回/当前行均反向飞回、选项讲解渐显、Sheet 用 `directoryClose` 收起；跳题保留 Sheet 收起 + 学习页平行切题；宽屏与旋转 `closeAllOverlays` 正常。
- BottomSheet / 玻璃 / 搜索框：目录、创建题单打开/收起动画及所有关闭路径通过；目录列表延伸至屏幕底部导航条下方（layout bounds 1280×2832，尾部可滚出）；浅色/深色玻璃表面、原生 blur 60（弹层）/20（导航栏等）；搜索框聚焦 2vp primary 边框（主搜索框与目录搜索框）。
- 讲解动画：作答后讲解 200ms Linear 展开；点击「收起讲解」后卡片保留并 200ms 渐隐/下滑退场，结束后从布局移除、按钮变回「查看讲解」；快速切换无残留/旧回调。
- 未验证/模拟器限制：真机签名与上架、多窗口/分屏、极端长题干性能、英文输入法、系统文件选择器授权交互、SwiftUI 真机运行等。

## 已知限制 / 未覆盖项

- **共享层近似**：题库名克隆中段为双层交叉淡化，可能短暂叠影（位置/颜色/字重连续，落位已同帧）；题干克隆仍为文本缩放（16↔22，公式/测量矩形），初段可能多换行一行；空间不足以同时渲染两页时用 snapshot ghost 近似（只截取顶部视图、不保留滚动位置/作答交互）；未用 `geometryTransition`（双页常驻无法可靠绑定）；目标行不可见/被搜索过滤时降级为无克隆。
- **目录 morph 近似**：克隆只含 topic + 纯文本题干（非带 Markdown/LaTeX 排版的 RichText）与 `当前` 标签；打开时题干固定 2 行（与目录行一致）、关闭时 3 行；动画中不打字重/字号插值之外的行内富文本重排；不包含匹配详情（打开时搜索为空）；行让位用“当前行实测卡片高 + 行间距”统一近似（非逐行实测），中段行会重叠；选项/讲解不做逐项 blur；`jumpFromDirectory`/`closeAllOverlays` 不做 morph。
- **渐进模糊不可用**：ArkUI API 26 公开 SDK 未发现 runtime shader/AGSL 入口，也不支持渐变背景模糊；用 `linearGradientBlur` 前景近似出现伪影并增加点击延迟，已移除。当前 Glass 仅由原生 `backdropBlur` + `sheetFill`/描边/高光/阴影构成；真·header 逐级背景模糊需平台自定义着色器。
- **BottomSheet**：内容/列表已伸到系统手势条下方并用 `contentEndOffset` 留白；但 `MiuixSheet` 顶部拖拽条不支持手势拖动（Kotlin 有）、标题栏搜索框仍位于内容上方（非悬浮 header 结构），关闭时 Sheet 下滑与队列并行用 `directoryClose`（无预测性返回进度）；顶栏深色仍用 40 而非 60。
- **讲解**：展开/收起为 200ms Linear + opacity/12vp 平移，无 Kotlin `cardFade` 的 5dp blur；「查看/收起讲解」按钮文字切换无 MotionSwap 动画。
- **搜索框**：已补 2vp primary 聚焦边框、尺寸/圆角/背景与清除按钮；未做浮动 label/光标闪烁动画的额外定制；`enterKeyType` 按搜索键仅清焦点（沿用核心行为）。
- **平行翻页**：语义对齐 Kotlin `AnimatedContent`/`HorizontalPager`；没有 Compose 的连续手势 back stack/预测性返回，手机自绘 pager 的手势阈值/速度与弹簧参数与 Kotlin 一致；快照页在极端横竖切换时的裁剪/滚动保留未全测。
- **参考实现更新**：Q-App-Kotlin 已更新为 `057c9f0`（新增考试模式 `ExamDialog`/题库类型 `Exam`、题库/考试/收藏分类、`QuestionFile` 资源化等；`DirectoryMotion` 新 `QuestionTransition`/资源文本）。本轮只对齐了与本次反馈相关的目录即时起飞/整卡落点/讲解 200ms 收起与资产清理；**考试模式与资源本地化尚未同步到 ArkTS/Swift**，不能宣称与新版 Kotlin 全量对等。
- **测试/环境**：核心自测 36/36（样例读工作区 `examples/计算机组成原理.json`）；目录/创建题单按截图与 `uitest` layout 验证；真机签名、多窗口/分屏、极端大题库滚动性能、英文输入法、文件选择器首次授权等未逐项覆盖。仅未签名 HAP。

## 数据与实现说明

- 持久化：`@kit.ArkData` `relationalStore`，库名 `library.db`（`StoreConfig.securityLevel = S1`），操作使用事务；表 `banks/questions/options/bank_questions` + 索引；级联清理与 active fallback 在事务内显式完成，不依赖外键开关。
- UUID：规范小写 36 字符 TEXT 存库（与 16 字节 BLOB 字节序等价，可 `ORDER BY`）；v7 同毫秒单调序列、必要时借位时间戳。
- 搜索：不依赖 FTS5；`questions.rowid` 作创建顺序与分页游标（每页 64），按 `topic/stem/options/analysis` 与 `"单选题"` 标签匹配；来源按 `is_list, bank id` 最小。
- 状态层：`AppState` 不可变快照 + 订阅；操作串行排队；toast 通道；`getStudyModel(context)` 单例，`releaseStudyModel()` 挂 `EntryAbility.onDestroy`。UI 入口 `Index.ets` 通过 `getStudyModel` 订阅；文件选择/读写（`@kit.CoreFileKit` picker/fileIo）与 toast（`getPromptAction().showToast`）由 UI 层接入，失败 fallback 由核心层给出。详见 [API.md](./API.md)。
