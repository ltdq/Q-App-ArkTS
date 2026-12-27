import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { LengthMetricsUnit } from '@kit.ArkUI';
import { MiuixCanvasRenderer, MiuixSceneNode, MiuixViewport } from './MiuixCanvasCore';

export type MiuixSceneBuilder = (viewport: MiuixViewport) => MiuixSceneNode;

// 纯 ArkTS 自绘 Miuix 的 ArkUI 宿主：只提供 Canvas 与尺寸/主题上下文；
// 不承载任何 Miuix 视觉（不使用 ArkUI 的系统模糊/材质 API）。
@Component
export struct MiuixCanvasHost {
  sceneBuilder: MiuixSceneBuilder | null = null;
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(
    new RenderingContextSettings(true), LengthMetricsUnit.PX);
  private renderer: MiuixCanvasRenderer = new MiuixCanvasRenderer();
  private areaWidth: number = 0;
  private areaHeight: number = 0;
  private areaReady: boolean = false;
  private canvasReady: boolean = false;

  private isDark(): boolean {
    try {
      const host = this.getUIContext().getHostContext() as common.UIAbilityContext;
      return host.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    } catch (error) {
      return false;
    }
  }

  private renderNow(): void {
    if (!this.canvasReady || !this.areaReady || this.sceneBuilder === null) {
      return;
    }
    if (this.areaWidth <= 0 || this.areaHeight <= 0) {
      return;
    }
    const density = this.getUIContext().vp2px(1);
    const viewport: MiuixViewport = {
      width: this.areaWidth,
      height: this.areaHeight,
      density: density > 0 ? density : 1,
      dark: this.isDark()
    };
    const root = this.sceneBuilder(viewport);
    this.renderer.render(viewport, root, this.context);
  }

  build() {
    Canvas(this.context)
      .width('100%')
      .height('100%')
      .onReady(() => {
        this.canvasReady = true;
        this.renderNow();
      })
      .onAreaChange((oldValue: Area, newValue: Area) => {
        this.areaWidth = Number(newValue.width);
        this.areaHeight = Number(newValue.height);
        this.areaReady = this.areaWidth > 0 && this.areaHeight > 0;
        this.renderNow();
      })
  }
}
