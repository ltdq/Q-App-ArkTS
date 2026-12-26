import { common } from '@kit.AbilityKit';
import { KeyboardAvoidMode, display, window } from '@kit.ArkUI';
import { picker, fileIo } from '@kit.CoreFileKit';
import { buffer } from '@kit.ArkTS';
import { getStudyModel } from '../state/QnaStore';
import { AppState, StudyModel } from '../state/StudyModel';
import { Bank, containsIgnoreCase, SEARCH_PAGE_SIZE, SearchHit, Study } from '../model/Models';
import { MiuixAppTokens, MiuixColors, MiuixSizes, MiuixSpacing, MiuixSprings, MiuixTypography } from '../miuix/MiuixTokens';
import { clampNumber, lerpNumber, miuixCurve } from '../miuix/MiuixTheme';
import { MiuixButtonRole, MiuixDialogButton, MiuixFloatingToolbar } from '../miuix/MiuixBasic';
import { MiuixPopup } from '../miuix/MiuixOverlay';
import { MIUIX_NAV_DURATION, MiuixNavDefault, MiuixNavDirection, miuixNavCurve } from '../miuix/MiuixNav';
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
  // 共享元素飞行层（题库/题单名称 ↔ 学习页顶栏标题；搜索结果题干 ↔ 学习页题干）
  @State private flightActive: boolean = false;
  @State private flightKind: number = 0;
  @State private flightText: string = '';
  @State private flightX: number = 0;
  @State private flightY: number = 0;
  @State private flightScale: number = 1;
  @State private flightTargetX: number = 0;
  @State private flightTargetY: number = 0;
  @State private flightWidth: number = 120;
  @State private hideBankId: string = '';
  @State private hideHitId: string = '';
  @State private hideLessonTitle: boolean = false;
  @State private hideLessonStem: boolean = false;
  @State private suppressLessonNav: boolean = false;
  private flightSeq: number = 0;
  private pendingImportUri: string = '';
  private searchSeq: number = 0;
  private pagerDragStart: number = 0;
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
      this.createListOpen = false;
      return true;
    }
    if (this.directoryOpen) {
      this.directoryOpen = false;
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
    if (this.wide) {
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
      }
    }
  }

  private closeAllOverlays(): void {
    this.directoryOpen = false;
    this.bookmarkOpen = false;
    this.bankMenuOpen = false;
    this.createListOpen = false;
    this.closeDialog();
  }

  private goPhonePage(index: number): void {
    if (this.wide || this.page === index) {
      return;
    }
    this.page = index;
    this.getUIContext().getFocusController().clearFocus();
    // MiuixNav Push/Pop：顶层整宽滑动 + 被覆盖层 1/4 视差与轻微透明度衰减。
    this.getUIContext().animateTo({
      duration: MIUIX_NAV_DURATION,
      curve: miuixNavCurve()
    }, () => {
      this.pagerQ = index;
    });
  }

  private overlayOpen(): boolean {
    return this.directoryOpen || this.bookmarkOpen || this.bankMenuOpen || this.createListOpen ||
      this.dialogKind !== DialogKind.None;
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

  private clearFlight(): void {
    this.flightActive = false;
    this.hideBankId = '';
    this.hideHitId = '';
    this.hideLessonTitle = false;
    this.hideLessonStem = false;
    this.suppressLessonNav = false;
  }

  private abortFlight(): void {
    this.flightSeq++;
    this.clearFlight();
  }

  // 与页面 MiuixNav 同一弹簧曲线，把克隆元素的 x/y/scale 从源矩形飞到目标矩形。
  private launchFlight(): void {
    const seq = this.flightSeq;
    this.getUIContext().animateTo({
      duration: MIUIX_NAV_DURATION,
      curve: miuixNavCurve(),
      onFinish: () => {
        if (seq !== this.flightSeq) {
          return;
        }
        this.clearFlight();
      }
    }, () => {
      this.flightX = this.flightTargetX;
      this.flightY = this.flightTargetY;
      this.flightScale = 1;
    });
  }

  // 源：题库/题单行名称文本；目标：学习页顶栏标题（20pt 标题 → 16pt 行名称缩放）。
  private beginBankFlight(bank: Bank, rect: RectVp): void {
    this.flightSeq++;
    const titleLine = MiuixTypography.title3.size * 1.4;
    const targetX = this.safeLeft + MiuixSpacing.topBarHorizontal;
    const targetY = this.safeTop + (MiuixSizes.topAppBarButton - titleLine) / 2;
    const buttonsReserve = MiuixSizes.topAppBarButton * 2 + 8 + MiuixSpacing.topBarHorizontal + 8;
    const width = Math.max(80, this.winW - targetX - this.safeRight - buttonsReserve);
    const scale = MiuixTypography.body1.size / MiuixTypography.title3.size;
    const sourceX = rect.x + MiuixSpacing.listRowPaddingHorizontal + (bank.isList ? 32 : 0);
    const sourceY = rect.y + Math.max(0, (rect.h - titleLine * scale) / 2);
    this.flightKind = 0;
    this.flightText = bank.name;
    this.flightWidth = width;
    this.flightX = sourceX;
    this.flightY = sourceY;
    this.flightScale = scale;
    this.flightTargetX = targetX;
    this.flightTargetY = targetY;
    this.hideBankId = bank.id;
    this.hideHitId = '';
    this.hideLessonTitle = true;
    this.hideLessonStem = false;
    this.suppressLessonNav = true;
    this.flightActive = true;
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
    this.flightKind = 1;
    this.flightText = hit.stem;
    this.flightWidth = width;
    this.flightX = sourceX;
    this.flightY = sourceY;
    this.flightScale = scale;
    this.flightTargetX = targetX;
    this.flightTargetY = targetY;
    this.hideBankId = '';
    this.hideHitId = hit.id;
    this.hideLessonTitle = false;
    this.hideLessonStem = true;
    this.suppressLessonNav = true;
    this.flightActive = true;
  }

  private selectBank(bank: Bank, rect: RectVp): void {
    if (bank.size <= 0) {
      return;
    }
    const study = this.app.study;
    const isPhone = !this.wide;
    if (study !== null && study.bank.id === bank.id) {
      if (isPhone) {
        this.beginBankFlight(bank, rect);
        this.goPhonePage(0);
        this.launchFlight();
      }
      return;
    }
    const model = this.model;
    if (model === null) {
      return;
    }
    let seq = 0;
    if (isPhone) {
      this.beginBankFlight(bank, rect);
      seq = this.flightSeq;
    }
    const bankId = bank.id;
    // 等一帧让 suppressNav / hide 标记先传到学习页，避免切库瞬间旧题内容再叠一次内部 MiuixNav。
    setTimeout(() => {
      if (isPhone && seq !== this.flightSeq) {
        return;
      }
      model.select(bankId).then((): void => {
        const current = this.model === null ? null : this.model.snapshot.study;
        const ok = current !== null && current.bank.id === bankId;
        if (!isPhone) {
          return;
        }
        if (seq !== this.flightSeq) {
          return;
        }
        if (ok) {
          this.goPhonePage(0);
          this.launchFlight();
        } else {
          this.abortFlight();
        }
      }).catch((): void => {
        if (isPhone && seq === this.flightSeq) {
          this.abortFlight();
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
    let seq = 0;
    if (isPhone) {
      this.beginStemFlight(hit, rect);
      seq = this.flightSeq;
    }
    // 同上：先让学习页拿到 suppressNav=true / hideStem=true，再切题并开始共享飞行。
    setTimeout(() => {
      if (isPhone && seq !== this.flightSeq) {
        return;
      }
      model.openQuestion(hit.bankId, hit.id).then((): void => {
        const current = this.model === null ? null : this.model.snapshot.study;
        const ok = current !== null && current.bank.id === hit.bankId && current.items[current.position].id === hit.id;
        if (!isPhone) {
          return;
        }
        if (seq !== this.flightSeq) {
          return;
        }
        if (ok) {
          this.goPhonePage(0);
          this.launchFlight();
        } else {
          this.abortFlight();
        }
      }).catch((): void => {
        if (isPhone && seq === this.flightSeq) {
          this.abortFlight();
        }
      });
    }, 50);
  }

  private jumpFromDirectory(index: number): void {
    this.directoryOpen = false;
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
    this.createListOpen = false;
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
          locked: this.directoryOpen,
          safeTop: this.safeTop,
          safeBottom: this.safeBottom,
          safeLeft: this.safeLeft,
          safeRight: this.safeRight,
          viewportWidth: Math.max(0, this.winW - this.safeLeft - this.safeRight - this.sidebarInset()),
          onBookmark: () => {
            this.openBookmark();
          },
          onDirectory: () => {
            this.directoryOpen = true;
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
          onSelectBank: (bank: Bank, rect: RectVp) => {
            this.selectBank(bank, rect);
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
        // 学习页（底层）：切到题库时作为被覆盖层向左视差 1/4 并轻微衰减（MiuixNav Push）。
        Stack() {
          if (this.app.study !== null) {
            LessonPage({
              study: this.app.study,
              wide: false,
              inset: 0,
              titleOffset: 0,
              locked: this.directoryOpen,
              safeTop: this.safeTop,
              safeBottom: this.safeBottom,
              safeLeft: this.safeLeft,
              safeRight: this.safeRight,
              viewportWidth: Math.max(0, this.winW - this.safeLeft - this.safeRight),
              hideTitle: this.hideLessonTitle,
              hideStem: this.hideLessonStem,
              suppressNav: this.suppressLessonNav,
              onBookmark: () => {
                this.openBookmark();
              },
              onDirectory: () => {
                this.directoryOpen = true;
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
        .translate({ x: MiuixNavDefault.coveredX(this.winW, this.pagerQ, MiuixNavDirection.Push) })
        .opacity(MiuixNavDefault.coveredOpacity(this.pagerQ, MiuixNavDirection.Push))
        .hitTestBehavior(this.pagerQ >= 0.98 ? HitTestMode.None : HitTestMode.Default)
        // 题库页（顶层）：整宽从右侧滑入；返回时向右整宽滑出，学习页从左侧 1/4 视差回位。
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
            onSelectBank: (bank: Bank, rect: RectVp) => {
              this.selectBank(bank, rect);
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
        .translate({ x: MiuixNavDefault.topX(this.winW, this.pagerQ, MiuixNavDirection.Push) })
        .hitTestBehavior(this.pagerQ <= 0.02 ? HitTestMode.None : HitTestMode.Default)
      }
      .width('100%')
      .height('100%')
      .clip(true)
      .id('phonePager')
      .gesture(
        PanGesture({ fingers: 1, direction: PanDirection.Horizontal, distance: 12 })
          .onActionStart(() => {
            this.pagerDragStart = this.pagerQ;
          })
          .onActionUpdate((event: GestureEvent) => {
            if (this.overlayOpen() || this.wide) {
              return;
            }
            const width = Math.max(1, this.winW);
            // 左滑（offsetX 为负）拉出题库页，右滑拉回学习页。
            const q = clampNumber(this.pagerDragStart - event.offsetX / width, 0, 1);
            this.pagerQ = q;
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
            this.getUIContext().animateTo({
              duration: MIUIX_NAV_DURATION,
              curve: miuixNavCurve()
            }, () => {
              this.pagerQ = destination;
            });
          })
          .onActionCancel(() => {
            const destination = this.page;
            this.getUIContext().animateTo({
              duration: MIUIX_NAV_DURATION,
              curve: miuixNavCurve()
            }, () => {
              this.pagerQ = destination;
            });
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
  flightOverlay() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.flightKind === 0) {
        Text(this.flightText)
          .fontSize(MiuixTypography.title3.size)
          .fontWeight(FontWeight.Medium)
          .fontColor(MiuixColors.onSurface)
          .lineHeight(MiuixTypography.title3.size * 1.4)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width(this.flightWidth)
          .position({ x: this.flightX, y: this.flightY })
          .scale({ x: this.flightScale, y: this.flightScale, centerX: 0, centerY: 0 })
          .id('sharedFlightTitle')
      } else {
        Text(richPlainText(this.flightText))
          .fontSize(MiuixAppTokens.questionStemFontSize)
          .lineHeight(MiuixAppTokens.questionStemFontSize * MiuixAppTokens.richTextLineHeightMultiplier)
          .fontColor(MiuixColors.onSurface)
          .width(this.flightWidth)
          .position({ x: this.flightX, y: this.flightY })
          .scale({ x: this.flightScale, y: this.flightScale, centerX: 0, centerY: 0 })
          .id('sharedFlightStem')
      }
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
        onClose: () => {
          this.directoryOpen = false;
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
  createListOverlay() {
    if (this.app.study !== null) {
      CreateListSheet({
        study: this.app.study,
        sheetHeight: this.winH * MiuixAppTokens.sheetPhoneHeightRatio,
        sheetWidth: this.createSheetWidth(),
        bottomInset: this.safeBottom,
        onClose: () => {
          this.createListOpen = false;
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
    }
    .width('100%')
    .height('100%')
    .backgroundColor(MiuixColors.surface)
    .onAreaChange((oldValue: Area, newValue: Area) => {
      this.onRootAreaChange(newValue);
    })
  }
}
