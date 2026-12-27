import { common } from '@kit.AbilityKit';
import { KeyboardAvoidMode } from '@kit.ArkUI';
import { MiuixCanvasHost } from '../miuix/canvas/MiuixCanvasHost';
import { buildMiuixLabScene } from '../components/MiuixLabScene';
import { MiuixSceneNode, MiuixViewport } from '../miuix/canvas/MiuixCanvasCore';
import { getStudyModel } from '../state/QnaStore';
import { AppState, StudyModel } from '../state/StudyModel';

@Entry
@Component
struct MiuixLabPage {
  @State private app: AppState = new AppState(false, null, null, []);
  @State private sheetOpen: boolean = false;
  @State private query: string = '';
  @State private searchFocused: boolean = false;
  @State private sheetScrollOffset: number = 0;
  // 控制 Header 渐进带缓存修订号：拖动/输入期间保持不动，结束后再更新以重算一次。
  @State private headerRevision: string = 'q:|s:0';
  // 拖动目录期间冻结 Header 带的采样偏移，避免每帧重算渐进模糊。
  @State private headerFrozen: boolean = false;
  @State private headerFreezeOffset: number = 0;
  @State private studyScrollOffset: number = 0;
  // 底部玻璃手机栏的背景缓存修订：滚动结束/模型状态变化后递增。
  @State private barRevision: number = 0;
  @State private version: number = 0;
  private lastItemId: string = '';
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
    this.model = null;
  }

  onBackPress(): boolean {
    if (this.sheetOpen) {
      this.closeSheet();
      return true;
    }
    return false;
  }

  private onState(state: AppState): void {
    this.app = state;
    let itemId = '';
    if (state.study !== null && state.study.items.length > 0) {
      itemId = state.study.items[state.study.position].id;
    }
    if (itemId !== this.lastItemId) {
      // 换题/换库后回到题目顶部；作答/显隐解析不改变滚动位置。
      this.studyScrollOffset = 0;
      this.lastItemId = itemId;
    }
    this.barRevision++;
    this.version++;
  }

  private currentHeaderRevision(): string {
    if (this.searchFocused) {
      return 'search-editing';
    }
    return 'q:' + this.query + '|s:' + this.sheetScrollOffset.toString();
  }

  private openSheet = (): void => {
    if (this.app.study === null) {
      return;
    }
    this.sheetOpen = true;
    this.query = '';
    this.searchFocused = false;
    this.sheetScrollOffset = 0;
    this.headerFrozen = false;
    this.headerFreezeOffset = 0;
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
  };

  private closeSheet(): void {
    this.sheetOpen = false;
    this.searchFocused = false;
    this.headerFrozen = false;
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
  }

  private onQueryChange = (text: string): void => {
    // 原生输入覆盖层会随宿主重绘被重新赋值，同一文本再次回调时避免重置滚动。
    if (text === this.query) {
      return;
    }
    this.query = text;
    this.sheetScrollOffset = 0;
    this.headerFrozen = false;
    if (!this.searchFocused) {
      this.headerRevision = this.currentHeaderRevision();
    }
    this.version++;
  };

  private onSearchFocus = (): void => {
    if (this.searchFocused) {
      return;
    }
    this.searchFocused = true;
    this.headerFrozen = false;
    this.headerRevision = 'search-editing';
    this.version++;
  };

  private onSearchBlur = (): void => {
    if (!this.searchFocused) {
      return;
    }
    this.searchFocused = false;
    this.headerFrozen = false;
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
  };

  private onSheetScroll = (offset: number): void => {
    if (!this.headerFrozen) {
      // 第一次拖动：记录当前偏移作为冻结采样点，其 Header 带缓存已在前一帧建立。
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
      // 与旧页面一致：“查看讲解”先按未作答(-1)展示答案与解析。
      model.respond(-1).catch((): void => {
      });
    } else {
      // 已作答时再次点按 = 收起讲解；focus 当前题会清除作答与解析。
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
    this.searchFocused = false;
    this.studyScrollOffset = 0;
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
    model.focus(index).catch((): void => {
    });
  };

  private onOpenSheet = (): void => {
    this.openSheet();
  };

  private onCloseSheet = (): void => {
    this.closeSheet();
  };

  private onSelectPage = (index: number): void => {
    if (index === 0) {
      return;
    }
    this.getUIContext().getPromptAction().showToast({ message: '题库页尚未接入此入口', duration: 2000 });
  };

  build() {
    Column() {
      MiuixCanvasHost({
        sceneBuilder: (viewport: MiuixViewport): MiuixSceneNode =>
          buildMiuixLabScene(viewport, {
            study: this.app.study,
            loaded: this.app.loaded,
            loadError: this.app.loadError ?? '',
            sheetOpen: this.sheetOpen,
            query: this.query,
            searchFocused: this.searchFocused,
            sheetScrollOffset: this.sheetScrollOffset,
            headerRevision: this.headerRevision,
            headerFrozen: this.headerFrozen,
            headerFreezeOffset: this.headerFreezeOffset,
            studyScrollOffset: this.studyScrollOffset,
            barRevision: this.barRevision
          }, {
            onOpenSheet: this.onOpenSheet,
            onCloseSheet: this.onCloseSheet,
            onQueryChange: this.onQueryChange,
            onSearchFocus: this.onSearchFocus,
            onSearchBlur: this.onSearchBlur,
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
          }),
        sceneVersion: this.version
      })
    }
    .width('100%')
    .height('100%')
  }
}
