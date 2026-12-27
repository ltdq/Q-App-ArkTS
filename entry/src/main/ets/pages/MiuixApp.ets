import { common } from '@kit.AbilityKit';
import { KeyboardAvoidMode } from '@kit.ArkUI';
import { picker, fileIo } from '@kit.CoreFileKit';
import { buffer } from '@kit.ArkTS';
import { MiuixCanvasHost } from '../miuix/canvas/MiuixCanvasHost';
import { buildMiuixLabScene } from '../components/MiuixLabScene';
import { buildMiuixLibraryLabScene } from '../components/MiuixLibraryLabScene';
import { MiuixSceneNode, MiuixViewport } from '../miuix/canvas/MiuixCanvasCore';
import { getStudyModel } from '../state/QnaStore';
import { AppState, StudyModel } from '../state/StudyModel';
import { Bank, SEARCH_PAGE_SIZE, SearchHit } from '../model/Models';

// 自绘 Q-App 统一入口：学习页与题库/收藏页共用真实 StudyModel 与底部“学习/题库”导航。
@Entry
@Component
struct MiuixAppPage {
  @State private app: AppState = new AppState(false, null, null, []);
  @State private page: number = 0;
  // 学习页
  @State private sheetOpen: boolean = false;
  @State private studyQuery: string = '';
  @State private studySearchFocused: boolean = false;
  @State private sheetScrollOffset: number = 0;
  @State private headerRevision: string = 'q:|s:0';
  @State private headerFrozen: boolean = false;
  @State private headerFreezeOffset: number = 0;
  @State private studyScrollOffset: number = 0;
  // 题库/收藏页
  @State private libTab: number = 0;
  @State private libQuery: string = '';
  @State private libSearchFocused: boolean = false;
  @State private libHits: SearchHit[] = [];
  @State private libHitsDone: boolean = true;
  @State private libHitsLoading: boolean = false;
  @State private libSelectedId: string = '';
  @State private libScrollOffset: number = 0;
  @State private dialogMode: number = 0;
  @State private dialogName: string = '';
  @State private dialogFocused: boolean = false;
  @State private dialogBankId: string = '';
  @State private dialogBankName: string = '';
  @State private dialogBankIsList: boolean = false;
  @State private menuId: string = '';
  @State private menuX: number = 0;
  @State private menuY: number = 0;
  // 缓存修订
  @State private barRevision: number = 0;
  @State private dataRevision: number = 0;
  @State private version: number = 0;
  private lastItemId: string = '';
  private importUri: string = '';
  private searchTimer: number = -1;
  private searchSeq: number = 0;
  private model: StudyModel | null = null;
  private unsubscribe: (() => void) | null = null;
  private unsubscribeMessages: (() => void) | null = null;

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
    model.start().catch((): void => {
    });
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
    if (this.searchTimer >= 0) {
      clearTimeout(this.searchTimer);
      this.searchTimer = -1;
    }
    this.searchSeq++;
    this.model = null;
  }

  onBackPress(): boolean {
    if (this.page === 0) {
      if (this.sheetOpen) {
        this.closeSheet();
        return true;
      }
      return false;
    }
    if (this.menuId.length > 0) {
      this.menuId = '';
      this.version++;
      return true;
    }
    if (this.dialogMode > 0) {
      this.resetDialog();
      this.version++;
      return true;
    }
    this.closeToStudy();
    return true;
  }

  private onState(state: AppState): void {
    this.app = state;
    this.libSelectedId = state.study !== null ? state.study.bank.id : '';
    let itemId = '';
    if (state.study !== null && state.study.items.length > 0) {
      itemId = state.study.items[state.study.position].id;
    }
    if (itemId !== this.lastItemId) {
      // 换题/换库后回到学习页顶部；作答/显隐解析不改变滚动位置。
      this.studyScrollOffset = 0;
      this.lastItemId = itemId;
    }
    this.dataRevision++;
    this.barRevision++;
    this.version++;
  }

  private currentItemId(): string {
    const study = this.app.study;
    if (study !== null && study.items.length > 0) {
      return study.items[study.position].id;
    }
    return '';
  }

  private findBank(id: string): Bank | null {
    for (let i = 0; i < this.app.banks.length; i++) {
      if (this.app.banks[i].id === id) {
        return this.app.banks[i];
      }
    }
    return null;
  }

  private closeToStudy(): void {
    this.sheetOpen = false;
    this.studySearchFocused = false;
    this.libSearchFocused = false;
    this.page = 0;
    this.barRevision++;
    this.version++;
  }

  private onSelectPage = (index: number): void => {
    if (index === this.page) {
      return;
    }
    if (index === 0) {
      this.closeToStudy();
      return;
    }
    // 切到题库页：结束学习页 Sheet 与输入态，避免隐藏的输入覆盖层残留。
    this.sheetOpen = false;
    this.studySearchFocused = false;
    this.libSearchFocused = false;
    this.page = 1;
    this.barRevision++;
    this.version++;
  };

  // ---- 学习页 ----

  private currentHeaderRevision(): string {
    if (this.studySearchFocused) {
      return 'search-editing';
    }
    return 'q:' + this.studyQuery + '|s:' + this.sheetScrollOffset.toString();
  }

  private openSheet = (): void => {
    if (this.app.study === null) {
      return;
    }
    this.sheetOpen = true;
    this.studyQuery = '';
    this.studySearchFocused = false;
    this.sheetScrollOffset = 0;
    this.headerFrozen = false;
    this.headerFreezeOffset = 0;
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
  };

  private closeSheet(): void {
    this.sheetOpen = false;
    this.studySearchFocused = false;
    this.headerFrozen = false;
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
  }

  private onStudyQueryChange = (text: string): void => {
    if (text === this.studyQuery) {
      return;
    }
    this.studyQuery = text;
    this.sheetScrollOffset = 0;
    this.headerFrozen = false;
    if (!this.studySearchFocused) {
      this.headerRevision = this.currentHeaderRevision();
    }
    this.version++;
  };

  private onStudySearchFocus = (): void => {
    if (this.studySearchFocused) {
      return;
    }
    this.studySearchFocused = true;
    this.headerFrozen = false;
    this.headerRevision = 'search-editing';
    this.version++;
  };

  private onStudySearchBlur = (): void => {
    if (!this.studySearchFocused) {
      return;
    }
    this.studySearchFocused = false;
    this.headerFrozen = false;
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
  };

  private onSheetScroll = (offset: number): void => {
    if (!this.headerFrozen) {
      this.headerFrozen = true;
      this.headerFreezeOffset = this.sheetScrollOffset;
    }
    this.sheetScrollOffset = offset;
    this.version++;
  };

  private onSheetScrollEnd = (): void => {
    this.headerFrozen = false;
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
  };

  private onStudyScroll = (offset: number): void => {
    this.studyScrollOffset = offset;
    this.version++;
  };

  private onStudyScrollEnd = (): void => {
    this.barRevision++;
    this.version++;
  };

  private onOptionTap = (index: number): void => {
    const study = this.app.study;
    const model = this.model;
    if (study === null || model === null || study.answer !== null) {
      return;
    }
    model.respond(index).catch((): void => {
    });
  };

  private onToggleExplain = (): void => {
    const study = this.app.study;
    const model = this.model;
    if (study === null || model === null) {
      return;
    }
    if (study.answer === null) {
      model.respond(-1).catch((): void => {
      });
    } else {
      model.focus(study.position).catch((): void => {
      });
    }
  };

  private onPrev = (): void => {
    const study = this.app.study;
    const model = this.model;
    if (study === null || model === null || study.position <= 0) {
      return;
    }
    this.studyScrollOffset = 0;
    this.version++;
    model.focus(study.position - 1).catch((): void => {
    });
  };

  private onNext = (): void => {
    const study = this.app.study;
    const model = this.model;
    if (study === null || model === null || study.items.length <= 1) {
      return;
    }
    const next = study.position >= study.items.length - 1 ? 0 : study.position + 1;
    this.studyScrollOffset = 0;
    this.version++;
    model.focus(next).catch((): void => {
    });
  };

  private onFocusItem = (index: number): void => {
    const study = this.app.study;
    const model = this.model;
    if (study === null || model === null || index < 0 || index >= study.items.length) {
      return;
    }
    this.sheetOpen = false;
    this.studySearchFocused = false;
    this.studyScrollOffset = 0;
    this.headerFrozen = false;
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
    model.focus(index).catch((): void => {
    });
  };

  // ---- 题库/收藏页 ----

  private onLibTabChange = (index: number): void => {
    if (index === this.libTab) {
      return;
    }
    this.libTab = index;
    this.libScrollOffset = 0;
    this.barRevision++;
    this.version++;
  };

  private onLibQueryChange = (text: string): void => {
    if (text === this.libQuery) {
      return;
    }
    this.libQuery = text;
    this.libScrollOffset = 0;
    this.restartLibSearch();
    this.version++;
  };

  private restartLibSearch(): void {
    if (this.searchTimer >= 0) {
      clearTimeout(this.searchTimer);
      this.searchTimer = -1;
    }
    this.searchSeq++;
    const seq = this.searchSeq;
    const query = this.libQuery.trim();
    this.libHits = [];
    this.libHitsLoading = query.length > 0;
    this.libHitsDone = query.length === 0;
    this.dataRevision++;
    if (!this.libSearchFocused) {
      this.barRevision++;
    }
    const model = this.model;
    if (query.length === 0 || model === null) {
      return;
    }
    this.searchTimer = setTimeout((): void => {
      this.searchTimer = -1;
      this.runLibSearch(query, seq);
    }, 140);
  }

  private runLibSearch(query: string, seq: number): void {
    const model = this.model;
    if (model === null) {
      this.libHitsLoading = false;
      this.version++;
      return;
    }
    model.search(query, 0).then((page: SearchHit[]): void => {
      if (seq !== this.searchSeq) {
        return;
      }
      this.libHits = page;
      this.libHitsDone = page.length < SEARCH_PAGE_SIZE;
      this.libHitsLoading = false;
      this.dataRevision++;
      if (!this.libSearchFocused) {
        this.barRevision++;
      }
      this.version++;
    }).catch((): void => {
      if (seq !== this.searchSeq) {
        return;
      }
      this.libHitsLoading = false;
      this.libHitsDone = true;
      this.dataRevision++;
      this.version++;
    });
  }

  private onLoadMoreHits = (): void => {
    const query = this.libQuery.trim();
    const model = this.model;
    if (query.length === 0 || this.libHitsDone || this.libHitsLoading || model === null) {
      return;
    }
    const seq = this.searchSeq;
    const after = this.libHits.length > 0 ? this.libHits[this.libHits.length - 1].cursor : 0;
    this.libHitsLoading = true;
    this.version++;
    model.search(query, after).then((page: SearchHit[]): void => {
      if (seq !== this.searchSeq) {
        return;
      }
      this.libHits = this.libHits.concat(page);
      this.libHitsDone = page.length < SEARCH_PAGE_SIZE;
      this.libHitsLoading = false;
      this.dataRevision++;
      if (!this.libSearchFocused) {
        this.barRevision++;
      }
      this.version++;
    }).catch((): void => {
      if (seq !== this.searchSeq) {
        return;
      }
      this.libHitsLoading = false;
      this.libHitsDone = true;
      this.dataRevision++;
      this.version++;
    });
  };

  private onOpenHit = (hit: SearchHit): void => {
    const model = this.model;
    if (model === null) {
      return;
    }
    this.libSearchFocused = false;
    this.menuId = '';
    this.version++;
    model.openQuestion(hit.bankId, hit.id).then((): void => {
      if (this.page === 1) {
        this.onSelectPage(0);
      }
    }).catch((): void => {
    });
  };

  private onLibSearchFocus = (): void => {
    if (this.libSearchFocused) {
      return;
    }
    this.libSearchFocused = true;
    this.version++;
  };

  private onLibSearchBlur = (): void => {
    if (!this.libSearchFocused) {
      return;
    }
    this.libSearchFocused = false;
    this.barRevision++;
    this.version++;
  };

  private onLibScroll = (offset: number): void => {
    this.libScrollOffset = offset;
    this.version++;
  };

  private onLibScrollEnd = (): void => {
    this.barRevision++;
    this.version++;
  };

  private onLibSelect = (id: string): void => {
    const model = this.model;
    const bank = this.findBank(id);
    if (model === null || bank === null || bank.size <= 0) {
      return;
    }
    const current = this.app.study;
    if (current !== null && current.bank.id === id) {
      // 当前题库/题单：直接回学习页，不重置作答状态。
      this.onSelectPage(0);
      return;
    }
    model.select(id).then((): void => {
      const study = this.app.study;
      if (study !== null && study.bank.id === id) {
        this.onSelectPage(0);
      }
    }).catch((): void => {
    });
  };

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
    } finally {
      if (file !== null) {
        try {
          fileIo.closeSync(file);
        } catch (closeError) {
        }
      }
    }
  }

  private onActionImport = (): void => {
    this.libSearchFocused = false;
    this.menuId = '';
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      const documentPicker = new picker.DocumentViewPicker(context);
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 1;
      documentPicker.select(options).then((uris: string[]): void => {
        if (uris.length === 0) {
          return;
        }
        this.importUri = uris[0];
        this.dialogMode = 1;
        this.dialogName = this.suggestedImportName(this.importUri);
        this.dialogBankId = '';
        this.dialogBankName = '';
        this.dialogBankIsList = false;
        this.dialogFocused = false;
        this.version++;
      }).catch((): void => {
      });
    } catch (error) {
    }
  };

  private onActionNewList = (): void => {
    this.libSearchFocused = false;
    this.menuId = '';
    this.importUri = '';
    this.dialogMode = 2;
    this.dialogName = '';
    this.dialogBankId = '';
    this.dialogBankName = '';
    this.dialogBankIsList = false;
    this.dialogFocused = false;
    this.version++;
  };

  private resetDialog(): void {
    this.dialogMode = 0;
    this.dialogName = '';
    this.dialogFocused = false;
    this.dialogBankId = '';
    this.dialogBankName = '';
    this.dialogBankIsList = false;
    this.importUri = '';
  }

  private onDialogCancel = (): void => {
    this.resetDialog();
    this.version++;
  };

  private onDialogConfirm = (): void => {
    const mode = this.dialogMode;
    const name = this.dialogName.trim();
    const bankId = this.dialogBankId;
    const uri = this.importUri;
    const model = this.model;
    this.resetDialog();
    this.version++;
    if (model === null) {
      return;
    }
    if (mode === 1) {
      if (uri.length > 0) {
        model.importBank(name.length > 0 ? name : null, async (): Promise<string> => this.readUri(uri)).catch((): void => {
        });
      }
    } else if (mode === 2) {
      if (name.length > 0) {
        model.createList(name, []).catch((): void => {
        });
      }
    } else if (mode === 3) {
      if (name.length > 0) {
        model.rename(bankId, name).catch((): void => {
        });
      }
    } else if (mode === 4) {
      model.remove(bankId).catch((): void => {
      });
    }
  };

  private onDialogNameChange = (text: string): void => {
    if (text === this.dialogName) {
      return;
    }
    this.dialogName = text;
    this.version++;
  };

  private onDialogFocus = (): void => {
    if (this.dialogFocused) {
      return;
    }
    this.dialogFocused = true;
    this.version++;
  };

  private onDialogBlur = (): void => {
    if (!this.dialogFocused) {
      return;
    }
    this.dialogFocused = false;
    this.version++;
  };

  private onLongPress = (id: string, px: number, py: number): void => {
    this.menuId = id;
    this.menuX = px;
    this.menuY = py;
    this.version++;
  };

  private onMenuRename = (id: string): void => {
    const bank = this.findBank(id);
    this.menuId = '';
    if (bank === null) {
      this.version++;
      return;
    }
    this.libSearchFocused = false;
    this.dialogBankId = bank.id;
    this.dialogBankName = bank.name;
    this.dialogBankIsList = bank.isList;
    this.dialogMode = 3;
    this.dialogName = bank.name;
    this.dialogFocused = false;
    this.version++;
  };

  private onMenuRemove = (id: string): void => {
    const bank = this.findBank(id);
    this.menuId = '';
    if (bank === null) {
      this.version++;
      return;
    }
    this.libSearchFocused = false;
    this.dialogBankId = bank.id;
    this.dialogBankName = bank.name;
    this.dialogBankIsList = bank.isList;
    this.dialogMode = 4;
    this.dialogName = '';
    this.dialogFocused = false;
    this.version++;
  };

  private onMenuDismiss = (): void => {
    if (this.menuId === '') {
      return;
    }
    this.menuId = '';
    this.version++;
  };

  private buildScene(viewport: MiuixViewport): MiuixSceneNode {
    if (this.page === 0) {
      return buildMiuixLabScene(viewport, {
        study: this.app.study,
        loaded: this.app.loaded,
        loadError: this.app.loadError ?? '',
        sheetOpen: this.sheetOpen,
        query: this.studyQuery,
        searchFocused: this.studySearchFocused,
        sheetScrollOffset: this.sheetScrollOffset,
        headerRevision: this.headerRevision,
        headerFrozen: this.headerFrozen,
        headerFreezeOffset: this.headerFreezeOffset,
        studyScrollOffset: this.studyScrollOffset,
        barRevision: this.barRevision
      }, {
        onOpenSheet: this.openSheet,
        onCloseSheet: this.closeSheet,
        onQueryChange: this.onStudyQueryChange,
        onSearchFocus: this.onStudySearchFocus,
        onSearchBlur: this.onStudySearchBlur,
        onSheetScroll: this.onSheetScroll,
        onSheetScrollEnd: this.onSheetScrollEnd,
        onStudyScroll: this.onStudyScroll,
        onStudyScrollEnd: this.onStudyScrollEnd,
        onOptionTap: this.onOptionTap,
        onToggleExplain: this.onToggleExplain,
        onPrev: this.onPrev,
        onNext: this.onNext,
        onFocusItem: this.onFocusItem,
        onSelectPage: this.onSelectPage
      });
    }
    return buildMiuixLibraryLabScene(viewport, {
      tab: this.libTab,
      query: this.libQuery,
      searchFocused: this.libSearchFocused,
      selectedId: this.libSelectedId,
      scrollOffset: this.libScrollOffset,
      dialogMode: this.dialogMode,
      dialogName: this.dialogName,
      dialogFocused: this.dialogFocused,
      menuId: this.menuId,
      menuX: this.menuX,
      menuY: this.menuY,
      barRevision: this.barRevision,
      banks: this.app.banks,
      loaded: this.app.loaded,
      loadError: this.app.loadError ?? '',
      dataRevision: this.dataRevision,
      dialogBankName: this.dialogBankName,
      dialogBankIsList: this.dialogBankIsList,
      hits: this.libHits,
      hitsDone: this.libHitsDone,
      hitsLoading: this.libHitsLoading,
      currentItemId: this.currentItemId()
    }, {
      onTabChange: this.onLibTabChange,
      onQueryChange: this.onLibQueryChange,
      onSearchFocus: this.onLibSearchFocus,
      onSearchBlur: this.onLibSearchBlur,
      onSelect: this.onLibSelect,
      onScroll: this.onLibScroll,
      onScrollEnd: this.onLibScrollEnd,
      onActionImport: this.onActionImport,
      onActionNewList: this.onActionNewList,
      onDialogCancel: this.onDialogCancel,
      onDialogConfirm: this.onDialogConfirm,
      onDialogNameChange: this.onDialogNameChange,
      onDialogFocus: this.onDialogFocus,
      onDialogBlur: this.onDialogBlur,
      onLongPress: this.onLongPress,
      onMenuRename: this.onMenuRename,
      onMenuRemove: this.onMenuRemove,
      onMenuDismiss: this.onMenuDismiss,
      onSelectPage: this.onSelectPage,
      onOpenHit: this.onOpenHit,
      onLoadMoreHits: this.onLoadMoreHits
    });
  }

  build() {
    Column() {
      MiuixCanvasHost({
        sceneBuilder: (viewport: MiuixViewport): MiuixSceneNode => this.buildScene(viewport),
        sceneVersion: this.version
      })
    }
    .width('100%')
    .height('100%')
  }
}
