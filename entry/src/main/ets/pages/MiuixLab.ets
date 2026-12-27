import { MiuixCanvasHost } from '../miuix/canvas/MiuixCanvasHost';
import { buildMiuixLabScene } from '../components/MiuixLabScene';
import { MiuixSceneNode, MiuixViewport } from '../miuix/canvas/MiuixCanvasCore';

@Entry
@Component
struct MiuixLabPage {
  build() {
    Column() {
      MiuixCanvasHost({
        sceneBuilder: (viewport: MiuixViewport): MiuixSceneNode => buildMiuixLabScene(viewport)
      })
    }
    .width('100%')
    .height('100%')
  }
}
