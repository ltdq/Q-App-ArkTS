# Miuix 纯 ArkTS 自绘引擎（开发中）

> 状态：**第一阶段（节点布局内核 + 手绘模糊 + 短期复刻 Miuix Glass 材质/边缘光/阴影 + BottomSheet 垂直切片 + 点击/拖动/长按/重绘闭环 + 缓存直写快路径 + 输入法桥 + Sheet 列表滚动 + 自绘基础组件层 + 题库/收藏与学习页玻璃底手机栏 + 玻璃对话框/菜单）**；学习页与题库/收藏页均已接入真实 `StudyModel`（学习页：作答/答案高亮/解析/上一题下一题/真实目录；题库页：题库/题单列表、真实 `model.search` 命中与加载更多、重命名/移除、导入入口、新建题单）。旧的 ArkUI `miuix/` 组件层仍是 Q-App 默认实现；新引擎已有统一实验入口 `MiuixAppAbility`（学习页 + 题库/收藏页），并保留 `MiuixLabAbility` / `MiuixLibraryLabAbility` 单独验证组件与交互，尚未替换应用默认页面。
> 目标：创建名为 `miuix` 的纯 ArkTS 自绘组件库，沿用 MiuiX 的声明式 Scaffold/Surface/主题/token 脚手架；所有玻璃、模糊与渐进模糊由自己的代码绘制，不调用系统模糊/材质/着色器 API。最终全量迁移 Q-App。

## 1. 为什么不用系统模糊 / ArkTS 有没有 AGSL

在本机 HarmonyOS SDK 26.0.1.130（API 26）的公开 ArkTS 声明和 `native_drawing` 头文件中确认：

- `@ohos.graphics.drawing.ShaderEffect` 只提供固定着色器：纯色、线/径/扇/锥形渐变、图像与合成着色器（`createComposeShader` 等）；**没有 RuntimeShader / RuntimeEffect / AGSL 一类可编译自定义片元代码的接口**。
- `ImageFilter` 提供固定的 blur/offset/blend/color 等参数化图像滤镜；`MaskFilter`/`PathEffect` 同理。它们是系统实现的滤镜，不是可编程 shader。
- `@ohos.graphics.uiEffect` 公开的 `Filter`/`VisualEffect` 只有系统模糊、亮度、背景色混合、边框高光、颜色渐变等固定效果。
- 原生 NDK 的 `native_drawing` 头文件也没有 runtime shader / 自定义 shader 编译接口（GPU 离屏 Canvas 可用，但绘制效果仍是上述固定能力）。
- 自定义 GLSL 只在 ArkGraphics3D（3D 材质）里公开；2D UI 真正写自定义片元着色器需要 **XComponent + EGL/OpenGL ES/Vulkan（C++/NAPI）**，ArkTS 不能直接调用 GLES。Flutter 能用 RuntimeShader 是因为自带 Skia 渲染器，不是 ArkUI 能力。
- 因此，**纯 ArkTS 2D 没有 AGSL 等价接口**。本引擎走纯 ArkTS：自己拥有画布像素，自己写模糊算法/多级渐进模糊/遮罩；不调用 `backdropBlur`/`backgroundBlurStyle`/`linearGradientBlur`/`ImageFilter`/`uiEffect.Filter`/Canvas `.filter` 等。
- 若后续要求 AGSL 级折射/单遍可变半径模糊，只能引入 XComponent + 原生 GLES 着色器（不属于纯 ArkTS）；当前不做，先在纯 ArkTS 路线上验证与优化。

