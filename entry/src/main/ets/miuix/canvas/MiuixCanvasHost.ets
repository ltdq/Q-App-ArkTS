import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { LengthMetricsUnit } from '@kit.ArkUI';
import { MiuixCanvasRenderer, MiuixInputSpec, MiuixSceneNode, MiuixViewport } from './MiuixCanvasCore';

export type MiuixSceneBuilder = (viewport: MiuixViewport) => MiuixSceneNode;

// 纯 ArkTS 自绘 Miuix 的 ArkUI 宿主：只提供 Canvas 与尺寸/主题上下文；
// 不承载任何 Miuix 视觉（不使用 ArkUI 的系统模糊/材质 API）。
@Component
export struct MiuixCanvasHost {
  sceneBuilder: MiuixSceneBuilder | null = null;
  // 父组件状态变化时递增；宿主据此用最新 sceneBuilder 重建场景（避免依赖普通函数属性的刷新语义）。
  @Prop @Watch('onSceneVersionChange') sceneVersion: number = 0;
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(
    new RenderingContextSettings(true), LengthMetricsUnit.PX);
  private renderer: MiuixCanvasRenderer = new MiuixCanvasRenderer();
  private areaWidth: number = 0;
  private areaHeight: number = 0;
  private areaReady: boolean = false;
  private canvasReady: boolean = false;
  // 自绘节点登记的输入区域；宿主只叠加透明原生 TextInput 承接 IME，不参与绘制。
  @State private inputSpecs: MiuixInputSpec[] = [];

  private isDark(): boolean {
    try {
      const host = this.getUIContext().getHostContext() as common.UIAbilityContext;
      return host.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    } catch (error) {
      return false;
    }
  }

  onSceneVersionChange(): void {
    this.renderNow();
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
    this.inputSpecs = this.renderer.collectInputs();
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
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
        .onTouch((event: TouchEvent) => {
          if (event.type === TouchType.Cancel) {
            this.renderer.pointerCancel();
            return;
          }
          let touch: TouchObject | null = null;
          if (event.changedTouches.length > 0) {
            touch = event.changedTouches[0];
          } else if (event.touches.length > 0) {
            touch = event.touches[0];
          }
          if (touch === null) {
            return;
          }
          if (event.type === TouchType.Down) {
            this.renderer.pointerDown(touch.x, touch.y);
          } else if (event.type === TouchType.Move) {
            this.renderer.pointerMove(touch.x, touch.y);
          } else if (event.type === TouchType.Up) {
            this.renderer.pointerUp(touch.x, touch.y);
          }
        })
      ForEach(this.inputSpecs, (spec: MiuixInputSpec) => {
        TextInput({ text: spec.text, placeholder: spec.placeholder })
          .width(spec.width)
          .height(spec.height)
          .position({ x: spec.x, y: spec.y })
          .opacity(0)
          .backgroundColor(Color.Transparent)
          .borderWidth(0)
          .padding(0)
          .onChange((value: string) => {
            spec.onChange(value);
          })
          .onFocus(() => {
            spec.onFocus();
          })
          .onBlur(() => {
            spec.onBlur();
          })
          .onSubmit(() => {
            spec.onSubmit();
          })
      }, (spec: MiuixInputSpec) => spec.id)
    }
    .width('100%')
    .height('100%')
  }
}
