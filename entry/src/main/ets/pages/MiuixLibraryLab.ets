import { MiuixCanvasHost } from '../miuix/canvas/MiuixCanvasHost';
import { buildMiuixLibraryLabScene } from '../components/MiuixLibraryLabScene';
import { MiuixSceneNode, MiuixViewport } from '../miuix/canvas/MiuixCanvasCore';

@Entry
@Component
struct MiuixLibraryLabPage {
  @State private tab: number = 0;
  @State private query: string = '';
  @State private searchFocused: boolean = false;
  @State private selectedId: string = 'bank-1';
  @State private scrollOffset: number = 0;
  @State private version: number = 0;

  private onTabChange = (index: number): void => {
    this.tab = index;
    this.scrollOffset = 0;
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
    this.version++;
  };

  private onSelect = (id: string): void => {
    this.selectedId = id;
    this.version++;
  };

  private onScroll = (offset: number): void => {
    this.scrollOffset = offset;
    this.version++;
  };

  private onScrollEnd = (): void => {
    // 演示页没有渐进玻璃 Header，无需额外刷新；保留回调接口。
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
            scrollOffset: this.scrollOffset
          }, {
            onTabChange: this.onTabChange,
            onQueryChange: this.onQueryChange,
            onSearchFocus: this.onSearchFocus,
            onSearchBlur: this.onSearchBlur,
            onSelect: this.onSelect,
            onScroll: this.onScroll,
            onScrollEnd: this.onScrollEnd
          }),
        sceneVersion: this.version
      })
    }
    .width('100%')
    .height('100%')
  }
}
