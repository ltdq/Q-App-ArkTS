import { common } from '@kit.AbilityKit';
import { KeyboardAvoidMode } from '@kit.ArkUI';
import { picker, fileIo } from '@kit.CoreFileKit';
import { buffer } from '@kit.ArkTS';
import { MiuixCanvasHost } from '../miuix/canvas/MiuixCanvasHost';
import { buildMiuixLibraryLabScene } from '../components/MiuixLibraryLabScene';
import { MiuixSceneNode, MiuixViewport } from '../miuix/canvas/MiuixCanvasCore';
import { getStudyModel } from '../state/QnaStore';
import { AppState, StudyModel } from '../state/StudyModel';
import { Bank, SEARCH_PAGE_SIZE, SearchHit } from '../model/Models';

@Entry
@Component
struct MiuixLibraryLabPage {
  @State private app: AppState = new AppState(false, null, null, []);
  @State private tab: number = 0;
  @State private query: string = '';
  @State private searchFocused: boolean = false;
  @State private hits: SearchHit[] = [];
  @State private hitsDone: boolean = true;
  @State private hitsLoading: boolean = false;
  @State private selectedId: string = '';
  @State private scrollOffset: number = 0;
  @State private dialogMode: number = 0;
  @State private dialogName: string = '';
  @State private dialogFocused: boolean = false;
  @State private dialogBankId: string = '';
  @State private dialogBankName: string = '';
  @State private dialogBankIsList: boolean = false;
  @State private menuId: string = '';
  @State private menuX: number = 0;
  @State private menuY: number = 0;
  // 底部玻璃手机栏的背景缓存修订：滚动结束/搜索失焦/切 Tab/数据或选中项变化后递增。
  @State private barRevision: number = 0;
  // 真实数据变更修订，参与菜单/对话框玻璃底图的缓存键。
  @State private dataRevision: number = 0;
  @State private version: number = 0;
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

  private onState(state: AppState): void {
    this.app = state;
    const nextSelected = state.study !== null ? state.study.bank.id : '';
    this.selectedId = nextSelected;
    // 真实数据/当前题库变化后，页面背后的列表与底栏玻璃底图都可能变化。
    this.dataRevision++;
    this.barRevision++;
    this.version++;
  }

  private findBank(id: string): Bank | null {
    for (let i = 0; i < this.app.banks.length; i++) {
      if (this.app.banks[i].id === id) {
        return this.app.banks[i];
      }
    }
    return null;
  }

  private onTabChange = (index: number): void => {
    if (index === this.tab) {
      return;
    }
    this.tab = index;
    this.scrollOffset = 0;
    this.barRevision++;
    this.version++;
  };

  private onQueryChange = (text: string): void => {
    if (text === this.query) {
      return;
    }
    this.query = text;
    this.scrollOffset = 0;
    this.restartSearch();
    this.version++;
  };

  private restartSearch(): void {
    if (this.searchTimer >= 0) {
      clearTimeout(this.searchTimer);
      this.searchTimer = -1;
    }
    this.searchSeq++;
    const seq = this.searchSeq;
    const query = this.query.trim();
    this.hits = [];
    this.hitsLoading = query.length > 0;
    this.hitsDone = query.length === 0;
    this.dataRevision++;
    if (!this.searchFocused) {
      this.barRevision++;
    }
    const model = this.model;
    if (query.length === 0 || model === null) {
      return;
    }
    this.searchTimer = setTimeout((): void => {
      this.searchTimer = -1;
      this.runSearch(query, seq);
    }, 140);
  }

  private runSearch(query: string, seq: number): void {
    const model = this.model;
    if (model === null) {
      this.hitsLoading = false;
      this.version++;
      return;
    }
    model.search(query, 0).then((page: SearchHit[]): void => {
      if (seq !== this.searchSeq) {
        return;
      }
      this.hits = page;
      this.hitsDone = page.length < SEARCH_PAGE_SIZE;
      this.hitsLoading = false;
      this.dataRevision++;
      if (!this.searchFocused) {
        this.barRevision++;
      }
      this.version++;
    }).catch((): void => {
      if (seq !== this.searchSeq) {
        return;
      }
      this.hitsLoading = false;
      this.hitsDone = true;
      this.dataRevision++;
      this.version++;
    });
  }

