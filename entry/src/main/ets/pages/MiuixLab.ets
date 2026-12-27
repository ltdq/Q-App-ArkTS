import { MiuixCanvasHost } from '../miuix/canvas/MiuixCanvasHost';
import { buildMiuixLabScene } from '../components/MiuixLabScene';
import { MiuixSceneNode, MiuixViewport } from '../miuix/canvas/MiuixCanvasCore';

@Entry
@Component
struct MiuixLabPage {
  @State private sheetOpen: boolean = true;
  @State private query: string = '';
  @State private searchFocused: boolean = false;
  @State private version: number = 0;

  private openSheet = (): void => {
    this.sheetOpen = true;
    this.version++;
  };

  private closeSheet = (): void => {
    this.sheetOpen = false;
    this.version++;
  };

  private onQueryChange = (text: string): void => {
    this.query = text;
    this.version++;
  };

  private onSearchFocus = (): void => {
    this.searchFocused = true;
    this.version++;
  };

  private onSearchBlur = (): void => {
    this.searchFocused = false;
    this.version++;
  };

  build() {
    Column() {
      MiuixCanvasHost({
        sceneBuilder: (viewport: MiuixViewport): MiuixSceneNode =>
          buildMiuixLabScene(viewport, this.sheetOpen, this.query, this.searchFocused,
            this.openSheet, this.closeSheet, this.onQueryChange, this.onSearchFocus, this.onSearchBlur),
        sceneVersion: this.version
      })
    }
    .width('100%')
    .height('100%')
  }
}
