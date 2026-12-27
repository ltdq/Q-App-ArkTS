import { MiuixCanvasHost } from '../miuix/canvas/MiuixCanvasHost';
import { buildMiuixLibraryLabScene } from '../components/MiuixLibraryLabScene';
import { MiuixSceneNode, MiuixViewport } from '../miuix/canvas/MiuixCanvasCore';
import { KeyboardAvoidMode } from '@kit.ArkUI';

@Entry
@Component
struct MiuixLibraryLabPage {
  @State private tab: number = 0;
  @State private query: string = '';
  @State private searchFocused: boolean = false;
  @State private selectedId: string = 'bank-1';
  @State private scrollOffset: number = 0;
  @State private dialogMode: number = 0;
  @State private dialogName: string = '';
  @State private dialogFocused: boolean = false;
  @State private menuId: string = '';
  @State private menuX: number = 0;
  @State private menuY: number = 0;
  // 底部玻璃手机栏的背景缓存修订：滚动结束/搜索失焦/切 Tab/选项变化后递增一次，
  // 输入与拖动期间保持旧背景以维持直写帧。
  @State private barRevision: number = 0;
  @State private version: number = 0;

  aboutToAppear(): void {
    // 与 Q-App 一致：键盘以 RESIZE 方式压缩视口，自绘画布与底栏随之上移。
    this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE);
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
    this.version++;
  };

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
    this.selectedId = id;
    this.barRevision++;
    this.version++;
  };

  private onScroll = (offset: number): void => {
    this.scrollOffset = offset;
    this.version++;
  };

  private onScrollEnd = (): void => {
    this.barRevision++;
    this.version++;
  };

  private onActionImport = (): void => {
    this.searchFocused = false;
    this.menuId = '';
    this.dialogMode = 1;
    this.dialogName = '';
    this.dialogFocused = false;
    this.version++;
  };

  private onActionNewList = (): void => {
    this.searchFocused = false;
    this.menuId = '';
    this.dialogMode = 2;
    this.dialogName = '';
    this.dialogFocused = false;
    this.version++;
  };

  private onDialogCancel = (): void => {
    this.dialogMode = 0;
    this.dialogFocused = false;
    this.version++;
  };

  private onDialogConfirm = (): void => {
    this.dialogMode = 0;
    this.dialogFocused = false;
    this.version++;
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

  private onMenuSelect = (id: string): void => {
    this.selectedId = id;
    this.menuId = '';
    this.barRevision++;
    this.version++;
  };

  private onMenuDismiss = (): void => {
    if (this.menuId === '') {
      return;
    }
    this.menuId = '';
    this.version++;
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
            barRevision: this.barRevision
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
            onMenuSelect: this.onMenuSelect,
            onMenuDismiss: this.onMenuDismiss
          }),
        sceneVersion: this.version
      })
    }
    .width('100%')
    .height('100%')
  }
}
