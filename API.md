# ArkTS 核心层 API 说明（供 UI 使用）

核心层已完成：严格题库 JSON、UUID v7、SQLite 持久化、`StudyModel` 状态层。UI 只需消费状态和调用下列异步操作；**不要绕过状态层直接读写数据库**。完整业务规则见 `docs/porting-spec.md`。

## 1. 接入方式

```ts
import { common } from '@kit.AbilityKit';
import { getStudyModel } from '../state/QnaStore';
import { AppState, StudyModel } from '../state/StudyModel';

const model: StudyModel = getStudyModel(
  this.getUIContext().getHostContext() as common.UIAbilityContext
);
this.unsubscribe = model.subscribe((state: AppState): void => {
  this.state = state; // 直接放进 V1 @State 或 V2 @Local，快照不可变，整体替换
});
this.unsubscribeMessages = model.subscribeMessages((message: string): void => {
  promptAction.showToast({ message: message }); // toast 通道
});
model.start(); // 首次加载
// 页面销毁时取消两个订阅；EntryAbility.onDestroy 已调用 releaseStudyModel()
```

- **同一进程只能有一个 `StudyModel`**（relationalStore 不允许同进程重复打开同名库）。请使用 `getStudyModel(context)`；确需自建时用 `createStudyModel(context)` 并保证只创建一次。
- `subscribe` 会立即用当前快照回调一次；每次状态变化发布新的 `AppState`。`banks`、`study` 等对象都按不可变方式替换，V1/V2 均可可靠刷新。
- 除 `search` 外，所有操作内部捕获异常并转成 toast（已加载时）或 `loadError`（未加载时），完成并发布状态后 Promise 才 resolve，调用处不需要 try/catch。
- `search` 的错误会 reject（由 UI 决定忽略或提示）；返回空数组表示该页无结果，不是错误。
- 未加载时 `state.loaded=false`、`loadError=null` 显示加载态；失败后 `loadError` 为 `无法打开题库，请检查设备存储空间。`，点“重试”调用 `retry()`。重试会先发布 `loadError=null` 的加载态。
- 应用生命周期：`EntryAbility.onDestroy` 已调用 `releaseStudyModel()`；页面只取消订阅，不要关闭共享实例。

## 2. 状态

`AppState`：`loaded: boolean`、`loadError: string | null`、`study: Study | null`、`banks: Bank[]`。

- `study === null`：无 current；空库或仅剩空题库/空题单时出现。`banks` 始终是完整目录（按 id 升序）；`study` 非空时 `study.banks` 即最新目录。
- `study.bank`：当前题库/题单（`isList` 区分）；`study.items`：按题目 UUID 升序；`study.position`：当前题下标；`study.current`：当前 `Item`；`study.answer`：`null` 未作答、`-1` 已揭示、`>=0` 用户选项下标。
- `Item.saved`：是否在任一题单中（`listIds.size > 0`）。

## 3. 操作（全部返回 Promise）

| 方法 | 行为 / 注意 |
| --- | --- |
| `start()` | 首次加载（亦可重复调用/用于重试，等价于 `retry()`） |
| `retry()` | 加载失败后重试 |
| `select(id)` | 设为 active 并恢复其进度。**UI 必须先判断 `bank.size > 0` 再调用**；空项点击应无效果。失败 toast：`无法打开这个题库。` |
| `search(query, after = 0)` | 题库搜索一页（≤64 条，`SEARCH_PAGE_SIZE`）。`query` 内部 trim；空白直接返回 `[]`。下一页传上一页最后一条的 `SearchHit.cursor`；一页不足 64 条即加载完。返回 `SearchHit { bankId, id, heading, stem, detail, cursor }`，来源与 `detail` 已按规格算好。失败 reject。 |
| `openQuestion(bankId, id)` | 从搜索结果打开题目：必要时切换 active bank，再定位题目并切到学习页（页面切换由 UI 做）。目标题非该库当前题时清空作答并持久化；目标是当前题时保留作答。目标不存在/已移除时 toast `无法打开这道题。`，状态与 active 保持原样。 |
| `createList(name, ids)` | 创建题单（`name` 内部 trim，**空白名称 UI 必须禁用创建**）；不切换 active/study，不自动选中；`ids` 为要加入的题目 id 列表（可空）。当前题加入后 `saved` 立即变 true。失败 toast：`未能创建题单。` |
| `rename(id, name)` | 重命名（内部 trim）；立即刷新目录。失败 toast：`重命名失败。` |
| `remove(id)` | 移除题库/题单；联动规则（active fallback、清理无引用题目/选项）在数据层完成并发布。失败 toast：`未能移除题库。` |
| `toggleList(listId)` | 在当前题上切换某题单成员（书签菜单）；完成后重新加载 study 与目录。失败 toast：`未能保存收藏。` |
| `respond(choice)` | 记录作答：选项下标 `0..n-1`，查看讲解传 `-1`。权限/禁点由 UI 控制。失败 toast：`未能保存学习进度。` |
| `focus(index)` | 翻到指定下标并**清空作答**（切题、收起讲解 `focus(study.position)` 都用它）。下一题：`focus((position + 1) % bank.size)`（末题回绕）；上一题：`position > 0` 时 `focus(position - 1)`。失败 toast：`未能保存学习进度。` |
| `focusById(id)` | 按 id 定位（等价 `focus` 的按 id 版本）。 |
| `importBank(name, read)` | `read: () => Promise<string>` 返回文件文本。`name` 为 `null`/trim 后为空时自动命名（未命名题库 / 未命名题库 2…）。成功 toast `已将 N 道题导入「name」` 并激活新题库；JSON/读取失败 toast 对应错误文案，且不改动数据与选中状态。**pick/picker 与文件名预填由 UI 完成**（见 §5）。 |
| `exportBank(id, write)` | `write: (json: string) => Promise<void>` 写文件。导出任意题库/题单不切换进度；成功 toast `题库已导出`；失败 toast `导出失败，请检查文件写入权限。` |
| `close()` | 仅自建实例时使用；共享实例用 `releaseStudyModel()`。 |

