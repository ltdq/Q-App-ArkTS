import { common } from '@kit.AbilityKit';
import { KeyboardAvoidMode, display, window } from '@kit.ArkUI';
import { picker, fileIo } from '@kit.CoreFileKit';
import { buffer } from '@kit.ArkTS';
import { getStudyModel } from '../state/QnaStore';
import { AppState, StudyModel } from '../state/StudyModel';
import { Bank, containsIgnoreCase, Question, questionHeading, SEARCH_PAGE_SIZE, SearchHit, Study } from '../model/Models';
import { MiuixAppTokens, MiuixColors, MiuixDurations, MiuixGlass, MiuixShape, MiuixSizes, MiuixSpacing, MiuixSprings, MiuixTypography } from '../miuix/MiuixTokens';
import { clampNumber, lerpNumber, miuixCurve, miuixGlassStroke, miuixShadow } from '../miuix/MiuixTheme';
import { MiuixButtonRole, MiuixDialogButton, MiuixFloatingToolbar } from '../miuix/MiuixBasic';
import { MiuixPopup } from '../miuix/MiuixOverlay';
import { miuixNavPageCurve, miuixNavSharedCurve } from '../miuix/MiuixNav';
import { RectVp, lengthToVp } from '../util/Geometry';
import { richPlainText } from '../util/RichTextParser';
import { LessonPage } from '../components/LessonPage';
import { LessonActions } from '../components/LessonActions';
import { PhoneBar } from '../components/PhoneBar';
import { LibraryPage } from '../components/LibraryPage';
import { Sidebar } from '../components/Sidebar';
import { DirectorySheet } from '../components/DirectorySheet';
import { ImportDialog, NewListDialog, RemoveDialog, RenameDialog } from '../components/Dialogs';
import { CreateListSheet } from '../components/CreateListSheet';
import { BankMenuContent, BookmarkMenuContent } from '../components/Menus';

enum DialogKind {
  None,
  Rename,
  Remove,
  Import,
  NewListBookmark,
  NewListEmpty
}

const DIRECTORY_FACE_GAP: number = 6;

const BOOKMARK_POPUP_WIDTH: number = 236;
const BANK_MENU_POPUP_WIDTH: number = 224;
const BOOKMARK_ROW_HEIGHT: number = 48;
const BANK_MENU_ESTIMATED_HEIGHT: number = 160;
const CREATE_LIST_SHEET_MAX_WIDTH: number = 560;
const BOOKMARK_ITEM_WIDTH: number = 44;
const BOOKMARK_GAP: number = 8;