  private onLoadMoreHits = (): void => {
    const query = this.query.trim();
    const model = this.model;
    if (query.length === 0 || this.hitsDone || this.hitsLoading || model === null) {
      return;
    }
    const seq = this.searchSeq;
    const after = this.hits.length > 0 ? this.hits[this.hits.length - 1].cursor : 0;
    this.hitsLoading = true;
    this.version++;
    model.search(query, after).then((page: SearchHit[]): void => {
      if (seq !== this.searchSeq) {
        return;
      }
      this.hits = this.hits.concat(page);
      this.hitsDone = page.length < SEARCH_PAGE_SIZE;
      this.hitsLoading = false;
      this.dataRevision++;
      if (!this.searchFocused) {
        this.barRevision++;
      }
      this.version++;
    }).catch((): void => {
      if (seq !== this.searchSeq) {
        return;
      }
      this.hitsLoading = false;
      this.hitsDone = true;
      this.dataRevision++;
      this.version++;
    });
  };

  private onOpenHit = (hit: SearchHit): void => {
    const model = this.model;
    if (model === null) {
      return;
    }
    this.searchFocused = false;
    this.version++;
    model.openQuestion(hit.bankId, hit.id).then((): void => {
      this.getUIContext().getPromptAction().showToast({ message: '已定位题目；学习页在统一入口中查看', duration: 2000 });
    }).catch((): void => {
    });
  };

  private currentItemId(): string {
    const study = this.app.study;
    if (study !== null && study.items.length > 0) {
      return study.items[study.position].id;
    }
    return '';
  }

  private onSearchFocus = (): void => {
    if (this.searchFocused) {
      return;
    }
    this.searchFocused = true;
    this.version++;
  };

  private onSearchBlur = (): void => {
    if (!this.searchFocused) {
      return;
    }
    this.searchFocused = false;
    this.barRevision++;
    this.version++;
  };

  private onSelect = (id: string): void => {
    const bank = this.findBank(id);
    const model = this.model;
    if (bank === null || model === null || bank.size <= 0) {
      return;
    }
    model.select(id).catch((): void => {
    });
  };

  private onScroll = (offset: number): void => {
    this.scrollOffset = offset;
    this.version++;
  };

  private onScrollEnd = (): void => {
    this.barRevision++;
    this.version++;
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
    this.searchFocused = false;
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
    this.searchFocused = false;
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
    this.searchFocused = false;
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
    this.searchFocused = false;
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

  private onSelectPage = (index: number): void => {
    if (index === 1) {
      return;
    }
    this.getUIContext().getPromptAction().showToast({ message: '学习页尚未接入此入口', duration: 2000 });
  };

  build() {
    Column() {
      MiuixCanvasHost({
        sceneBuilder: (viewport: MiuixViewport): MiuixSceneNode =>
          buildMiuixLibraryLabScene(viewport, {
            tab: this.tab,
            query: this.query,
            searchFocused: this.searchFocused,
            selectedId: this.selectedId,
            scrollOffset: this.scrollOffset,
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
            hits: this.hits,
            hitsDone: this.hitsDone,
            hitsLoading: this.hitsLoading,
            currentItemId: this.currentItemId()
          }, {
            onTabChange: this.onTabChange,
            onQueryChange: this.onQueryChange,
            onSearchFocus: this.onSearchFocus,
            onSearchBlur: this.onSearchBlur,
            onSelect: this.onSelect,
            onScroll: this.onScroll,
            onScrollEnd: this.onScrollEnd,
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
          }),
        sceneVersion: this.version
      })
    }
    .width('100%')
    .height('100%')
  }
}