失败 fallback 文案：`导入失败，请检查文件是否可读。`（读取失败/非校验类错误）、`导出失败，请检查文件写入权限。`、`未能保存学习进度。`、`未能保存收藏。`、`无法打开这个题库。`、`无法打开这道题。`、`未能创建题单。`、`未能移除题库。`、`重命名失败。`、`无法打开题库，请检查设备存储空间。`（首次加载失败进入 `loadError`）。题库 JSON 校验失败直接使用校验文案（如 `数组第 1 项的题型不支持，目前仅支持单选题。`）。

UI 需要自行处理的页面/交互规则（参考实现行为）：

- 导入成功：若导入前 `study === null` 且手机停在题库页，应自动回学习页；导入前已有题库则停留在当前页。可在调用前记录 `wasEmpty = model.study === null`，成功后据此导航。
- 手机从题库/收藏页 `select` 成功后切到学习页；从搜索结果 `openQuestion`（手机）切到学习页。
- 搜索状态不持久化；导入/创建题单前清空搜索（分组切换不清空）；输入时同时过滤名称与触发题目搜索。
- 选项/讲解标题、A/B/C 字母、Markdown/LaTeX 渲染、图标、响应式布局、页面动画均为 UI 层职责。
- 查看讲解：`respond(-1)`；收起讲解：`focus(study.position)`；选中选项：`respond(index)`；已作答后禁止改选。
- 目录跳转用 `focus(index)`（相同 index 清空作答并回到顶部由 UI 滚动处理）；点击目录中当前题可只关闭目录，不调用操作。
- 空题单/空题库不调用 `select`；空白题单名称不调用 `createList`；`rename` 空白名称不保存。

## 4. 纯函数与模型（`model/Models.ets`、`model/QuestionFile.ets`）

- 目录/新建题单搜索（对 `study.items` 本地过滤）：`normalizeQuery(text)` 取 trim 后查询；`questionMatches(question, query)`（需传 trim 后 query）；`questionMatchDetail(question, query)` 返回详例行；`questionHeading(question)`（空白 topic 返回 `单选题`，不 trim）。空查询显示全部，不显示“全部”筛选。
- `excerpt(text, query)`、`SEARCH_PAGE_SIZE`、`SINGLE_CHOICE_LABEL` 可按需使用。
- `QuestionFile.read(source)` / `QuestionFile.write(questions)`：严格校验与导出（4 空格缩进、省略默认字段、不写 id）。UI 不需要直接调用（`importBank`/`exportBank` 已封装），测试与工具可用。
- `Option`、`Question`、`Bank`、`Item`、`Study`、`SearchHit` 为普通类；`Study.focus(index)`、`Study.focusById(id)`、`Study.respond(choice)` 返回新对象。
- `questionMatchDetail` 与题库搜索 `SearchHit.detail` 均按规格；正常界面直接用现成结果即可。

## 5. 导入/导出流程（UI 负责文件选择与读写）

1. 导入：打开 `@kit.CoreFileKit` 的 `picker.DocumentViewPicker`（`DocumentSelectOptions.fileSuffixFilters` 选 `.json`），拿到 URI；用文件名（去掉 `.json`，不区分大小写）预填名称输入框。**确认前不读取文件内容**。
2. 取消：丢弃 URI，不调用 `importBank`。确认：调用 `model.importBank(inputText, async () => 读取 URI 文本)`；名称留空传 `''` 或 `null` 均可自动命名。读取失败、JSON 校验失败、成功 toast 都由模型发出。
3. 导出：打开 `DocumentViewPicker.save` 获取目标 URI（取消则不调用）；调用 `model.exportBank(bank.id, async (json) => 写入 URI)`。成功后 toast 由模型发出；导出不切换当前题。
4. 文件读写用 `@kit.CoreFileKit` 的 `fileIo`（如 `fileIo.openSync(uri, ...)` + 读写/关闭）；picker/IO 属 UI 层，本核心包未包含。

## 6. 验证方式

- 纯核心与数据层：`source /home/cy/OHOS/env.sh && node scripts/test-core.mjs` → 36 项全部通过（用 `node:sqlite` 执行真实 `Library`/`StudyModel`；见 `test/`）。
- 设备 API 26 模拟器：临时设备自测覆盖 import/respond/focus/createList/select/toggleList/search/rename/export/openQuestion/remove 共 12 项全部 PASS；杀掉重启后恢复题库、当前题与作答（测试页已移除，最终包为空库占位页）。
- 构建：`source /home/cy/OHOS/env.sh && ohpm install --all && hvigorw --mode module -p product=default -p module=entry@default -p buildMode=debug assembleHap --no-daemon`。