参考：[ShaderEffect 文档](https://developer.huawei.com/consumer/cn/doc/HarmonyOS-references/arkts-apis-graphics-drawing-shadereffect)、[XComponent 自定义渲染](https://developer.huawei.com/consumer/en/doc/doccenter-capabilities/napi-xcomponent-guidelines)、[复杂绘制效果（ArkTS）](https://developer.huawei.com/consumer/cn/doc/HarmonyOS-Guides/complex-drawing-effect-arkts)。

## 2. 架构

```
miuix/canvas/
  MiuixCanvasCore.ets     MiuixSceneNode 基类、Viewport、MiuixBackdrop、离屏渲染器
  MiuixScene.ets          声明式脚手架：MiuixScaffold(topBar/content/bottomBar/overlay) + MiuixPaint
  MiuixNodes.ets          声明式节点：Column/Row（含 alignItems）/Text/Spacer/Draw/Stack 与布局/命中
  MiuixGlyphs.ets         自绘图标：24×24 单位网格的 Search/Close/Grid/Bookmark/Check 等 18 个 glyph
  MiuixComponents.ets     自绘基础组件：Surface/Card/Icon/IconButton/Divider/RadioButton/Checkbox/Button/TextButton/TextField/SearchField/TopAppBar/SegmentedTabs
  MiuixDialog.ets         手绘玻璃对话框（scrim + 模糊/缓存卡片）与 DialogButtons
  MiuixMenu.ets           长按/点击浮层菜单（手绘玻璃卡片 + 模糊/缓存 + 视口内定位）
  MiuixScroll.ets         通用纵向滚动容器（拖动会话 + 圆角裁剪 + 可补齐视口底部高度）
  MiuixGlassBox.ets       可复用手绘玻璃容器（回读/模糊 + Miuix Glass 材质/边缘光/阴影 + 圆角裁剪内容）
  MiuixGlassMaterial.ets  按上游 GlassMaterials 复刻的 blend 色层（PuredThin/Dialog/Popup）与手绘边缘光
  MiuixGlassShadow.ets    手绘投影：GlassShadows.Float/Regular 的低分辨率 alpha 蒙版缓存
  MiuixBars.ets           NavigationBar、ActionCapsule、FloatingToolbar 与自定位的 PhoneBar
  MiuixGlassWidgets.ets   圆形玻璃图标按钮（GlassIconButton）与玻璃分段标签（GlassSegmentedTabRow）
  MiuixGlassSheet.ets     手绘 Glass BottomSheet（材质底 + Header 渐进模糊）
  MiuixBlur.ets           手绘模糊：可分离盒式模糊、降采样、多级渐进模糊、alpha 淡出
  MiuixDraw.ets           圆角路径、字体、逐字换行、多行绘制等公共绘制工具
  MiuixCanvasColors.ets   由 token 生成的 Canvas 颜色表（light/dark）
  MiuixCanvasHost.ets     ArkUI 宿主：只提供 Canvas 与尺寸/深浅色环境
components/MiuixLabScene.ets  学习页（真实 StudyModel 题目/选项/解析 + 真实目录 BottomSheet）
pages/MiuixLab.ets + entryability/MiuixLabAbility.ets  学习页单独实验入口
pages/MiuixApp.ets + entryability/MiuixAppAbility.ets  统一自绘实验入口（学习/题库切换）
```

- 整个视图树（Scene）交给 `MiuixCanvasRenderer`。默认先绘到一块全尺寸 `OffscreenCanvas`（PX 单位，按密度缩放后在 vp 坐标绘制），通过 `MiuixBackdrop.capture()` 让节点在绘制中途回读当前画布像素；最终一次性贴到 ArkUI 的 `Canvas` 上。
- **直写快路径**：Renderer 先调用 `root.isDirectSafe(env)`（容器递归；GlassSheet 检查其 base/header 的全分辨率蒙版位图是否均已缓存）。全部安全时不再创建/贴离屏帧，而是带裁剪与密度变换直接画到宿主 Canvas；任一节点需要回读像素时回退到离屏合成。`capture` 在直写模式下被禁止。
- 节点拿到 `MiuixCanvasEnv`（`ctx` 为 `CanvasRenderingContext2D | OffscreenCanvasRenderingContext2D`），不直接接触宿主。
- **指针会话与长按**：`Renderer.pointerDown` 会调用 `root.beginPointer` 让节点优先捕获拖动；捕获后 Move/Up 不再走 `tapAt`，由会话自行决定滚动或点击；未捕获时 Up 仍按原点击路径派发。宿主 Canvas 已把 Down/Move/Up/Cancel 全量交给渲染器。`MiuixScaffold` 在 overlay 模态打开时只把会话交给 overlay，防止拖动穿透到底层页面。`pointerDown` 同时通过 `root.pressTargetAt` 寻找最深的 `onLongPress` 节点并启动 450ms 定时器；移动超过 5vp 或提前 Up 会取消；长按触发时取消拖动会话并吞掉本次 Up，不会误触点击。全局位移超过 5vp 后即使没有启动滚动/长按，Up 也不再触发点击（修复内容不足一屏时“拖动松手误选行”）。卡片的 `onLongPress` 已通过 Scroll/GlassSheet/Dialog 的命中路由验证。
- **Sheet 列表滚动**：`MiuixGlassSheet` 在 Header 下方、Sheet 底边以上的区域捕获纵向拖动，回传 `onScroll(offset)`；拖动超过 5vp 阈值才算滚动，未移动则把 Up 当作内容点击。滚动范围由 Header 高度 + 内容高度 - Sheet 高度限制；内容在 Sheet 圆角路径内裁剪，因此行会滑入 Header 下方。当前未做惯性滑动；页面级列表使用 `MiuixScroll`。
- **通用滚动**：`MiuixScroll` 接收 `content`、`scrollOffset` 与回调；`height` 缺省时补齐到视口底部，可供页面级列表使用。`MiuixScroll` 捕获纵向拖动、超过 5vp 才滚动、松手回传 `onScrollEnd`，并在自身范围内裁剪内容；未移动的 Up 通过 `content.tapAt` 继续派发子项点击。
- **浮层菜单**：`MiuixMenu` 是透明模态层 + 锚定卡片；卡片先回读并模糊自身区域（`materialBlurPopup` 60vp），缓存全分辨率圆角位图，再叠 Menu/Popup 材质色层与菜单项。菜单位置按锚点上下/视口边缘钳制；点击卡片外关闭，点击菜单项执行回调后自动关闭。题库/收藏页传入真实业务项“重命名 / 移除”（移除为 destructive 红色文字），打开对应玻璃对话框。
- **底部 chrome 与玻璃栏**：`MiuixScaffold` 新增非模态 `bottomBar` 槽位，绘制顺序为 content → bottomBar → overlay；命中时 overlay 独占，其次 bottomBar，再 content/topBar；`bottomBar` 覆盖区域内不向底层页面传递点击、长按或拖动。`MiuixPhoneBar` 自行定位到视口底部，左导航胶囊（`MiuixNavigationBar`）+ 右操作胶囊（`MiuixActionCapsule`），二者复用 `MiuixGlassBox` 做手绘玻璃底。背景缓存使用页面传入的 `barRevision`：拖动列表与搜索输入期间保持旧背景以维持直写，滚动结束/搜索失焦/切 Tab/选中项变化后才递增并离屏重算一次。
- **题库/收藏页接入真实模型**：`components/MiuixLibraryLabScene.ets` + `pages/MiuixLibraryLab.ets` + `MiuixLibraryLabAbility` 使用 `getStudyModel()`：订阅 `AppState`，题库/题单列表来自真实 `app.banks`，当前项来自 `app.study.bank.id`，加载中/加载失败/空列表分别展示提示。顶部 `MiuixGlassSegmentedTabs`（题库/收藏）玻璃分段标签与底部“学习/题库”手机栏并存；真实应用中点选行调用 `model.select` 后切回学习页（当前题库/题单则直接切回，不重置作答），长按行弹出玻璃菜单（真实“重命名 / 移除”），打开预填名称的重命名对话框或带共享题目说明的移除确认对话框，确认后调用 `model.rename/remove`。加号：题库页打开系统文件选择器，选中 JSON 后进入导入对话框并调用 `model.importBank`；收藏页打开新建题单对话框（当前仅创建空题单，尚未接选题目流程）。搜索框接真实 `model.search`（140ms 防抖）：显示 `SearchHit` 构成的题目结果行（标题·来源 / 题干两行 / 匹配详情），固定行高窗口化，仅有可视区附近行参与布局；末尾在未完成时显示“加载更多”，按 cursor 向后翻页。加载结果参与 `dataRevision`/`barRevision`；关闭查询后恢复题库/题单列表。
- **统一应用入口**：`pages/MiuixApp.ets` + `MiuixAppAbility` 把真实学习页与真实题库/收藏页合并为一个 Canvas；同一页持有两页 UI 状态与真实 `StudyModel`。底部手机栏“学习/题库”在页间即时切换（尚无 pager 动画），切页保留学习页作答/滚动状态；题库页顶部标签、真实搜索命中、长按菜单、加号导入入口与新建题单对话框均可用。题库行点击后：当前题库/题单直接切回学习页，否则 `model.select` 成功后切回学习页；点击搜索命中调用 `model.openQuestion` 后切回并聚焦该题。系统返回键：学习页有目录 Sheet 时先关 Sheet；题库页先关菜单/对话框，否则回到学习页；学习页无 Sheet 时交给系统退出。`barRevision` 由两页共享，模型快照、滚动结束、切页与搜索失焦时递增；`dataRevision` 仅题库页模态玻璃缓存使用。
- **玻璃对话框**：`MiuixDialog` 画全屏 scrim 与居中卡片；上游 GlassDialog 的 backdrop 是先压暗再模糊，因此现先画 scrim、再回读卡片区域像素，按 `materialBlurDialog`（60vp）做手绘盒式模糊，叠加 Miuix Glass Dialog 材质色层并缓存全分辨率圆角 `ImageBitmap`，之后绘制内容与 bloom 边缘光。缓存 key 包含调用方传入的页面修订键、卡片几何、视口/深浅色/模糊参数；首次打开或几何变化时离屏计算，命中后直写。模态打开时 `MiuixScaffold.collectInputs` 只收集 overlay 内的输入框；点击卡片外触发 `onDismiss`。无进出场动画。
- **Miuix Glass 材质复刻（本轮重点）**：对照上游 `top.yukonga.miuix.kmp.material.GlassMaterials` 与 `miuix-glass`，在纯 ArkTS 中复刻了三大组件的材质色层（blur 后按顺序 blend，全部是像素算术）：
  - PuredThin（导航栏/操作胶囊/悬浮工具栏，blur 20）：亮色 PlusDarker #05000000 → SoftLight #99FFFFFF → HardLight #66FFFFFF；暗色 PlusDarker #1A000000 → Luminosity #66565656 → Overlay #993F3F3F。
  - Dialog/Popup/Sheet（blur 60）：亮色 PlusDarker #05000000 → SoftLight #99FFFFFF → HardLight #99FFFFFF；暗色 PlusDarker #1A000000 → Luminosity #996C6C6C → SoftLight #99060606。
  - 实现对齐上游 `GLASS_COLOR_BLEND_SHADER` 的 PlusDarker/PlusLighter/SoftLight/HardLight/Overlay/Luminosity/ColorDodge/ColorBurn 公式与 `setLum/clipColor`；逐像素先用 256 级 LUT 预计算以压低首次构建成本。Q-App 使用静态主题（非 Monet 动态取色），因此未叠加上游 dynamicGlassMaterial 的额外 surfaceContainer 层。
  - 阴影：按 `GlassShadows.Float`（半径 24dp、offset 0、黑 5%）与 `Regular`（半径 64dp、offsetY 2dp、黑 5%），生成低分辨率圆角 alpha 蒙版、手绘盒式模糊后缓存为位图；导航栏用 Float，操作胶囊/工具栏/菜单用 Regular；对话框与 Sheet 不额外投影（与上游默认一致）。低分辨率蒙版在缓存首次构建后只需 drawImage。
  - 边缘光：`GlassEdgeStrokes` 的上游实现是 AGSL 方向光/谷线法线 bloom；这里用纵向渐变 + 宽/细两道 source-over 描边近似（主光在上、次光在下），未复刻真实法线与 squircle 平滑。
  - 采坑记录：ArkUI Canvas 的 `globalAlpha` 是 write-only，读回为 `undefined`；实测在离屏画布上依赖 `save/restore` 恢复它会让阴影绘制后的玻璃/整页逐渐透明。已改为把阴影 0.05 alpha 直接烘焙进位图 alpha、把边缘光透明度写进渐变色，代码不再设置 `globalAlpha`。
  - Sheet 的渐进带在 Header 前景（标题/关闭/搜索框）之前回读，搜索框以不透明 `searchFieldFill` 画在 band 之上，不属于采样范围；搜索框获得焦点时原生透明 TextInput 只负责输入，不参与 Canvas 采样。
  - 新增 Glass 组件：`MiuixGlassIconButton`（puredThin 材质 + bloom + Regular 阴影的圆形按钮，用于学习页顶栏目录按钮）与 `MiuixGlassSegmentedTabs`（puredThin 轨道 + 内嵌 pill 指示器 + bloom + Float 阴影，替换题库页平面 SegmentedTabs）。两者都以静态页面底色为背景，调用方传入稳定 `cacheKey`；选中态/指示器属于前景内容，切换标签只重绘前景，不重建玻璃底。导航/分段标签的选中指示器改用 `press` 半透明 tonal tint（对应上游 GlassNavigationBar/GlassSegmentedTabRow 的黑/白 6%–12%），不再用不透明灰填充。
  - 对话框按钮改为上游 GlassDialogButton 风格：Normal/Destructive 使用 `press` tonal 半透明填充，Primary 使用 primary 填充；Destructive 只有 `error` 文字色、背景不再整块填红；禁用态用 disabledPrimaryButton/disabledOnSurface。当前还没有按压指示层。
  - 尚未复刻的 Glass 能力：通用 `GlassStyle` 的 AGSL 折射/边缘光照（本应用用到的条/弹层/Sheet 均为 shading=false，主要受众是材质色层）、`glassEffect` 的 wide blur/颜色分级、NoiseCoefficient 抖动、squircle 形状、动态取色 tint 层。学习页顶栏、搜索框、分段标签、图标按钮与卡片的整体玻璃化仍是旧样式。
- **圆角路径修复**：`MiuixDraw.roundRectPath` 与 `MiuixCanvasCore.buildRoundRectPath` 现在把每个圆角夹到 `min(width,height)/2`。此前 `MiuixShape.pill=999` 用在带裁剪的 `SegmentedTabs` 上，`arcTo` 会生成超大错误路径（出现巨大阴影/交叉线，并遮住搜索框）。修复后分段胶囊与滚动内容均正常。
- **组件层**：`MiuixSurface` 默认消费 `cardFill`/`MiuixShape.card`/`glassStroke`；`MiuixCard` 在 Surface 上补卡片内边距；`MiuixIcon`/`MiuixIconButton` 在手绘 glyph 上提供尺寸/命中；`MiuixRadioButton`、`MiuixCheckbox`、`MiuixDivider`、`MiuixButton`/`MiuixTextButton`、`MiuixSearchField`、`MiuixTopAppBar`、`MiuixSegmentedTabs` 均基于同一节点树与调色板。需要背景色的容器在构建时显式传 `colors`（当前 Scene 构建在布局之前，尚无 CompositionLocal 式主题注入）；图标/单选/搜索框在绘制时从 `env.colors` 取主题色。
- **输入法桥**：场景节点可声明输入区域（`MiuixInputArea`），布局后由 `collectInputs` 把矩形与状态收集给宿主；宿主在 Canvas 上方按相同 vp 坐标叠一个 `opacity(0)` 的原生 `TextInput` 承接聚焦、IME、键盘与提交，自绘节点仍负责文字/边框/占位符的全部视觉。输入回调回到页面 `@State`，再经 `sceneVersion` 重绘。原生输入框关闭/移出时隐藏键盘；选择、光标与无障碍语义尚未由自绘层接管。
- `MiuixScaffold` 保留 MiuiX 的槽位模型（topBar/content/overlay）。节点已改为声明式/有布局的 `MiuixColumn/Row/Text/Spacer/Draw/Stack`，不再依赖 painter 回调整理页面；玻璃 Sheet 接收声明式 `header/content` 节点。布局在 vp 坐标系，文本在密度缩放的测量上下文中测量与换行。
- 交互：Renderer 做层次化 `tapAt` 命中分发；Host 的 Canvas `.onTouch` 在 Up 时派发。实验页中点击 Sheet 关闭按钮或遮罩收起、点击顶栏目录图标重新打开；`@State` 变化通过 Host `sceneVersion` 触发场景重建与重绘。
- 颜色从 canonical `design/miuix-tokens.json` 由生成器新增输出 `MiuixCanvasColors.ets`（ARGB → rgba），复用同一套 token；不用手写颜色。
- 手绘模糊算法：先降采样，再对预乘 alpha 的 RGBA 做 2 次可分离盒式模糊（滑动窗口、O(N)）；渐进模糊在 3 个半径层之间按 y 平滑插值，再对底部做 alpha 淡出，让清晰底层显露，避免低分辨率模糊层的块状感。全部是 ArkTS 算术，没有系统图像滤镜。
- 离屏全量绘制后当前帧才能回读像素；系统 `backdropBlur` 不存在于新代码，也不允许使用。

## 3. 当前垂直切片

- 实验入口：构建安装后执行
  `hdc -t 127.0.0.1:5555 shell aa start -a MiuixLabAbility -b org.cy.qna`
  默认 `EntryAbility` 不受影响。
- 画面（全部由声明式节点构成）：真实学习页（`MiuixTopAppBar` + 目录 `MiuixIconButton`、`MiuixCard` 题卡/选项卡/解析卡、`MiuixDivider` 行分隔、`MiuixRadioButton`、`MiuixScroll`、底部 `MiuixPhoneBar` 学习操作胶囊）→ Sheet 打开时先画 scrim，回读 Sheet 区域做手绘玻璃底（60vp 材料模糊意图、`sheetFill` 着色、圆角/描边/顶部高光）；真实目录内容进入 Header 下方后回读 Header 带，做渐进模糊（32vp 最强、24vp overhang 近似），再画 Header 前景。Header 由节点构成标题、关闭按钮、搜索框。
- 交互：Sheet 打开时点击关闭按钮（38vp 命中区）或遮罩关闭；关闭后点击顶栏目录图标（44vp）打开。目录行点击调用 `model.focus(index)` 并关闭 Sheet；底部栏上一题/下一题/查看讲解与选项作答均走真实模型。点击事件由自绘节点树命中并消费，ArkUI 只处理 Canvas 的触摸事件。
- 搜索与目录窗口化：搜索框由复用组件 `MiuixSearchField` 组成；输入时用 `questionMatches` 实时过滤真实 173 题目录（无匹配显示空状态），聚焦时自绘边框变为主色。输入期间 Header 的渐进带使用固定修订键（`contentRevision='search-editing'`），失焦后按最终查询重算。为支持大题库，目录采用固定行高（104vp + 8vp gap）的窗口化：只构建可视区附近约 5–11 行，用顶部/底部 `MiuixSpacer` 保持总滚动高度；实测 173 题滚动时行位置无空洞/重叠。拖动目录时通过 `headerFrozen/headerFreezeOffset` 冻结 Header 带采样偏移，松手后解除并重算一次，修复此前每帧重算渐进模糊导致的≈160ms/帧。
- **学习页滚动与底栏**：学习页内容放在 `MiuixScroll` 中；解析较长时可滚动到底。滚动拖动期间底栏玻璃底保持缓存（实测直写≈8–9ms/帧），滚动结束/模型作答或换题后 `barRevision` 递增并离屏重建底栏。
- 滚动：初始列表 10 条题目；在 Header 下方拖动可纵向滚动，行滑入 Header 下方后被渐进带虚化。拖动期间 Header 修订键保持不变，热帧继续直写（实测 11–15ms/帧）；松手后 `onScrollEnd` 更新修订键，离屏重建一次 Header 渐进带（实测约 150–165ms），随后回到直写。拖动开始处如果落在标题/搜索区域，不会启动列表滚动，关闭与搜索仍走各自输入/点击路径；搜索文本真正变化时列表回到顶部。
- 实验帧：`captures/arkts/latest/miuix-canvas-lab-final.jpeg`（节点版打开）、`miuix-canvas-components-open.jpeg` / `miuix-canvas-components-study.jpeg` / `miuix-canvas-components-search.jpeg`、`miuix-canvas-library-banks.jpeg` / `miuix-canvas-library-favorites.jpeg` / `miuix-canvas-library-scroll.jpeg` / `miuix-canvas-library-search.jpeg`、`miuix-canvas-study-*.jpeg`、`miuix-app-*.jpeg`、`miuix-glass-*.jpeg`、`miuix-canvas-library-search-hits.jpeg`、`miuix-glass-iconbutton.jpeg`、`miuix-glass-tabs.jpeg`、`miuix-glass-dialog-buttons.jpeg`；根目录 `docs/miuix-canvas.md` 与本文件记录参数。
- 以 1280×2832、density 3.5 模拟器（Canvas 实际 1280×2597，`downsample=8`、2 次盒式模糊、3 层渐进）：
  - 说明：以下较早的耗时来自非窗口化模拟器与 Miuix Glass 材质化之前；材质化/阴影后的最新实测见本节末的“材质化后”条目，窗口化模拟器负载波动较大。
  - 首次打开 Sheet（无缓存）：base capture≈28ms、blur≈87ms、放大并裁成全分辨率蒙版位图≈81ms；header capture≈6ms、blur≈67ms、全分辨率构建≈19ms；整帧 render≈397ms。
  - 关闭 Sheet 后重绘：整帧 render≈20ms（旧离屏路径）。
  - 再次打开（全分辨率蒙版位图命中）：base 合成≈21ms、header 合成≈5ms；整帧 render≈80ms（旧离屏路径）。
  - **直写快路径**：适用范围为所有玻璃层缓存命中且无像素回读的帧。实测首次打开仍是离屏路径≈375ms（同时生成缓存）；关闭 Sheet 后直写≈**3ms**；再次打开 Sheet 直写≈**10ms**（base/header 缓存合成日志 0ms）；画面与离屏路径一致。
  - 输入框聚焦后继续输入（Header 修订键固定、缓存命中）每键重绘为直写 2–4ms；聚焦与失焦各触发一次 Header 带按新内容重算（离屏≈130–150ms）。
  - 玻璃对话框：首次打开整帧≈92ms（卡片区域 capture≈6ms、blur≈41ms、全分辨率位图构建与离屏整帧）；缓存命中后重开/聚焦/输入输入框为直写，整帧≈6–11ms，`MiuixDialog` 缓存合成≈0–1ms。
  - 玻璃菜单：首次打开离屏≈36–44ms（capture≈1–3ms、blur≈10–16ms + 整帧），命中后直写；“重命名 / 移除”点击后打开对应真实业务对话框。
  - 真实题库/收藏页：启动与数据到达后的离屏帧≈28–41ms；新建题单对话框首次打开≈72ms（键盘弹出后视口收缩重建≈102ms，继续输入直写≈2ms）；重命名对话框≈72ms、移除确认≈74ms（capture≈6–8ms、blur≈36–43ms）；真实创建/重命名/移除后模型发布新快照，底部玻璃栏重建≈34–38ms。
  - 真实学习页：首帧离屏≈41–45ms（底栏两处玻璃底）；作答/换题后的底栏重建≈39–54ms；学习页滚动拖动期间直写≈8–9ms/帧，松手后底栏重建≈47ms。
  - 真实目录（173 题窗口化）：首次打开≈311ms（base capture≈21ms/blur≈63ms/全分辨率≈70ms，header band capture≈12ms/blur≈49ms/全分辨率≈18ms，整帧离屏）；打开后滚动期间 base/header 缓存命中直写≈24–25ms/帧，松手后 Header 带重建一次≈170ms；聚焦搜索框/键盘 RESIZE 引起底图与 Header 重建≈131–263ms，之后的输入不重复整屏重算。
  - 统一应用：启动学习页离屏≈40–53ms；底部“学习→题库”切页≈31ms，题库“收藏”Tab 切换≈30–33ms；点选当前题库切回学习页≈44ms 且保留已作答状态；返回键从题库回学习页≈43ms；题库页新建题单玻璃对话框≈72ms（cache 命中后关闭/重开直写≈1ms）。
  - 底部玻璃手机栏：首次构建离屏≈60ms（导航胶囊 capture≈3ms/blur≈10ms，操作胶囊 capture≈1ms/blur≈3ms，余为整帧）；切 Tab/换选中项等背景变化后重建≈34–38ms；滚动拖动期间保持缓存直写≈3–4ms/帧，松手后离屏重建一次≈38ms；搜索输入期间直写≈1–2ms/键，失焦后重建。
  - 键盘 RESIZE：实验页与 Q-App 一样设置 `KeyboardAvoidMode.RESIZE`，键盘弹出后画布变矮，手机栏随之上移；底部玻璃栏因视口/几何变化离屏重建一次≈48ms，之后输入为直写。
  - 材质化后最新实测（窗口化模拟器，负载波动明显）：带 Float/Regular 阴影的底部玻璃栏首帧离屏≈90–158ms；学习页滚动热帧直写≈14–16ms/帧（阴影增加约 6–7ms/帧，无阴影时≈8–9ms）；菜单首开≈132ms（capture≈2ms/blur≈23ms）；对话框首开整帧≈101ms（capture≈7ms/blur≈46ms）；真实目录首开≈484ms，窗口模拟器高负载时曾到≈1115ms（base blur 115–236ms、base 全分辨率构建 74–227ms，均含新增色层/窗口负载），命中缓存后仍走直写。
  - 新 Glass 组件接入后：学习页首帧（顶栏玻璃按钮 + 两处底栏 + 阴影）≈90–140ms，题库页切页≈125ms（含分段标签/底栏首次构建与阴影），题库内标签切换的离屏帧≈62ms（其中两处底栏因 barRevision 重建；分段标签玻璃底用稳定键复用）；窗口化模拟器负载波动明显，这组数字用于对比而非硬阈值。
  - 列表滚动期间热帧直写 11–15ms/帧；每次拖动结束到 Header 渐进带重新算完约 150–165ms（离屏一次）。初次冷启动/离屏渲染耗时受模拟器负载影响，近期一次达到≈730ms，仍需预热与进一步降首帧。
  - 当前缓存分层：低分辨率模糊 `ImageData` → 低分辨率 `ImageBitmap` → 按圆角裁切的全分辨率蒙版 `ImageBitmap`；全分辨率位图合成时 1:1 绘制、不再缩放/裁剪。缓存 key 由调用方（`cacheKey`）保证底层场景、几何、深浅色、参数不变。
  - 剩余瓶颈：首次打开仍≈375ms–730ms（含低分辨率模糊、全分辨率蒙版构建；直写前必须有缓存）；拖动期间 Header 渐进带保持拖动开始时的缓存，松手才重算（为保持热帧直写），因此还没有随滚动实时虚化的增量算法；尚无通用滚动容器/惯性。下一步：预热玻璃底与 Header 缓存；把 Header 渐进带改为按滚动增量/分块采样，使滚动期间也能实时虚化并避免离屏整帧；建立自动回归断言与阈值。
  - 学习页真实数据实机验证：正确选项(蓝色实心圈) / 错误选项(红色 X + 浅红底) / 正确答案高亮 / 解析卡 / 查看与收起讲解 / 下一题；目录打开、滚动（173 题窗口化）、搜索“浮点”、点击结果聚焦题目均通过。底部玻璃栏、滚动后重建与头部冻结在真实目录中复测。
  - 题库真实搜索实机验证：搜索“浮点”显示真实命中行（标题·sample/题干/详情），点击跳转到学习页对应题目；搜索“的”产生多页结果并滚动、末尾出现“加载更多”（尚未点击该按钮做翻页实机走查）。
  - Miuix Glass 材质化后实机验证：学习页底栏（含阴影）、题库/收藏底栏、长按菜单（含阴影）、新建题单/重命名/移除对话框、题目目录 Sheet 均已重新截图核对；暗色主题与顶栏/输入框等 Glass 组件尚未验证。阴影的 alpha 烘焙修复后无透明/整页发白回归。
  - 新 Glass 组件实机验证：学习页顶栏目录按钮变为圆形玻璃按钮，点击仍打开目录 Sheet；题库页顶部“题库/收藏”轨道变为玻璃分段标签，选中指示器切换正常（截图 gw1/gw2/gw3）。移除确认对话框的取消/移除按钮为 tonal 半透明填充、移除仅红字；用遮罩取消后 T7 题单仍在。尚无惯性/回弹、自绘光标/选区与无障碍语义。
- 已确认只手绘实现，不调用系统模糊/材质/滤镜；代码里出现这些 API 只在注释中（说明禁用）。
- 复现方法见 `ArkTS/README.md` 的「纯 ArkTS 自绘 Miuix（开发中）」。

## 4. 下一阶段（按顺序）

1. 页面迁移：统一应用入口已建立，题库搜索命中已接真实数据；继续补完整“新建题单（选题/搜索/全选）”流程、导入结果与“加载更多”翻页的实机走查；迁移书签弹层、富文本样式、侧栏/宽屏与 `Index` 的平行翻页过渡。
2. 真实组件补全：继续 Miuix Glass 组件迁移——GlassTopAppBar 的滚动渐进玻璃顶栏、GlassTextField/搜索框（注意搜索框不进入渐进带采样）、GlassCard 填充、Glass 按压/指示器动画与 Sheet 头部玻璃按钮；再补 SidePanel、真实 Sheet/Dialog/Menu 进出场动画以及自绘光标/选区/无障碍语义。
3. 性能收尾：降低材质化后的首开成本（Sheet/Dialog 色层与全分辨率构建、阴影首次构建）、预热玻璃缓存、滚动时仅重算 Header 带；建立帧耗时回归断言与阈值（直写已落地）。
3. 组件迁移：`Surface`、`Card`、`Button`、`TextField`、`NavigationBar`、`Sheet`、`Popup`、侧栏等逐一改为自绘节点，并保留 ArkUI 文本输入/IME 与语义桥。
4. Q&A 页面切换：在功能对齐后把 `EntryAbility` 的旧页面切到新的自绘应用入口；旧 `miuix/` 作为对照保留到功能对齐；富文本/书签/侧栏/宽屏/搜索命中尚未迁移。
5. 验证、文档、推送与可复现的自动断言（禁止系统 blur API 的 grep 检查、性能门槛、关键截图）。
