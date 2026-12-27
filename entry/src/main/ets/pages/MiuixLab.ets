import { MiuixCanvasHost } from '../miuix/canvas/MiuixCanvasHost';
import { buildMiuixLabScene } from '../components/MiuixLabScene';
import { MiuixSceneNode, MiuixViewport } from '../miuix/canvas/MiuixCanvasCore';
import { KeyboardAvoidMode } from '@kit.ArkUI';

@Entry
@Component
struct MiuixLabPage {
  @State private sheetOpen: boolean = true;
  @State private query: string = '';
  @State private searchFocused: boolean = false;
  @State private scrollOffset: number = 0;
  // 控制 Header 渐进带缓存修订号：拖动/输入期间保持不动，结束后再更新以重算一次。
  @State private headerRevision: string = 'q:|s:0';
  @State private version: number = 0;

  aboutToAppear(): void {
    // 与 Q-App 一致：键盘以 RESIZE 方式压缩视口，自绘画布与底栏随之上移。
    this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE);
  }

  private currentHeaderRevision(): string {
    if (this.searchFocused) {
      return 'search-editing';
    }
    return 'q:' + this.query + '|s:' + this.scrollOffset.toString();
  }

  private openSheet = (): void => {
    this.sheetOpen = true;
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
  };

  private closeSheet = (): void => {
    // 关闭 Sheet 时同步结束输入态：原生 TextInput 随覆盖层卸载，避免重开时自绘焦点边框残留。
    this.sheetOpen = false;
    this.searchFocused = false;
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
  };

  private onQueryChange = (text: string): void => {
    // 原生输入覆盖层会随宿主重绘被重新赋值，可能对同一文本再次回调 onChange；
    // 若不加守卫，滚动过程中的一次宿主重绘会把 scrollOffset 重置，表现为“滚回顶部”。
    if (text === this.query) {
      return;
    }
    this.query = text;
    this.scrollOffset = 0;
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
    this.headerRevision = 'search-editing';
    this.version++;
  };

  private onSearchBlur = (): void => {
    if (!this.searchFocused) {
      return;
    }
    this.searchFocused = false;
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
  };

  private onSheetScroll = (offset: number): void => {
    this.scrollOffset = offset;
    this.version++;
  };

  private onSheetScrollEnd = (): void => {
    this.headerRevision = this.currentHeaderRevision();
    this.version++;
  };

  build() {
    Column() {
      MiuixCanvasHost({
        sceneBuilder: (viewport: MiuixViewport): MiuixSceneNode =>
          buildMiuixLabScene(viewport, {
            sheetOpen: this.sheetOpen,
            query: this.query,
            searchFocused: this.searchFocused,
            scrollOffset: this.scrollOffset,
            headerRevision: this.headerRevision
          }, {
            onOpen: this.openSheet,
            onClose: this.closeSheet,
            onQueryChange: this.onQueryChange,
            onSearchFocus: this.onSearchFocus,
            onSearchBlur: this.onSearchBlur,
            onScroll: this.onSheetScroll,
            onScrollEnd: this.onSheetScrollEnd
          }),
        sceneVersion: this.version
      })
    }
    .width('100%')
    .height('100%')
  }
}
