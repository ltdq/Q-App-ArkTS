import { MiuixCanvasHost } from '../miuix/canvas/MiuixCanvasHost';
import { buildMiuixLabScene } from '../components/MiuixLabScene';
import { MiuixSceneNode, MiuixViewport } from '../miuix/canvas/MiuixCanvasCore';

@Entry
@Component
struct MiuixLabPage {
  @State private sheetOpen: boolean = true;

  private openSheet = (): void => {
    this.sheetOpen = true;
  };

  private closeSheet = (): void => {
    this.sheetOpen = false;
  };

  build() {
    Column() {
      MiuixCanvasHost({
        sceneBuilder: (viewport: MiuixViewport): MiuixSceneNode =>
          buildMiuixLabScene(viewport, this.sheetOpen, this.openSheet, this.closeSheet),
        sceneVersion: this.sheetOpen ? 1 : 0
      })
    }
    .width('100%')
    .height('100%')
  }
}