@Entry
@Component
struct Index {
  @State private app: AppState = new AppState(false, null, null, []);
  @State private winW: number = 0;
  @State private winH: number = 0;
  @State private rootX: number = 0;
  @State private rootY: number = 0;
  @State private safeTop: number = 0;
  @State private safeBottom: number = 0;
  @State private safeLeft: number = 0;
  @State private safeRight: number = 0;
  @State private wide: boolean = false;
  @State private page: number = 0;
  @State private pagerQ: number = 0;
  @State private libTab: number = 0;
  @State private libQuery: string = '';
  @State private hits: SearchHit[] = [];
  @State private hitsDone: boolean = true;
  @State private hitsLoading: boolean = false;
  @State private panelExpanded: boolean = true;
  @State private panelProgress: number = 1;
  @State private banksOpen: boolean = true;
  @State private favsOpen: boolean = true;
  @State private directoryOpen: boolean = false;
  @State private bookmarkOpen: boolean = false;
  @State private bookmarkListsOpen: boolean = false;
  @State private bankMenuOpen: boolean = false;
  @State private bankMenuTargetId: string = '';
  @State private bankMenuName: string = '';
  @State private bankMenuIsList: boolean = false;
  @State private bankMenuSize: number = 0;
  @State private bankMenuAnchor: RectVp = new RectVp();
  @State private dialogKind: DialogKind = DialogKind.None;
  @State private dialogBankId: string = '';
  @State private dialogBankName: string = '';
  @State private dialogBankIsList: boolean = false;
  @State private importInitialName: string = '';
  @State private createListOpen: boolean = false;
  @State private directoryClosing: boolean = false;
  @State private createListClosing: boolean = false;
  // 目录当前题内容 ↔ 目录当前行内容 morph（克隆层在 Sheet 之上；打开/关闭用 directoryOpen/directoryClose 弹簧）
  @State private morphActive: boolean = false;
  @State private morphHeading: string = '';
  @State private morphStem: string = '';
  @State private morphX: number = 0;
  @State private morphY: number = 0;
  @State private morphW: number = 0;
  @State private morphFont: number = MiuixAppTokens.questionStemFontSize;
  @State private morphLine: number = MiuixAppTokens.questionStemFontSize * MiuixAppTokens.richTextLineHeightMultiplier;
  @State private morphGap: number = MiuixSpacing.listRowGap;
  @State private morphStemLines: number = 2;
  @State private morphCurrentAlpha: number = 0;
  // 整卡克隆外框（学习页题卡 bounds → 目录当前行整卡 bounds）
  @State private morphCardX: number = 0;
  @State private morphCardY: number = 0;
  @State private morphCardW: number = 0;
  @State private morphCardH: number = 0;
  @State private hideLessonFace: boolean = false;
  @State private hideDirectoryContent: boolean = false;
  @State private hideLessonCard: boolean = false;
  @State private hideDirectoryCard: boolean = false;
  // Kotlin cards：目录打开 1→0 / 关闭 0→1（Linear tween 230ms 未答 / 310ms 已答）
  @State private cardsProgress: number = 1;
  // 目录非当前行让位/淡入进度（0 收拢隐藏 → 1 自然位置全显）
  @State private directoryRowProgress: number = 0;
  // 共享元素飞行层：题库名（双层 Text 交叉淡化 + 真实元素矩形）与搜索题干（单克隆）各自独立。
  @State private flightActive: boolean = false;
  @State private flightText: string = '';
  @State private flightX: number = 0;
  @State private flightY: number = 0;
  @State private flightScale: number = 1;
  @State private flightTargetX: number = 0;
  @State private flightTargetY: number = 0;
  @State private flightTargetScale: number = 1;
  @State private flightWidth: number = 120;
  @State private nameFlight: boolean = false;
  @State private nameDrag: boolean = false;
  @State private nameT: number = 0;
  @State private nameText: string = '';
  @State private nameAX: number = 0;
  @State private nameAY: number = 0;
  @State private nameAW: number = 0;
  @State private nameBX: number = 0;
  @State private nameBY: number = 0;
  @State private nameBW: number = 0;
  @State private nameStyleA: number = 0;
  @State private nameStyleB: number = 0;
  @State private hideBankId: string = '';
  @State private hideHitId: string = '';
  @State private hideLessonTitle: boolean = false;
  @State private hideLessonStem: boolean = false;
  @State private suppressLessonNav: boolean = false;
  private flightSeq: number = 0;
  private flightFromPager: boolean = false;
  private nameSeq: number = 0;
  private nameFromPager: boolean = false;
  private pendingImportUri: string = '';
  private searchSeq: number = 0;
  private pagerDragStart: number = 0;
  private pagerDragStartPage: number = 0;
  private lessonFaceRect: RectVp = new RectVp();
  private lessonFaceValid: boolean = false;
  private lessonCardRect: RectVp = new RectVp();
  private lessonCardValid: boolean = false;
  private directoryFaceRect: RectVp = new RectVp();
  private directoryFaceValid: boolean = false;
  private directoryCardRect: RectVp = new RectVp();
  private directoryCardValid: boolean = false;
  private directoryRowsShown: boolean = false;
  private directoryMorphDone: boolean = false;
  private morphSeq: number = 0;
  // 真实元素静止布局矩形（onAreaChange globalPosition 不含祖先 translate）：活动行名 Text 与顶栏标题 Text。
  private activeRowId: string = '';
  private activeRowRect: RectVp = new RectVp();
  private titleRect: RectVp = new RectVp();
  private titleRectValid: boolean = false;
  private model: StudyModel | null = null;
  private unsubscribe: (() => void) | null = null;
  private unsubscribeMessages: (() => void) | null = null;
  private windowRef: window.Window | null = null;
  private avoidListener: ((options: window.AvoidAreaOptions) => void) | null = null;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE);
    const model = getStudyModel(context);
    this.model = model;
    this.unsubscribe = model.subscribe((state: AppState): void => {
      this.onState(state);
    });
    this.unsubscribeMessages = model.subscribeMessages((message: string): void => {
      this.getUIContext().getPromptAction().showToast({ message: message, duration: 2600 });
    });
    this.initSafeAreas(context);
    model.start();
  }

  aboutToDisappear(): void {
    if (this.unsubscribe !== null) {
      this.unsubscribe();
      this.unsubscribe = null;
    }
    if (this.unsubscribeMessages !== null) {
      this.unsubscribeMessages();
      this.unsubscribeMessages = null;
    }
    this.model = null;
    this.releaseSafeAreas();
  }

  // 沉浸式布局下页面从屏幕 (0,0) 开始铺满全屏；从窗口避让区读取状态栏/手势条安全区并随旋转更新。
  private initSafeAreas(context: common.UIAbilityContext): void {
    window.getLastWindow(context).then((win: window.Window): void => {
      this.windowRef = win;
      this.avoidListener = (options: window.AvoidAreaOptions): void => {
        this.refreshSafeAreas(win);
      };
      try {
        win.on('avoidAreaChange', this.avoidListener);
      } catch (error) {
      }
      this.refreshSafeAreas(win);
    }).catch((): void => {
    });
  }

  private releaseSafeAreas(): void {
    const win = this.windowRef;
    const listener = this.avoidListener;
    this.windowRef = null;
    this.avoidListener = null;
    if (win !== null && listener !== null) {
      try {
        win.off('avoidAreaChange', listener);
      } catch (error) {
      }
    }
  }

  private refreshSafeAreas(win: window.Window): void {
    try {
      const density = display.getDefaultDisplaySync().densityPixels;
      if (density <= 0) {
        return;
      }
      const system = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      const cutout = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_CUTOUT);
      const indicator = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
      const top = Math.max(system.topRect.height, cutout.topRect.height, indicator.topRect.height) / density;
      const bottom = Math.max(system.bottomRect.height, cutout.bottomRect.height, indicator.bottomRect.height) / density;
      const left = Math.max(system.leftRect.width, cutout.leftRect.width, indicator.leftRect.width) / density;
      const right = Math.max(system.rightRect.width, cutout.rightRect.width, indicator.rightRect.width) / density;
      if (Math.abs(top - this.safeTop) > 0.01) {
        this.safeTop = top;
      }
      if (Math.abs(bottom - this.safeBottom) > 0.01) {
        this.safeBottom = bottom;
      }
      if (Math.abs(left - this.safeLeft) > 0.01) {
        this.safeLeft = left;
      }
      if (Math.abs(right - this.safeRight) > 0.01) {
        this.safeRight = right;
      }
    } catch (error) {
    }
  }

  onBackPress(): boolean {
    if (this.dialogKind !== DialogKind.None) {
      this.closeDialog();
      return true;
    }
    if (this.createListOpen) {
      this.closeCreateList();
      return true;
    }
    if (this.directoryOpen) {
      this.closeDirectory();
      return true;
    }
    if (this.bookmarkOpen) {
      this.bookmarkOpen = false;
      return true;
    }
    if (this.bankMenuOpen) {
      this.bankMenuOpen = false;
      return true;
    }
    if (!this.wide && this.page === 1) {
      this.goPhonePage(0);
      return true;
    }
    return false;
  }

  private onState(state: AppState): void {
    const previous = this.app;
    this.app = state;
    if (previous.banks !== state.banks) {
      this.restartSearch();
    }
    if (!state.loaded) {
      return;
    }
    if (!this.wide && this.flightActive && !this.nameFlight && state.study !== null) {
      // 搜索结果命中另一题库时，飞行期间隐藏切换后当前题库行的名称，避免与学习页标题同时出现。
      this.hideBankId = state.study.bank.id;
    }
    if (this.wide) {
      if (!this.nameFlight && !this.flightActive && !this.nameDrag) {
        this.applyRestHides();
      }
      return;
    }
    const wasLoaded = previous.loaded;
    const wasEmpty = previous.study === null;
    const isEmpty = state.study === null;
    if (isEmpty && (!wasLoaded || !wasEmpty)) {
      this.goPhonePage(1);
    } else if (!isEmpty && wasLoaded && wasEmpty) {
      this.goPhonePage(0);
    }
    if (!this.nameFlight && !this.flightActive && !this.nameDrag) {
      this.applyRestHides();
    }
  }

  private onRootAreaChange(area: Area): void {
    const width = lengthToVp(area.width);
    const height = lengthToVp(area.height);
    this.rootX = lengthToVp(area.globalPosition.x);
    this.rootY = lengthToVp(area.globalPosition.y);
    if (this.windowRef !== null) {
      this.refreshSafeAreas(this.windowRef);
    }
    if (Math.abs(height - this.winH) > 0.01) {
      this.winH = height;
    }
    if (Math.abs(width - this.winW) > 0.01) {
      const wasWide = this.wide;
      const nowWide = width >= MiuixAppTokens.wideBreakpoint;
      this.winW = width;
      this.wide = nowWide;
      if (nowWide !== wasWide) {
        this.closeAllOverlays();
        if (nowWide) {
          this.page = 0;
          this.panelProgress = this.panelExpanded ? 1 : 0;
        } else {
          this.page = this.app.study === null ? 1 : 0;
        }
        this.pagerQ = this.page;
        if (this.nameFlight || this.nameDrag) {
          this.abortNameFlight();
        }
        if (this.flightActive) {
          this.abortStemFlight();
        }
        this.applyRestHides();
      }
    }
  }

  private closeAllOverlays(): void {
    // 旋转/断点切换：目录与创建题单仍走 Sheet 收起动画（不触发目录 morph），结束回调后再卸载。
    this.abortDirectoryMorph();
    if (this.directoryOpen && !this.directoryClosing) {
      this.directoryClosing = true;
    }
    if (this.directoryOpen) {
      this.directoryRowProgress = 0;
      this.directoryRowsShown = false;
      this.cardsProgress = 1;
    }
    if (this.createListOpen && !this.createListClosing) {
      this.createListClosing = true;
    }
    this.bookmarkOpen = false;
    this.bankMenuOpen = false;
    this.closeDialog();
  }

  private goPhonePage(index: number): void {
    if (this.wide || this.page === index) {
      return;
    }
    this.page = index;
    this.getUIContext().getFocusController().clearFocus();
    if (this.nameFlight && this.nameFromPager) {
      this.abortNameFlight();
    }
    if (this.flightActive && this.flightFromPager) {
      this.abortStemFlight();
    }
    // inLibrary 变化（底部导航/返回键/搜索跳题）驱动当前题库名 ↔ 学习页顶栏标题的共享飞行。
    const started = !this.nameFlight && this.startPagerBankFlight(index);
    if (!started && !this.nameFlight) {
      // 目标行不可见/无学习会话：保持单份真实元素（只显示新页对应的一份）。
      this.applyPagerStemHides(index);
      this.applyDragHides(index);
    }
    // 平行式整宽切换（对齐 Kotlin HorizontalPager）：两页同时平移，学习页 x=-W*q、题库页 x=W*(1-q)。
    // 程序化切页弹簧用 MiuixSprings.page (0.24, 0.95)；共享飞行用 shared (0.29, 0.94) 同时启动。
    this.getUIContext().animateTo({
      curve: miuixNavPageCurve(),
      onFinish: () => {
        if (!this.nameFlight && !this.flightActive && !this.nameDrag) {
          this.applyRestHides();
        }
      }
    }, () => {
      this.pagerQ = index;
    });
    if (started) {
      this.launchNameFlight(1);
    }
  }

  private overlayOpen(): boolean {
    return this.directoryOpen || this.directoryClosing || this.bookmarkOpen || this.bankMenuOpen ||
      this.createListOpen || this.createListClosing || this.morphActive || this.dialogKind !== DialogKind.None;
  }

  // ---- 搜索 ----

  private onLibraryQuery(value: string): void {
    this.libQuery = value;
    this.restartSearch();
  }

  private clearLibraryQuery(): void {
    this.libQuery = '';
    this.restartSearch();
  }

  private clearLibrarySearch(): void {
    if (this.libQuery.length > 0) {
      this.libQuery = '';
    }
    this.restartSearch();
  }

  private restartSearch(): void {
    this.searchSeq++;
    const seq = this.searchSeq;
    const query = this.libQuery.trim();
    this.hits = [];
    this.hitsLoading = false;
    this.hitsDone = query.length === 0;
    const model = this.model;
    if (query.length === 0 || model === null) {
      return;
    }
    this.hitsLoading = true;
    model.search(query, 0).then((page: SearchHit[]): void => {
      if (seq !== this.searchSeq) {
        return;
      }
      this.hits = page;
      this.hitsDone = page.length < SEARCH_PAGE_SIZE;
      this.hitsLoading = false;
    }).catch((): void => {
      if (seq !== this.searchSeq) {
        return;
      }
      this.hitsLoading = false;
      this.hitsDone = true;
    });
  }

  private loadMoreSearch(): void {
    const query = this.libQuery.trim();
    const model = this.model;
    if (query.length === 0 || this.hitsDone || this.hitsLoading || model === null) {
      return;
    }
    const seq = this.searchSeq;
    const after = this.hits.length > 0 ? this.hits[this.hits.length - 1].cursor : 0;
    this.hitsLoading = true;
    model.search(query, after).then((page: SearchHit[]): void => {
      if (seq !== this.searchSeq) {
        return;
      }
      this.hits = this.hits.concat(page);
      this.hitsDone = page.length < SEARCH_PAGE_SIZE;
      this.hitsLoading = false;
    }).catch((): void => {
      if (seq !== this.searchSeq) {
        return;
      }
      this.hitsLoading = false;
      this.hitsDone = true;
    });
  }

  // ---- 选择/跳转 ----

  private hasCurrentHit(): boolean {
    const study = this.app.study;
    if (study === null || study.items.length === 0) {
      return false;
    }
    const id = study.items[study.position].id;
    for (let i = 0; i < this.hits.length; i++) {
      if (this.hits[i].id === id) {
        return true;
      }
    }
    return false;
  }

  private currentStudyItemId(): string {
    const study = this.app.study;
    if (study === null || study.items.length === 0) {
      return '';
    }
    return study.items[study.position].id;
  }

  // 静止态只保留当前页的真实共享元素（题库名部分）。
  private applyNameRestHides(): void {
    const study = this.app.study;
    if (this.wide || study === null) {
      this.hideBankId = '';
      this.hideLessonTitle = false;
      return;
    }
    if (this.page === 1) {
      this.hideBankId = '';
      this.hideLessonTitle = true;
    } else {
      this.hideBankId = study.bank.id;
      this.hideLessonTitle = false;
    }
  }

  // 静止态只保留当前页指示的真实题干（搜索命中存在时，题库页显示命中题干、学习页隐藏题干）。
  private applyStemRestHides(): void {
    this.hideHitId = '';
    this.hideLessonStem = !this.wide && this.page === 1 && this.app.study !== null && this.hasCurrentHit();
  }

  private applyRestHides(): void {
    this.applyNameRestHides();
    this.applyStemRestHides();
    this.suppressLessonNav = false;
  }

  // ---- 题库名共享元素（双层 Text 交叉淡化 + 真实元素矩形，无公式落点） ----

  private onLessonTitleRect(rect: RectVp): void {
    this.titleRect = new RectVp(rect.x, rect.y, rect.w, rect.h);
    this.titleRectValid = rect.w > 0 && rect.h > 0;
  }

  private withTitleFallbackWidth(): number {
    return Math.max(80, this.winW - this.safeLeft - this.safeRight - 2 * MiuixSpacing.topBarHorizontal -
      MiuixSizes.topAppBarButton * 2 - 16);
  }

  private titleRectForFlight(): RectVp {
    if (this.titleRectValid) {
      return this.titleRect;
    }
    const titleLine = MiuixTypography.title3.size * 1.4;
    return new RectVp(this.safeLeft + MiuixSpacing.topBarHorizontal,
      this.safeTop + (MiuixSizes.topAppBarButton - titleLine) / 2,
      this.withTitleFallbackWidth(), titleLine);
  }

  private onLibraryActiveRowRect(bankId: string, rect: RectVp): void {
    this.activeRowId = bankId;
    this.activeRowRect = new RectVp(rect.x, rect.y, rect.w, rect.h);
  }

  // 当前题库/题单行必须正在题库页渲染（tab/搜索匹配）且名称中心落在列表可视范围内，否则降级。
  private activeRowRectForFlight(): RectVp | null {
    const study = this.app.study;
    if (study === null) {
      return null;
    }
    const bank = study.bank;
    if (this.activeRowId !== bank.id) {
      return null;
    }
    const q = this.libQuery.trim();
    if (q.length > 0 && !containsIgnoreCase(bank.name, q)) {
      return null;
    }
    if (this.libTab === 0 && bank.isList) {
      return null;
    }
    if (this.libTab === 1 && !bank.isList) {
      return null;
    }
    const rect = this.activeRowRect;
    if (rect.w <= 0 || rect.h <= 0) {
      return null;
    }
    const searchHeight = 46;
    const tabsHeight = 46;
    const listTop = this.safeTop + MiuixSpacing.pageTop + searchHeight + MiuixSpacing.cardGap + tabsHeight +
      MiuixSpacing.cardGap;
    const listBottom = this.winH - this.safeBottom - MiuixAppTokens.phoneActionHeight - MiuixSpacing.bottomBarVertical;
    const centerY = rect.y + rect.h / 2;
    if (centerY < listTop || centerY > listBottom) {
      return null;
    }
    return rect;
  }

  // 克隆进度 0..1（弹簧可能轻微过冲，渲染统一 clamp）。
  private nameProgress(): number {
    return clampNumber(this.nameT, 0, 1);
  }

  private nameFontSize(style: number): number {
    return style === 0 ? MiuixTypography.title3.size : MiuixTypography.body1.size;
  }

  private nameFontWeight(style: number): FontWeight {
    return style === 0 ? FontWeight.Medium : FontWeight.Normal;
  }

  private nameFontColor(style: number): ResourceColor {
    if (style === 1) {
      return MiuixColors.primary;
    }
    return MiuixColors.onSurface;
  }

  private nameLayerX(): number {
    const t = this.nameProgress();
    return lerpNumber(this.nameAX, this.nameBX, t);
  }

  private nameLayerY(): number {
    const t = this.nameProgress();
    return lerpNumber(this.nameAY, this.nameBY, t);
  }

  private nameLayerW(): number {
    const t = this.nameProgress();
    return lerpNumber(this.nameAW, this.nameBW, t);
  }

  // 行名 → 顶栏标题：A = 真实行名 Text（当前项 primary 蓝/普通字重 16，或非当前 onSurface），B = 顶栏标题（onSurface Medium 20）。
  private beginRowToTitleNameFlight(bank: Bank, nameRect: RectVp, sourceActive: boolean, suppressNav: boolean): boolean {
    if (nameRect.w <= 0 || nameRect.h <= 0) {
      return false;
    }
    const title = this.titleRectForFlight();
    this.nameSeq++;
    this.nameDrag = false;
    this.nameFromPager = false;
    this.nameText = bank.name;
    this.nameAX = nameRect.x;
    this.nameAY = nameRect.y;
    this.nameAW = nameRect.w;
    this.nameBX = title.x;
    this.nameBY = title.y;
    this.nameBW = title.w;
    this.nameStyleA = sourceActive ? 1 : 2;
    this.nameStyleB = 0;
    this.nameT = 0;
    this.hideBankId = bank.id;
    this.hideLessonTitle = true;
    this.suppressLessonNav = suppressNav;
    this.nameFlight = true;
    return true;
  }

  // 学习页顶栏标题 → 活动题库/题单行名：A = 标题，B = 行名（当前项恒为 primary 蓝/普通字重）。
  private beginTitleToRowNameFlight(bank: Bank, nameRect: RectVp): boolean {
    if (nameRect.w <= 0 || nameRect.h <= 0) {
      return false;
    }
    const title = this.titleRectForFlight();
    this.nameSeq++;
    this.nameDrag = false;
    this.nameFromPager = true;
    this.nameText = bank.name;
    this.nameAX = title.x;
    this.nameAY = title.y;
    this.nameAW = title.w;
    this.nameBX = nameRect.x;
    this.nameBY = nameRect.y;
    this.nameBW = nameRect.w;
    this.nameStyleA = 0;
    this.nameStyleB = 1;
    this.nameT = 0;
    this.hideBankId = bank.id;
    this.hideLessonTitle = true;
    this.suppressLessonNav = false;
    this.nameFlight = true;
    return true;
  }

  // 点行选择题库：来源为点击行名（当前项蓝色/非当前 onSurface），目标为顶栏标题；隐藏两处真实元素仅留克隆。
  private beginBankFlight(bank: Bank, nameRect: RectVp, sourceActive: boolean): boolean {
    return this.beginRowToTitleNameFlight(bank, nameRect, sourceActive, true);
  }

  // 同帧批量切换：揭示目标真实元素（已按真实 onAreaChange 矩形与最终样式渲染）并移除克隆；
  // 两个状态在同一同步回调内更新，ArkUI 合并到一次布局绘制，交接瞬间只存在一个元素（无重叠加重/无错位/无变色）。
  private settleNameFlight(seq: number): void {
    if (seq !== this.nameSeq) {
      return;
    }
    this.applyNameRestHides();
    this.nameFlight = false;
    this.nameDrag = false;
    this.nameFromPager = false;
    this.suppressLessonNav = false;
  }

  private launchNameFlight(targetT: number): void {
    const seq = this.nameSeq;
    this.getUIContext().animateTo({
      curve: miuixNavSharedCurve(),
      onFinish: () => {
        this.settleNameFlight(seq);
      }
    }, () => {
      this.nameT = targetT;
    });
  }

  private abortNameFlight(): void {
    this.nameSeq++;
    this.nameFlight = false;
    this.nameDrag = false;
    this.nameFromPager = false;
    this.applyNameRestHides();
  }

  // ---- 搜索结果题干共享元素（保持既有单层缩放克隆；交接同样先显示目标再移除克隆） ----

  private revealStemTarget(): void {
    this.applyStemRestHides();
  }

  // 同帧揭示目标真实题干并移除克隆（单元素交接）。
  private settleStemFlight(seq: number): void {
    if (seq !== this.flightSeq) {
      return;
    }
    this.revealStemTarget();
    this.flightActive = false;
    this.flightFromPager = false;
    this.suppressLessonNav = false;
  }

  private launchStemFlight(): void {
    const seq = this.flightSeq;
    this.getUIContext().animateTo({
      curve: miuixNavSharedCurve(),
      onFinish: () => {
        this.settleStemFlight(seq);
      }
    }, () => {
      this.flightX = this.flightTargetX;
      this.flightY = this.flightTargetY;
      this.flightScale = this.flightTargetScale;
    });
  }

  private abortStemFlight(): void {
    this.flightSeq++;
    this.flightActive = false;
    this.flightFromPager = false;
    this.applyStemRestHides();
  }

  // 源：搜索结果行题干预览；目标：学习页题干（16pt 预览 → 22pt 正文，缩放系数 16/22）。
  private beginStemFlight(hit: SearchHit, rect: RectVp): void {
    this.flightSeq++;
    const available = Math.max(0, this.winW - this.safeLeft - this.safeRight);
    const centered = Math.max(0, (available - MiuixAppTokens.bodyMaxWidth) / 2);
    const targetX = this.safeLeft + centered + MiuixSpacing.pageHorizontal + MiuixSpacing.cardPaddingHorizontal;
    const targetY = this.safeTop + MiuixSizes.topAppBarButton + MiuixSpacing.cardGap + MiuixSpacing.cardPaddingTop +
      20 + MiuixSpacing.listRowGap;
    const width = Math.max(120, Math.min(available, MiuixAppTokens.bodyMaxWidth) - 2 * MiuixSpacing.pageHorizontal -
      2 * MiuixSpacing.cardPaddingHorizontal);
    const scale = MiuixTypography.body1.size / MiuixAppTokens.questionStemFontSize;
    const sourceX = rect.x + MiuixSpacing.listRowPaddingHorizontal;
    const sourceY = rect.y + 10 + 18 + 4;
    this.flightText = hit.stem;
    this.flightWidth = width;
    this.flightX = sourceX;
    this.flightY = sourceY;
    this.flightScale = scale;
    this.flightTargetX = targetX;
    this.flightTargetY = targetY;
    this.flightTargetScale = 1;
    this.hideHitId = hit.id;
    this.hideLessonStem = true;
    this.suppressLessonNav = true;
    this.flightFromPager = false;
    this.flightActive = true;
  }

  // 切换过程中同一时刻只显示目标页对应的那一份真实题干（有搜索命中时避免两页题干同时出现）。
  private applyPagerStemHides(destination: number): void {
    const hit = this.hasCurrentHit();
    if (destination === 1) {
      this.hideHitId = '';
      this.hideLessonStem = hit;
    } else {
      this.hideLessonStem = false;
      this.hideHitId = hit ? this.currentStudyItemId() : '';
    }
  }

  // 切换过程中仅保留一份真实题库名（无克隆可用的降级分支：按阈值切换显隐）。
  private applyDragHides(q: number): void {
    const study = this.app.study;
    if (study === null) {
      return;
    }
    if (q >= 0.5) {
      this.hideBankId = '';
      this.hideLessonTitle = true;
    } else {
      this.hideBankId = study.bank.id;
      this.hideLessonTitle = false;
    }
  }

  // 点按导航/返回键切换手机学习↔题库页：触发活动题库/题单行名 ↔ 真实顶栏标题矩形的共享飞行。
  private startPagerBankFlight(destination: number): boolean {
    const study = this.app.study;
    if (study === null) {
      return false;
    }
    const rect = this.activeRowRectForFlight();
    if (rect === null) {
      return false;
    }
    if (destination === 1) {
      const ok = this.beginTitleToRowNameFlight(study.bank, rect);
      if (ok) {
        this.applyPagerStemHides(1);
      }
      return ok;
    }
    const ok = this.beginRowToTitleNameFlight(study.bank, rect, true, false);
    if (ok) {
      this.nameFromPager = true;
      this.applyPagerStemHides(0);
    }
    return ok;
  }

  // 手势按下：立即隐藏真实行名与标题，仅留双层克隆；A = 标题、B = 活动行名，进度直接跟 pagerQ。
  private beginDragShare(): void {
    const study = this.app.study;
    if (study === null || this.wide) {
      return;
    }
    const rect = this.activeRowRectForFlight();
    if (rect === null) {
      this.nameSeq++;
      this.nameFlight = false;
      this.nameDrag = false;
      this.applyDragHides(this.page);
      this.applyPagerStemHides(this.page);
      return;
    }
    const title = this.titleRectForFlight();
    this.nameSeq++;
    this.nameDrag = true;
    this.nameFromPager = true;
    this.nameText = study.bank.name;
    this.nameAX = title.x;
    this.nameAY = title.y;
    this.nameAW = title.w;
    this.nameBX = rect.x;
    this.nameBY = rect.y;
    this.nameBW = rect.w;
    this.nameStyleA = 0;
    this.nameStyleB = 1;
    this.nameT = clampNumber(this.pagerQ, 0, 1);
    this.hideBankId = study.bank.id;
    this.hideLessonTitle = true;
    this.nameFlight = true;
    this.applyPagerStemHides(this.page);
  }

  // 手势跟手：克隆位置/宽度线性插值，字号/字重/颜色由双层 Text 按 q 连续交叉淡化（无跳变）。
  private updateDragShare(q: number): void {
    this.nameT = q;
    if (q >= 0.5) {
      this.applyPagerStemHides(1);
    } else {
      this.applyPagerStemHides(0);
    }
  }

  // 手势松手/取消：克隆沿共享弹簧落向目标页对应真实元素；先显示目标真实元素再移除克隆；回弹同理送回源元素。
  private settlePager(destination: number): void {
    if (this.nameDrag) {
      this.applyPagerStemHides(destination);
      const study = this.app.study;
      this.hideBankId = study === null ? '' : study.bank.id;
      this.hideLessonTitle = true;
      this.launchNameFlight(destination === 1 ? 1 : 0);
      this.getUIContext().animateTo({
        curve: miuixNavPageCurve()
      }, () => {
        this.pagerQ = destination;
      });
      return;
    }
    if (this.nameFlight && this.nameFromPager) {
      this.abortNameFlight();
    }
    if (this.flightActive && this.flightFromPager) {
      this.abortStemFlight();
    }
    this.applyDragHides(destination);
    this.applyPagerStemHides(destination);
    this.getUIContext().animateTo({
      curve: miuixNavPageCurve(),
      onFinish: () => {
        if (!this.nameFlight && !this.flightActive) {
          this.applyRestHides();
        }
      }
    }, () => {
      this.pagerQ = destination;
    });
  }

  private selectBank(bank: Bank, rect: RectVp, nameRect: RectVp): void {
    if (bank.size <= 0) {
      return;
    }
    const study = this.app.study;
    const isPhone = !this.wide;
    const sourceActive = study !== null && study.bank.id === bank.id;
    if (sourceActive) {
      if (isPhone && this.beginBankFlight(bank, nameRect, true)) {
        this.goPhonePage(0);
        this.launchNameFlight(1);
      } else if (isPhone) {
        this.goPhonePage(0);
      }
      return;
    }
    const model = this.model;
    if (model === null) {
      return;
    }
    let started = false;
    let seq = 0;
    if (isPhone) {
      started = this.beginBankFlight(bank, nameRect, false);
      seq = this.nameSeq;
    }
    const bankId = bank.id;
    // 等一帧让 suppressNav / hide 标记先传到学习页，避免切库瞬间旧题内容再叠一次内部平行切题转场。
    setTimeout(() => {
      if (isPhone && started && seq !== this.nameSeq) {
        return;
      }
      model.select(bankId).then((): void => {
        const current = this.model === null ? null : this.model.snapshot.study;
        const ok = current !== null && current.bank.id === bankId;
        if (!isPhone) {
          return;
        }
        if (started && seq !== this.nameSeq) {
          return;
        }
        if (ok) {
          this.goPhonePage(0);
          if (started) {
            this.launchNameFlight(1);
          }
        } else if (started) {
          this.abortNameFlight();
        }
      }).catch((): void => {
        if (isPhone && started && seq === this.nameSeq) {
          this.abortNameFlight();
        }
      });
    }, 50);
  }

  private openHit(hit: SearchHit, rect: RectVp): void {
    const model = this.model;
    if (model === null) {
      return;
    }
    const isPhone = !this.wide;
    const study = this.app.study;
    let stemStarted = false;
    let nameStarted = false;
    let seq = 0;
    let nameSeq = 0;
    if (isPhone) {
      this.beginStemFlight(hit, rect);
      stemStarted = true;
      seq = this.flightSeq;
      // 同一活动题库内的搜索命中：若活动行名可见，同时做“行名 → 顶栏标题”的双层交叉淡化共享飞行。
      if (study !== null && study.bank.id === hit.bankId) {
        const nameRect = this.activeRowRectForFlight();
        if (nameRect !== null) {
          nameStarted = this.beginRowToTitleNameFlight(study.bank, nameRect, true, true);
        }
      }
      if (nameStarted) {
        nameSeq = this.nameSeq;
      } else {
        this.hideBankId = study === null ? '' : study.bank.id;
        this.hideLessonTitle = false;
      }
    }
    // 先让学习页拿到 suppressNav=true / hide 标记，再切题并开始共享飞行。
    setTimeout(() => {
      if (isPhone && stemStarted && seq !== this.flightSeq) {
        return;
      }
      if (isPhone && nameStarted && nameSeq !== this.nameSeq) {
        return;
      }
      model.openQuestion(hit.bankId, hit.id).then((): void => {
        const current = this.model === null ? null : this.model.snapshot.study;
        const ok = current !== null && current.bank.id === hit.bankId && current.items[current.position].id === hit.id;
        if (!isPhone) {
          return;
        }
        if (stemStarted && seq !== this.flightSeq) {
          return;
        }
        if (nameStarted && nameSeq !== this.nameSeq) {
          return;
        }
        if (ok) {
          this.goPhonePage(0);
          if (stemStarted) {
            this.launchStemFlight();
          }
          if (nameStarted) {
            this.launchNameFlight(1);
          }
        } else {
          if (stemStarted) {
            this.abortStemFlight();
          }
          if (nameStarted) {
            this.abortNameFlight();
          }
        }
      }).catch((): void => {
        if (!isPhone) {
          return;
        }
        if (stemStarted && seq === this.flightSeq) {
          this.abortStemFlight();
        }
        if (nameStarted && nameSeq === this.nameSeq) {
          this.abortNameFlight();
        }
      });
    }, 50);
  }

  private directoryFadeDuration(): number {
    const study = this.app.study;
    return study !== null && study.answer !== null ? MiuixDurations.sheetAnswered : MiuixDurations.sheet;
  }

  // Kotlin cards tween：Linear，230ms（未答）/ 310ms（已答）；打开 immediate 1→0，关闭与整卡回飞同时 0→1。
  private animateCards(target: number, duration: number): void {
    this.getUIContext().animateTo({
      duration: duration,
      curve: Curve.Linear
    }, () => {
      this.cardsProgress = target;
    });
  }

  private animateDirectoryRows(target: number): void {
    this.getUIContext().animateTo({
      curve: miuixCurve(target === 1 ? MiuixSprings.directoryOpen : MiuixSprings.directoryClose)
    }, () => {
      this.directoryRowProgress = target;
    });
  }

  private ensureDirectoryRowsShown(): void {
    if (!this.directoryOpen || this.directoryClosing || this.directoryRowsShown) {
      return;
    }
    this.directoryRowsShown = true;
    this.animateDirectoryRows(1);
  }

  private openDirectory(): void {
    if (this.directoryOpen) {
      return;
    }
    this.abortDirectoryMorph();
    this.directoryClosing = false;
    this.directoryMorphDone = false;
    this.directoryFaceValid = false;
    this.directoryCardValid = false;
    this.directoryRowsShown = false;
    this.directoryRowProgress = 0;
    this.hideLessonFace = false;
    this.hideDirectoryContent = false;
    this.hideLessonCard = false;
    this.hideDirectoryCard = false;
    this.directoryOpen = true;
    this.animateCards(0, this.directoryFadeDuration());
  }

  private currentMorphQuestion(): Question | null {
    const study = this.app.study;
    if (study === null || study.items.length === 0) {
      return null;
    }
    return study.items[study.position].question;
  }

  private onLessonFaceRect(rect: RectVp): void {
    this.lessonFaceRect = new RectVp(rect.x, rect.y, rect.w, rect.h);
    this.lessonFaceValid = rect.w > 0 && rect.h > 0;
  }

  private onLessonCardRect(rect: RectVp): void {
    this.lessonCardRect = new RectVp(rect.x, rect.y, rect.w, rect.h);
    this.lessonCardValid = rect.w > 0 && rect.h > 0;
  }

  private onDirectoryCurrentRect(index: number, rect: RectVp): void {
    const study = this.app.study;
    if (study === null || index !== study.position) {
      return;
    }
    this.directoryFaceRect = new RectVp(rect.x, rect.y, rect.w, rect.h);
    this.directoryFaceValid = rect.w > 0 && rect.h > 0;
    if (this.directoryOpen && !this.directoryClosing) {
      this.ensureDirectoryRowsShown();
      this.maybeStartDirectoryOpenMorph();
    }
  }

  private onDirectoryCardRect(index: number, rect: RectVp): void {
    const study = this.app.study;
    if (study === null || index !== study.position) {
      return;
    }
    this.directoryCardRect = new RectVp(rect.x, rect.y, rect.w, rect.h);
    this.directoryCardValid = rect.w > 0 && rect.h > 0;
    if (this.directoryOpen && !this.directoryClosing) {
      this.ensureDirectoryRowsShown();
      this.maybeStartDirectoryOpenMorph();
    }
  }

  private maybeStartDirectoryOpenMorph(): void {
    if (this.morphActive || this.directoryClosing || !this.directoryOpen || this.directoryMorphDone) {
      return;
    }
    if (!this.lessonFaceValid || !this.lessonCardValid || !this.directoryFaceValid || !this.directoryCardValid) {
      return;
    }
    const q = this.currentMorphQuestion();
    if (q === null) {
      return;
    }
    this.startDirectoryOpenMorph(q);
  }

  private finishDirectoryMorph(): void {
    this.morphActive = false;
    this.hideLessonFace = false;
    this.hideDirectoryContent = false;
    this.hideLessonCard = false;
    this.hideDirectoryCard = false;
  }

  private abortDirectoryMorph(): void {
    this.morphSeq++;
    this.morphActive = false;
    this.hideLessonFace = false;
    this.hideDirectoryContent = false;
    this.hideLessonCard = false;
    this.hideDirectoryCard = false;
  }

  // 打开目录：整卡克隆（MiuixCard 表面 + topic/题干）从学习页当前题卡 bounds 飞到目录当前行整卡 bounds，
  // 同时隐藏真实两卡；选项/解析由 cardsProgress 1→0 渐隐（Index 在 openDirectory 同时启动 tween）。
  private startDirectoryOpenMorph(q: Question): void {
    if (this.morphActive || this.directoryClosing || !this.directoryOpen) {
      return;
    }
    const fromFace = this.lessonFaceRect;
    const toFace = this.directoryFaceRect;
    const fromCard = this.lessonCardRect;
    const toCard = this.directoryCardRect;
    this.directoryMorphDone = true;
    const seq = ++this.morphSeq;
    this.morphHeading = questionHeading(q);
    this.morphStem = q.stem;
    this.morphX = fromFace.x;
    this.morphY = fromFace.y;
    this.morphW = fromFace.w;
    this.morphCardX = fromCard.x;
    this.morphCardY = fromCard.y;
    this.morphCardW = fromCard.w;
    this.morphCardH = fromCard.h;
    this.morphFont = MiuixAppTokens.questionStemFontSize;
    this.morphLine = MiuixAppTokens.questionStemFontSize * MiuixAppTokens.richTextLineHeightMultiplier;
    this.morphGap = MiuixSpacing.listRowGap;
    this.morphStemLines = 2;
    this.morphCurrentAlpha = 0;
    this.morphActive = true;
    this.hideLessonFace = true;
    this.hideDirectoryContent = true;
    this.hideLessonCard = true;
    this.hideDirectoryCard = true;
    this.getUIContext().animateTo({
      curve: miuixCurve(MiuixSprings.directoryOpen),
      onFinish: () => {
        if (seq !== this.morphSeq) {
          return;
        }
        this.finishDirectoryMorph();
      }
    }, () => {
      this.morphCardX = toCard.x;
      this.morphCardY = toCard.y;
      this.morphCardW = toCard.w;
      this.morphCardH = toCard.h;
      this.morphX = toFace.x;
      this.morphY = toFace.y;
      this.morphW = toFace.w;
      this.morphFont = MiuixTypography.body1.size;
      this.morphLine = MiuixTypography.body1.size * 1.4;
      this.morphGap = DIRECTORY_FACE_GAP;
      this.morphCurrentAlpha = 1;
    });
  }

  // 关闭目录：整卡克隆从目录当前行整卡 bounds 飞回学习页题卡 bounds（directoryClose 弹簧 .34/.96，
  // 与 Sheet 收起/选项解析 0→1 tween 同时）；若打开 morph 仍在进行，则从克隆当前位置直接反向飞回。
  private startDirectoryCloseMorph(): void {
    const q = this.currentMorphQuestion();
    if (q === null || !this.lessonFaceValid || !this.lessonCardValid) {
      this.abortDirectoryMorph();
      return;
    }
    const resume = this.morphActive;
    if (!resume && (!this.directoryFaceValid || !this.directoryCardValid)) {
      this.abortDirectoryMorph();
      return;
    }
    const toFace = this.lessonFaceRect;
    const toCard = this.lessonCardRect;
    const seq = ++this.morphSeq;
    this.morphHeading = questionHeading(q);
    this.morphStem = q.stem;
    if (!resume) {
      const fromFace = this.directoryFaceRect;
      const fromCard = this.directoryCardRect;
      this.morphX = fromFace.x;
      this.morphY = fromFace.y;
      this.morphW = fromFace.w;
      this.morphCardX = fromCard.x;
      this.morphCardY = fromCard.y;
      this.morphCardW = fromCard.w;
      this.morphCardH = fromCard.h;
      this.morphFont = MiuixTypography.body1.size;
      this.morphLine = MiuixTypography.body1.size * 1.4;
      this.morphGap = DIRECTORY_FACE_GAP;
      this.morphCurrentAlpha = 1;
    }
    this.morphStemLines = 3;
    this.morphActive = true;
    this.hideLessonFace = true;
    this.hideDirectoryContent = true;
    this.hideLessonCard = true;
    this.hideDirectoryCard = true;
    this.getUIContext().animateTo({
      curve: miuixCurve(MiuixSprings.directoryClose),
      onFinish: () => {
        if (seq !== this.morphSeq) {
          return;
        }
        this.finishDirectoryMorph();
      }
    }, () => {
      this.morphCardX = toCard.x;
      this.morphCardY = toCard.y;
      this.morphCardW = toCard.w;
      this.morphCardH = toCard.h;
      this.morphX = toFace.x;
      this.morphY = toFace.y;
      this.morphW = toFace.w;
      this.morphFont = MiuixAppTokens.questionStemFontSize;
      this.morphLine = MiuixAppTokens.questionStemFontSize * MiuixAppTokens.richTextLineHeightMultiplier;
      this.morphGap = MiuixSpacing.listRowGap;
      this.morphCurrentAlpha = 0;
    });
  }

  private closeDirectory(): void {
    if (!this.directoryOpen || this.directoryClosing) {
      return;
    }
    this.directoryClosing = true;
    this.animateDirectoryRows(0);
    this.animateCards(1, this.directoryFadeDuration());
    if (this.currentMorphQuestion() !== null && this.lessonFaceValid && this.lessonCardValid &&
      this.directoryFaceValid && this.directoryCardValid) {
      this.startDirectoryCloseMorph();
    } else {
      this.abortDirectoryMorph();
    }
  }

  private onDirectoryClosed(): void {
    this.directoryOpen = false;
    this.directoryClosing = false;
    this.directoryMorphDone = false;
    this.directoryRowsShown = false;
    this.directoryRowProgress = 0;
    this.cardsProgress = 1;
    if (!this.morphActive) {
      this.hideLessonFace = false;
      this.hideDirectoryContent = false;
      this.hideLessonCard = false;
      this.hideDirectoryCard = false;
    }
  }

  private closeCreateList(): void {
    if (!this.createListOpen || this.createListClosing) {
      return;
    }
    this.createListClosing = true;
  }

  private onCreateListClosed(): void {
    this.createListOpen = false;
    this.createListClosing = false;
  }

  private jumpFromDirectory(index: number): void {
    if (this.directoryClosing) {
      return;
    }
    // 跳题：保持 Sheet 收起动画（无 current-question morph），sheet 下滑同时学习页平行切题；
    // 选项/解析恢复 1（Linear 230/310），目录行收拢淡出。
    this.abortDirectoryMorph();
    this.directoryClosing = true;
    this.animateDirectoryRows(0);
    this.animateCards(1, this.directoryFadeDuration());
    const model = this.model;
    if (model !== null) {
      model.focus(index);
    }
  }

  // ---- 学习操作 ----

  private respond(choice: number): void {
    const model = this.model;
    if (model !== null) {
      model.respond(choice);
    }
  }

  private prevQuestion(): void {
    const study = this.app.study;
    const model = this.model;
    if (study !== null && model !== null && study.position > 0) {
      model.focus(study.position - 1);
    }
  }

  private nextQuestion(): void {
    const study = this.app.study;
    const model = this.model;
    if (study !== null && model !== null && study.bank.size > 1) {
      model.focus((study.position + 1) % study.bank.size);
    }
  }

  private toggleExplain(): void {
    const study = this.app.study;
    const model = this.model;
    if (study === null || model === null) {
      return;
    }
    if (study.answer === null) {
      model.respond(-1);
    } else {
      model.focus(study.position);
    }
  }

  // ---- 侧栏 ----

  private togglePanel(): void {
    this.panelExpanded = !this.panelExpanded;
    this.getUIContext().animateTo({
      duration: 320,
      curve: miuixCurve(MiuixSprings.sidePanel)
    }, () => {
      this.panelProgress = this.panelExpanded ? 1 : 0;
    });
  }

  private railWidth(): number {
    return clampNumber(this.winW * MiuixAppTokens.sidePanelWidthRatio, MiuixAppTokens.sidePanelMinWidth,
      MiuixAppTokens.sidePanelMaxWidth);
  }

  private panelWidth(): number {
    return lerpNumber(MiuixAppTokens.sidePanelCollapsedSize, this.railWidth(), this.panelProgress);
  }

  private sidebarInset(): number {
    return this.panelProgress * (this.railWidth() + MiuixAppTokens.sidePanelMargin);
  }

  private sidebarTitleOffset(): number {
    return lerpNumber(MiuixAppTokens.sidePanelCollapsedSize + 8, this.railWidth() + MiuixAppTokens.sidePanelMargin,
      this.panelProgress);
  }

  private panelHeight(): number {
    return Math.max(MiuixAppTokens.sidePanelCollapsedSize,
      this.winH - this.safeTop - this.safeBottom - MiuixAppTokens.sidePanelTop - MiuixAppTokens.sidePanelMargin);
  }

  // ---- 题库/题单管理 ----

  private openBankMenu(bank: Bank, pressX: number, rowTop: number, rowBottom: number): void {
    this.bankMenuTargetId = bank.id;
    this.bankMenuName = bank.name;
    this.bankMenuIsList = bank.isList;
    this.bankMenuSize = bank.size;
    this.bankMenuAnchor = new RectVp(pressX - this.rootX, rowTop - this.rootY, 0,
      Math.max(1, rowBottom - rowTop));
    this.bankMenuOpen = true;
  }

  private openRename(bankId: string, name: string, isList: boolean): void {
    this.dialogBankId = bankId;
    this.dialogBankName = name;
    this.dialogBankIsList = isList;
    this.dialogKind = DialogKind.Rename;
  }

  private openRemove(bankId: string, name: string, isList: boolean): void {
    this.dialogBankId = bankId;
    this.dialogBankName = name;
    this.dialogBankIsList = isList;
    this.dialogKind = DialogKind.Remove;
  }

  private closeDialog(): void {
    if (this.dialogKind === DialogKind.Import) {
      this.pendingImportUri = '';
      this.importInitialName = '';
    }
    this.dialogKind = DialogKind.None;
  }

  private confirmRename(name: string): void {
    const bankId = this.dialogBankId;
    const model = this.model;
    this.closeDialog();
    if (model === null || name.trim().length === 0) {
      return;
    }
    model.rename(bankId, name.trim());
  }

  private confirmRemove(): void {
    const bankId = this.dialogBankId;
    const model = this.model;
    this.closeDialog();
    if (model !== null) {
      model.remove(bankId);
    }
  }

  private confirmNewList(name: string): void {
    const kind = this.dialogKind;
    const model = this.model;
    const study = this.app.study;
    this.closeDialog();
    if (model === null) {
      return;
    }
    if (kind === DialogKind.NewListBookmark) {
      if (study === null) {
        return;
      }
      model.createList(name, [study.items[study.position].id]);
    } else if (kind === DialogKind.NewListEmpty) {
      model.createList(name, []);
    }
  }

  private confirmCreateList(name: string, ids: string[]): void {
    this.closeCreateList();
    const model = this.model;
    if (model !== null) {
      model.createList(name, ids);
    }
  }

  // ---- 收藏菜单 ----

  private openBookmark(): void {
    if (this.app.study === null) {
      return;
    }
    this.bookmarkListsOpen = false;
    this.bookmarkOpen = true;
  }

  private bookmarkLists(): Bank[] {
    const lists: Bank[] = [];
    for (let i = 0; i < this.app.banks.length; i++) {
      if (this.app.banks[i].isList) {
        lists.push(this.app.banks[i]);
      }
    }
    return lists;
  }

  private currentListIds(): string[] {
    const study = this.app.study;
    if (study === null || study.items.length === 0) {
      return [];
    }
    const ids: string[] = [];
    const set = study.items[study.position].listIds;
    set.forEach((id: string): void => {
      ids.push(id);
    });
    return ids;
  }

  private bookmarkAnchorRect(): RectVp {
    const right = this.winW - this.safeRight - MiuixSpacing.topBarHorizontal - BOOKMARK_ITEM_WIDTH - BOOKMARK_GAP;
    return new RectVp(right - BOOKMARK_ITEM_WIDTH, this.safeTop, BOOKMARK_ITEM_WIDTH, BOOKMARK_ITEM_WIDTH);
  }

  private bookmarkEstimatedHeight(): number {
    const extra = this.bookmarkListsOpen ? this.bookmarkLists().length * BOOKMARK_ROW_HEIGHT : 0;
    return 2 * BOOKMARK_ROW_HEIGHT + extra + 40;
  }

  private toggleListMembership(listId: string): void {
    const model = this.model;
    this.bookmarkOpen = false;
    if (model !== null) {
      model.toggleList(listId);
    }
  }

  private startNewListFromBookmark(): void {
    this.bookmarkOpen = false;
    this.bookmarkListsOpen = false;
    this.dialogKind = DialogKind.NewListBookmark;
  }

  // ---- 导入/导出/创建 ----

  private onShowAllLists(): void {
    this.favsOpen = true;
    this.clearLibrarySearch();
    if (this.app.study === null) {
      this.dialogKind = DialogKind.NewListEmpty;
    } else {
      this.createListClosing = false;
      this.createListOpen = true;
    }
  }

  private onImportAction(): void {
    this.banksOpen = true;
    this.clearLibrarySearch();
    this.openImportPicker();
  }

  private suggestedImportName(uri: string): string {
    let name = uri;
    const queryIndex = name.indexOf('?');
    if (queryIndex >= 0) {
      name = name.substring(0, queryIndex);
    }
    const slashIndex = name.lastIndexOf('/');
    if (slashIndex >= 0) {
      name = name.substring(slashIndex + 1);
    }
    try {
      name = decodeURIComponent(name);
    } catch (error) {
    }
    if (name.toLowerCase().endsWith('.json')) {
      name = name.substring(0, name.length - 5);
    }
    return name;
  }

  private openImportPicker(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      const documentPicker = new picker.DocumentViewPicker(context);
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 1;
      documentPicker.select(options).then((uris: string[]): void => {
        if (uris.length === 0) {
          return;
        }
        const uri = uris[0];
        const suggested = this.suggestedImportName(uri);
        this.pendingImportUri = uri;
        this.importInitialName = suggested;
        this.dialogKind = DialogKind.Import;
      }).catch((): void => {
      });
    } catch (error) {
    }
  }

  private async readUri(uri: string): Promise<string> {
    let file: fileIo.File | null = null;
    try {
      file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      const stat = fileIo.statSync(file.fd);
      const bytes = new ArrayBuffer(stat.size);
      const read = fileIo.readSync(file.fd, bytes);
      if (read <= 0 && stat.size > 0) {
        throw new Error('读取文件失败');
      }
      return buffer.from(bytes).toString('utf-8');
    } catch (error) {
      if (error instanceof Error) {
        throw error;
      }
      throw new Error('读取文件失败');
    } finally {
      if (file !== null) {
        try {
          fileIo.closeSync(file);
        } catch (closeError) {
        }
      }
    }
  }

  private writeUri(uri: string, content: string): void {
    let file: fileIo.File | null = null;
    try {
      file = fileIo.openSync(uri, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      fileIo.writeSync(file.fd, content);
    } catch (error) {
      throw new Error('写入文件失败');
    } finally {
      if (file !== null) {
        try {
          fileIo.closeSync(file);
        } catch (closeError) {
        }
      }
    }
  }

  private confirmImport(name: string): void {
    const uri = this.pendingImportUri;
    const model = this.model;
    this.closeDialog();
    if (uri.length === 0 || model === null) {
      return;
    }
    const trimmed = name.trim();
    model.importBank(trimmed.length === 0 ? null : trimmed, async (): Promise<string> => {
      return this.readUri(uri);
    });
  }

  private exportBank(bankId: string, name: string): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const model = this.model;
    if (model === null) {
      return;
    }
    try {
      const documentPicker = new picker.DocumentViewPicker(context);
      const options = new picker.DocumentSaveOptions();
      options.newFileNames = [name + '.json'];
      documentPicker.save(options).then((uris: string[]): void => {
        if (uris.length === 0) {
          return;
        }
        const uri = uris[0];
        model.exportBank(bankId, async (json: string): Promise<void> => {
          this.writeUri(uri, json);
        });
      }).catch((): void => {
      });
    } catch (error) {
    }
  }

  private retryLoad(): void {
    const model = this.model;
    if (model !== null) {
      model.retry();
    }
  }

  private loadErrorText(): string {
    return this.app.loadError === null ? '' : this.app.loadError;
  }

  private phoneBarInnerWidth(): number {
    const available = Math.max(0, this.winW - this.safeLeft - this.safeRight);
    return Math.max(0, Math.min(available, MiuixAppTokens.phoneBarMaxWidth) - 2 * MiuixSpacing.bottomBarHorizontal);
  }

  private createSheetWidth(): number {
    if (!this.wide) {
      return 0;
    }
    return Math.min(this.winW - this.safeLeft - this.safeRight - MiuixSpacing.cardGap * 2, CREATE_LIST_SHEET_MAX_WIDTH);
  }

  // ---- 界面 ----

  @Builder
  loadingView() {
    Column({ space: 16 }) {
      if (this.app.loadError === null) {
        LoadingProgress()
          .width(40)
          .height(40)
          .color(MiuixColors.primary)
          .id('loadingIndicator')
      } else {
        Text(this.loadErrorText())
          .fontSize(MiuixTypography.body1.size)
          .fontColor(MiuixColors.onSurfaceVariantSummary)
          .textAlign(TextAlign.Center)
          .padding({ left: 24, right: 24 })
          .id('loadErrorText')
        Row() {
          MiuixDialogButton({
            label: '重试',
            role: MiuixButtonRole.Primary,
            isEnabled: true,
            nodeId: 'retryButton',
            onTap: () => {
              this.retryLoad();
            }
          })
        }
        .width(160)
        .margin({ top: 8 })
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(MiuixColors.surface)
  }

  @Builder
  wideWorkspace() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.app.study !== null) {
        LessonPage({
          study: this.app.study,
          wide: true,
          inset: this.sidebarInset(),
          titleOffset: this.sidebarTitleOffset(),
          locked: this.directoryOpen || this.directoryClosing,
          safeTop: this.safeTop,
          safeBottom: this.safeBottom,
          safeLeft: this.safeLeft,
          safeRight: this.safeRight,
          viewportWidth: this.winW,
          hideFace: this.hideLessonFace,
          onFaceRect: (rect: RectVp) => {
            this.onLessonFaceRect(rect);
          },
          hideCard: this.hideLessonCard,
          cardsProgress: this.cardsProgress,
          onCardRect: (rect: RectVp) => {
            this.onLessonCardRect(rect);
          },
          onBookmark: () => {
            this.openBookmark();
          },
          onDirectory: () => {
            this.openDirectory();
          },
          onRespond: (index: number) => {
            this.respond(index);
          }
        })
      } else {
        Row()
          .width('100%')
          .height('100%')
          .backgroundColor(MiuixColors.surface)
      }
      Row() {
        Row() {
          MiuixFloatingToolbar({
            nodeId: 'tabletActions',
            padHorizontal: MiuixSpacing.cardGap,
            padVertical: 0
          }) {
            LessonActions({
              study: this.app.study,
              compact: false,
              active: true,
              onPrev: () => {
                this.prevQuestion();
              },
              onToggleExplain: () => {
                this.toggleExplain();
              },
              onNext: () => {
                this.nextQuestion();
              }
            })
          }
        }
        .padding({
          right: this.safeRight + MiuixAppTokens.sidePanelMargin,
          bottom: this.safeBottom + MiuixAppTokens.sidePanelMargin
        })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.End)
      .alignItems(VerticalAlign.Bottom)
      .hitTestBehavior(HitTestMode.Transparent)
      Row() {
        Sidebar({
          study: this.app.study,
          banks: this.app.banks,
          query: this.libQuery,
          hits: this.hits,
          hitsDone: this.hitsDone,
          expanded: this.panelExpanded,
          progress: this.panelProgress,
          panelWidth: this.panelWidth(),
          contentWidth: this.railWidth(),
          panelHeight: this.panelHeight(),
          banksOpen: this.banksOpen,
          favsOpen: this.favsOpen,
          onTogglePanel: () => {
            this.togglePanel();
          },
          onQueryChange: (value: string) => {
            this.onLibraryQuery(value);
          },
          onClearQuery: () => {
            this.clearLibraryQuery();
          },
          onToggleBanks: () => {
            this.banksOpen = !this.banksOpen;
          },
          onToggleFavs: () => {
            this.favsOpen = !this.favsOpen;
          },
          onImport: () => {
            this.onImportAction();
          },
          onCreate: () => {
            this.onShowAllLists();
          },
          onSelectBank: (bank: Bank, rect: RectVp, nameRect: RectVp) => {
            this.selectBank(bank, rect, nameRect);
          },
          onManageBank: (bank: Bank, pressX: number, rowTop: number, rowBottom: number) => {
            this.openBankMenu(bank, pressX, rowTop, rowBottom);
          },
          onOpenHit: (hit: SearchHit, rect: RectVp) => {
            this.openHit(hit, rect);
          },
          onReachEnd: () => {
            this.loadMoreSearch();
          }
        })
      }
      .position({ x: this.safeLeft + MiuixAppTokens.sidePanelMargin, y: this.safeTop + MiuixAppTokens.sidePanelTop })
      .hitTestBehavior(HitTestMode.Transparent)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  phoneWorkspace() {
    Stack({ alignContent: Alignment.Bottom }) {
      Stack({ alignContent: Alignment.TopStart }) {
        // 学习页：平行式 pager 的一页，x=-W*q；与题库页同时整宽反向移动，opacity 恒为 1。
        Stack() {
          if (this.app.study !== null) {
            LessonPage({
              study: this.app.study,
              wide: false,
              inset: 0,
              titleOffset: 0,
              locked: this.directoryOpen || this.directoryClosing,
              safeTop: this.safeTop,
              safeBottom: this.safeBottom,
              safeLeft: this.safeLeft,
              safeRight: this.safeRight,
              viewportWidth: this.winW,
              hideTitle: this.hideLessonTitle,
              hideStem: this.hideLessonStem,
              hideFace: this.hideLessonFace,
              suppressNav: this.suppressLessonNav,
              onFaceRect: (rect: RectVp) => {
                this.onLessonFaceRect(rect);
              },
              onTitleRect: (rect: RectVp) => {
                this.onLessonTitleRect(rect);
              },
              hideCard: this.hideLessonCard,
              cardsProgress: this.cardsProgress,
              onCardRect: (rect: RectVp) => {
                this.onLessonCardRect(rect);
              },
              onBookmark: () => {
                this.openBookmark();
              },
              onDirectory: () => {
                this.openDirectory();
              },
              onRespond: (index: number) => {
                this.respond(index);
              }
            })
          } else {
            Row()
              .width('100%')
              .height('100%')
              .backgroundColor(MiuixColors.surface)
          }
        }
        .width('100%')
        .height('100%')
        .backgroundColor(MiuixColors.surface)
        .translate({ x: -(this.winW * this.pagerQ) })
        .hitTestBehavior(this.pagerQ >= 0.98 ? HitTestMode.None : HitTestMode.Default)
        // 题库页：平行式 pager 的另一页，x=W*(1-q)；与学习页相邻平移，无覆盖/视差/淡出。
        Stack() {
          LibraryPage({
            study: this.app.study,
            banks: this.app.banks,
            tab: this.libTab,
            query: this.libQuery,
            hits: this.hits,
            hitsDone: this.hitsDone,
            safeTop: this.safeTop,
            safeBottom: this.safeBottom,
            safeLeft: this.safeLeft,
            safeRight: this.safeRight,
            hideBankId: this.hideBankId,
            hideHitId: this.hideHitId,
            onQueryChange: (value: string) => {
              this.onLibraryQuery(value);
            },
            onClearQuery: () => {
              this.clearLibraryQuery();
            },
            onTabChange: (index: number) => {
              this.libTab = index;
            },
            onSelectBank: (bank: Bank, rect: RectVp, nameRect: RectVp) => {
              this.selectBank(bank, rect, nameRect);
            },
            onActiveRowRect: (bankId: string, rect: RectVp) => {
              this.onLibraryActiveRowRect(bankId, rect);
            },
            onManageBank: (bank: Bank, pressX: number, rowTop: number, rowBottom: number) => {
              this.openBankMenu(bank, pressX, rowTop, rowBottom);
            },
            onOpenHit: (hit: SearchHit, rect: RectVp) => {
              this.openHit(hit, rect);
            },
            onReachEnd: () => {
              this.loadMoreSearch();
            }
          })
        }
        .width('100%')
        .height('100%')
        .backgroundColor(MiuixColors.surface)
        .translate({ x: this.winW * (1 - this.pagerQ) })
        .hitTestBehavior(this.pagerQ <= 0.02 ? HitTestMode.None : HitTestMode.Default)
      }
      .width('100%')
      .height('100%')
      .clip(true)
      .id('phonePager')
      .gesture(
        PanGesture({ fingers: 1, direction: PanDirection.Horizontal, distance: 12 })
          .onActionStart(() => {
            if (this.overlayOpen() || this.wide) {
              return;
            }
            if (this.nameFlight) {
              this.abortNameFlight();
            }
            if (this.flightActive) {
              this.abortStemFlight();
            }
            this.pagerDragStart = this.pagerQ;
            this.pagerDragStartPage = this.page;
            this.beginDragShare();
          })
          .onActionUpdate((event: GestureEvent) => {
            if (this.overlayOpen() || this.wide) {
              return;
            }
            const width = Math.max(1, this.winW);
            // 左滑（offsetX 为负）拉出题库页，右滑拉回学习页。
            const q = clampNumber(this.pagerDragStart - event.offsetX / width, 0, 1);
            this.pagerQ = q;
            if (this.nameDrag) {
              this.updateDragShare(q);
            } else {
              this.applyDragHides(q);
              this.applyPagerStemHides(q >= 0.5 ? 1 : 0);
            }
            const destination = q >= 0.5 ? 1 : 0;
            if (destination !== this.page) {
              this.page = destination;
              this.getUIContext().getFocusController().clearFocus();
            }
          })
          .onActionEnd((event: GestureEvent) => {
            if (this.overlayOpen() || this.wide) {
              return;
            }
            let destination = this.pagerQ >= 0.5 ? 1 : 0;
            if (Math.abs(event.velocityX) > 400) {
              destination = event.velocityX < 0 ? 1 : 0;
            }
            this.page = destination;
            // 松手：克隆从当前跟手位置飞向目标页真实元素，页面同步落定；静止态只恢复目标页那一份真实元素。
            this.settlePager(destination);
          })
          .onActionCancel(() => {
            this.settlePager(this.page);
          })
      )
      Column() {
        PhoneBar({
          page: this.page,
          inFavorites: this.libTab === 1,
          study: this.app.study,
          barInnerWidth: this.phoneBarInnerWidth(),
          onSelectPage: (index: number) => {
            this.goPhonePage(index);
          },
          onAdd: () => {
            if (this.libTab === 1) {
              this.onShowAllLists();
            } else {
              this.onImportAction();
            }
          },
          onPrev: () => {
            this.prevQuestion();
          },
          onToggleExplain: () => {
            this.toggleExplain();
          },
          onNext: () => {
            this.nextQuestion();
          }
        })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)
      .padding({
        left: this.safeLeft + MiuixSpacing.bottomBarHorizontal,
        right: this.safeRight + MiuixSpacing.bottomBarHorizontal,
        bottom: this.safeBottom + MiuixSpacing.bottomBarVertical
      })
      .hitTestBehavior(HitTestMode.Transparent)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  nameFlightOverlay() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 源样式层（行名/标题）：随进度淡出
      Text(this.nameText)
        .fontSize(this.nameFontSize(this.nameStyleA))
        .fontWeight(this.nameFontWeight(this.nameStyleA))
        .fontColor(this.nameFontColor(this.nameStyleA))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width(this.nameLayerW())
        .position({ x: this.nameLayerX(), y: this.nameLayerY() })
        .opacity(1 - this.nameProgress())
        .hitTestBehavior(HitTestMode.None)
        .id('sharedNameA')
      // 目标样式层：随进度淡入；两层共用同一插值位置/宽度，完成时与真实目标元素重合
      Text(this.nameText)
        .fontSize(this.nameFontSize(this.nameStyleB))
        .fontWeight(this.nameFontWeight(this.nameStyleB))
        .fontColor(this.nameFontColor(this.nameStyleB))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width(this.nameLayerW())
        .position({ x: this.nameLayerX(), y: this.nameLayerY() })
        .opacity(this.nameProgress())
        .hitTestBehavior(HitTestMode.None)
        .id('sharedNameB')
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  flightOverlay() {
    Stack({ alignContent: Alignment.TopStart }) {
      Text(richPlainText(this.flightText))
        .fontSize(MiuixAppTokens.questionStemFontSize)
        .lineHeight(MiuixAppTokens.questionStemFontSize * MiuixAppTokens.richTextLineHeightMultiplier)
        .fontColor(MiuixColors.onSurface)
        .width(this.flightWidth)
        .position({ x: this.flightX, y: this.flightY })
        .scale({ x: this.flightScale, y: this.flightScale, centerX: 0, centerY: 0 })
        .hitTestBehavior(HitTestMode.None)
        .id('sharedFlightStem')
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  directoryOverlay() {
    if (this.app.study !== null) {
      DirectorySheet({
        study: this.app.study,
        wide: this.wide,
        winW: this.winW - this.safeLeft - this.safeRight,
        winH: this.winH,
        bottomInset: this.safeBottom,
        closing: this.directoryClosing,
        hideCurrentContent: this.hideDirectoryContent,
        hideCurrentCard: this.hideDirectoryCard,
        rowProgress: this.directoryRowProgress,
        onClose: () => {
          this.closeDirectory();
        },
        onClosed: () => {
          this.onDirectoryClosed();
        },
        onCurrentContentRect: (index: number, rect: RectVp) => {
          this.onDirectoryCurrentRect(index, rect);
        },
        onCurrentCardRect: (index: number, rect: RectVp) => {
          this.onDirectoryCardRect(index, rect);
        },
        onJump: (index: number) => {
          this.jumpFromDirectory(index);
        }
      })
    }
  }

  @Builder
  bookmarkOverlay() {
    MiuixPopup({
      anchor: this.bookmarkAnchorRect(),
      popupWidth: BOOKMARK_POPUP_WIDTH,
      estimatedHeight: this.bookmarkEstimatedHeight(),
      winW: this.winW,
      winH: this.winH,
      insetTop: this.safeTop,
      insetBottom: this.safeBottom,
      insetLeft: this.safeLeft,
      insetRight: this.safeRight,
      preferEnd: true,
      nodeId: 'bookmarkPopup',
      onDismiss: () => {
        this.bookmarkOpen = false;
      }
    }) {
      BookmarkMenuContent({
        lists: this.bookmarkLists(),
        currentListIds: this.currentListIds(),
        listsOpen: this.bookmarkListsOpen,
        onToggleLists: () => {
          this.bookmarkListsOpen = !this.bookmarkListsOpen;
        },
        onToggleList: (listId: string) => {
          this.toggleListMembership(listId);
        },
        onNewList: () => {
          this.startNewListFromBookmark();
        }
      })
    }
  }

  @Builder
  bankMenuOverlay() {
    MiuixPopup({
      anchor: this.bankMenuAnchor,
      popupWidth: BANK_MENU_POPUP_WIDTH,
      estimatedHeight: BANK_MENU_ESTIMATED_HEIGHT,
      winW: this.winW,
      winH: this.winH,
      insetTop: this.safeTop,
      insetBottom: this.safeBottom,
      insetLeft: this.safeLeft,
      insetRight: this.safeRight,
      preferEnd: false,
      nodeId: 'bankMenuPopup',
      onDismiss: () => {
        this.bankMenuOpen = false;
      }
    }) {
      BankMenuContent({
        bankName: this.bankMenuName,
        isList: this.bankMenuIsList,
        bankSize: this.bankMenuSize,
        onRename: () => {
          this.bankMenuOpen = false;
          this.openRename(this.bankMenuTargetId, this.bankMenuName, this.bankMenuIsList);
        },
        onExport: () => {
          this.bankMenuOpen = false;
          this.exportBank(this.bankMenuTargetId, this.bankMenuName);
        },
        onRemove: () => {
          this.bankMenuOpen = false;
          this.openRemove(this.bankMenuTargetId, this.bankMenuName, this.bankMenuIsList);
        }
      })
    }
  }

  @Builder
  dialogOverlay() {
    if (this.dialogKind === DialogKind.Rename) {
      RenameDialog({
        title: this.dialogBankIsList ? '重命名题单' : '重命名题库',
        fieldLabel: this.dialogBankIsList ? '题单名称' : '题库名称',
        initialName: this.dialogBankName,
        onCancel: () => {
          this.closeDialog();
        },
        onConfirm: (name: string) => {
          this.confirmRename(name);
        }
      })
    } else if (this.dialogKind === DialogKind.Remove) {
      RemoveDialog({
        title: '移除「' + this.dialogBankName + '」？',
        summary: '将移除此' + (this.dialogBankIsList ? '题单' : '题库') +
          '和它的学习记录。其他题库或题单中的相同题目会保留。',
        onCancel: () => {
          this.closeDialog();
        },
        onConfirm: () => {
          this.confirmRemove();
        }
      })
    } else if (this.dialogKind === DialogKind.Import) {
      ImportDialog({
        initialName: this.importInitialName,
        onCancel: () => {
          this.closeDialog();
        },
        onConfirm: (name: string) => {
          this.confirmImport(name);
        }
      })
    } else if (this.dialogKind === DialogKind.NewListBookmark || this.dialogKind === DialogKind.NewListEmpty) {
      NewListDialog({
        onCancel: () => {
          this.closeDialog();
        },
        onConfirm: (name: string) => {
          this.confirmNewList(name);
        }
      })
    }
  }

  @Builder
  directoryMorphOverlay() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 整卡表面克隆：与学习页题卡/目录行同款 MiuixCard（cardFill + MiuixShape.card 圆角 + 玻璃描边 + low 阴影）
      Column()
        .width(this.morphCardW)
        .height(this.morphCardH)
        .position({ x: this.morphCardX, y: this.morphCardY })
        .backgroundColor(MiuixColors.cardFill)
        .borderRadius(MiuixShape.card)
        .border({ width: MiuixGlass.strokeWidth, color: miuixGlassStroke() })
        .shadow(miuixShadow(MiuixGlass.low))
        .hitTestBehavior(HitTestMode.None)
        .id('directoryMorphCard')
      // 内容克隆：与目录行 QuestionFace 同构（heading + 当前标签 / 题干预览 2 行），落位时与真实行一致
      Column() {
        Row() {
          Text(this.morphHeading)
            .layoutWeight(1)
            .fontSize(MiuixTypography.body2.size)
            .fontWeight(FontWeight.Medium)
            .fontColor(MiuixColors.primary)
            .lineHeight(20)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('当前')
            .fontSize(MiuixTypography.footnote1.size)
            .fontColor(MiuixColors.onSurfaceVariantSummary)
            .margin({ left: 8 })
            .opacity(this.morphCurrentAlpha)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        Text(richPlainText(this.morphStem))
          .width('100%')
          .margin({ top: this.morphGap })
          .fontSize(this.morphFont)
          .lineHeight(this.morphLine)
          .fontColor(MiuixColors.onSurface)
          .maxLines(this.morphStemLines)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width(this.morphW)
      .position({ x: this.morphX, y: this.morphY })
      .alignItems(HorizontalAlign.Start)
      .hitTestBehavior(HitTestMode.None)
      .id('directoryMorphClone')
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  createListOverlay() {
    if (this.app.study !== null) {
      CreateListSheet({
        study: this.app.study,
        sheetHeight: this.winH * MiuixAppTokens.sheetPhoneHeightRatio,
        sheetWidth: this.createSheetWidth(),
        bottomInset: this.safeBottom,
        closing: this.createListClosing,
        onClose: () => {
          this.closeCreateList();
        },
        onClosed: () => {
          this.onCreateListClosed();
        },
        onCreate: (name: string, ids: string[]) => {
          this.confirmCreateList(name, ids);
        }
      })
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (!this.app.loaded) {
        this.loadingView()
      } else if (this.wide) {
        this.wideWorkspace()
      } else {
        this.phoneWorkspace()
      }
      if (this.nameFlight) {
        this.nameFlightOverlay()
      }
      if (this.flightActive) {
        this.flightOverlay()
      }
      if (this.directoryOpen) {
        this.directoryOverlay()
      }
      if (this.bookmarkOpen) {
        this.bookmarkOverlay()
      }
      if (this.bankMenuOpen) {
        this.bankMenuOverlay()
      }
      this.dialogOverlay()
      if (this.createListOpen) {
        this.createListOverlay()
      }
      if (this.morphActive) {
        this.directoryMorphOverlay()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(MiuixColors.surface)
    .onAreaChange((oldValue: Area, newValue: Area) => {
      this.onRootAreaChange(newValue);
    })
  }
}
