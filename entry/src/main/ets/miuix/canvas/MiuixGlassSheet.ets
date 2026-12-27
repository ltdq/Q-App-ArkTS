import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  MiuixCanvasEnv,
  MiuixCornerRadii,
  MiuixRect,
  MiuixSceneNode
} from './MiuixCanvasCore';
import { handBlurImageData, handFadeAlphaByVertical, handProgressiveBlurImageData } from './MiuixBlur';
import { roundRectPath } from './MiuixDraw';

export type MiuixSheetPainter = (env: MiuixCanvasEnv, bounds: MiuixRect) => void;

export interface MiuixGlassSheetProps {
  // 0..1：Sheet 高度占视口高度的比例（Kotlin Miuix 目录 Sheet 为 0.86）。
  heightRatio: number;
  // 顶部圆角（vp）。
  cornerRadius: number;
  // Header 总高度（标题 + 搜索），用于渐进模糊带与内容避让（vp）。
  headerHeight: number;
  // Header 下方渐进模糊渐隐的超伸距离（Kotlin ProgressiveBlurOverhang = 24dp）。
  headerOverhang: number;
  // 目录滚动偏移（vp）；0 表示内容从 Header 下方开始，>0 时内容进入 Header 下方。
  scrollOffset: number;
  // Sheet 整体玻璃模糊（vp，对齐 Miuix materialBlurDialog = 60）。
  baseBlur: number;
  // Header 渐进模糊的顶部最强半径（vp，对齐 Kotlin ProgressiveBlurRadius = 32）。
  progressiveBlur: number;
  // 先降采样再模糊的倍数，降低纯 ArkTS 像素运算量。
  downsample: number;
  headerPainter: MiuixSheetPainter;
  contentPainter: MiuixSheetPainter;
  debugLog?: boolean;
}

// 自绘 BottomSheet：玻璃底、Header 渐进模糊、内容回读与剪裁全部基于手绘模糊引擎。
// 没有调用 backdropBlur / backgroundBlurStyle / linearGradientBlur / 系统 ImageFilter。
export class MiuixGlassSheetNode extends MiuixSceneNode {
  private props: MiuixGlassSheetProps;

  constructor(props: MiuixGlassSheetProps) {
    super();
    this.props = props;
  }

  paint(env: MiuixCanvasEnv): void {
    const ctx = env.ctx;
    const viewport = env.viewport;
    const colors = env.colors;
    const width = viewport.width;
    const height = viewport.height;
    const ratio = Math.min(0.98, Math.max(0.2, this.props.heightRatio));
    const sheetHeight = height * ratio;
    const top = height - sheetHeight;
    const sheetRect = new MiuixRect(0, top, width, sheetHeight);
    const corners: MiuixCornerRadii = {
      topLeft: this.props.cornerRadius,
      topRight: this.props.cornerRadius,
      bottomRight: 0,
      bottomLeft: 0
    };
    // Scrim 先画在页面上，Sheet 的模糊底会连它一起采样（Kotlin 的层顺序与此一致）。
    ctx.save();
    ctx.fillStyle = colors.scrim;
    ctx.fillRect(0, 0, width, height);
    ctx.restore();

    const downsample = Math.max(1, Math.round(this.props.downsample));
    const baseStart = Date.now();
    const baseImage = env.backdrop.capture(sheetRect, downsample);
    const captureDone = Date.now();
    if (baseImage !== null) {
      const factor = baseImage.width / Math.max(1, sheetRect.width * viewport.density);
      const sigma = this.props.baseBlur * viewport.density * factor;
      const blurStart = Date.now();
      const blurred = handBlurImageData(baseImage, sigma, 2);
      const blurDone = Date.now();
      env.backdrop.composite(blurred, sheetRect, corners);
      if (this.props.debugLog === true) {
        hilog.info(0x0000, 'MiuixGlass', 'sheet base capture=' + (captureDone - baseStart).toString() +
          'ms blur=' + (blurDone - blurStart).toString() + 'ms composite=' + (Date.now() - blurDone).toString() +
          'ms sigma=' + sigma.toFixed(1) + ' image=' + baseImage.width.toString() + 'x' + baseImage.height.toString());
      }
    }
    // 玻璃着色（半透明填充）+ 细描边。
    ctx.save();
    roundRectPath(ctx, sheetRect.x, sheetRect.y, sheetRect.width, sheetRect.height, corners);
    ctx.fillStyle = colors.sheetFill;
    ctx.fill();
    ctx.restore();

    // Sheet 内容：在 Header 下方开始；scrollOffset > 0 时顶部内容进入 Header 下方，供渐进模糊采样。
    const contentRect = new MiuixRect(0, top + this.props.headerHeight - this.props.scrollOffset, width,
      sheetHeight - this.props.headerHeight + this.props.scrollOffset);
    ctx.save();
    roundRectPath(ctx, sheetRect.x, sheetRect.y, sheetRect.width, sheetRect.height, corners);
    ctx.clip();
    this.props.contentPainter(env, contentRect);
    ctx.restore();

    // Header 渐进模糊：回读 Header 带（含内容），自绘渐进模糊后覆盖；Overhang 内的内容逐渐变清晰。
    const bandHeight = Math.min(sheetHeight, this.props.headerHeight + this.props.headerOverhang);
    const bandRect = new MiuixRect(0, top, width, bandHeight);
    const bandStart = Date.now();
    const bandImage = env.backdrop.capture(bandRect, downsample);
    const bandCaptureDone = Date.now();
    if (bandImage !== null) {
      const factor = bandImage.width / Math.max(1, bandRect.width * viewport.density);
      const strong = this.props.progressiveBlur * viewport.density * factor;
      const progressive = handProgressiveBlurImageData(bandImage, strong, strong * 0.35, 2, 3);
      const faded = handFadeAlphaByVertical(progressive, 0.6);
      const bandBlurDone = Date.now();
      env.backdrop.composite(faded, bandRect, corners);
      if (this.props.debugLog === true) {
        hilog.info(0x0000, 'MiuixGlass', 'header band capture=' + (bandCaptureDone - bandStart).toString() +
          'ms blur=' + (bandBlurDone - bandCaptureDone).toString() + 'ms composite=' + (Date.now() - bandBlurDone).toString() +
          'ms sigma=' + strong.toFixed(1) + ' image=' + bandImage.width.toString() + 'x' + bandImage.height.toString());
      }
    }

    // Header 前景（标题、关闭、搜索）最后画，保持清晰。
    const headerRect = new MiuixRect(0, top, width, this.props.headerHeight);
    ctx.save();
    roundRectPath(ctx, sheetRect.x, sheetRect.y, sheetRect.width, sheetRect.height, corners);
    ctx.clip();
    this.props.headerPainter(env, headerRect);
    ctx.restore();

    // 顶部高光与细边（手绘描边，不是系统玻璃材质）。
    ctx.save();
    roundRectPath(ctx, sheetRect.x + 0.5, sheetRect.y + 0.5, sheetRect.width - 1, sheetRect.height, corners);
    ctx.strokeStyle = colors.glassStroke;
    ctx.lineWidth = 1;
    ctx.stroke();
    const inset = this.props.cornerRadius;
    const highlight = ctx.createLinearGradient(inset, 0, width - inset, 0);
    highlight.addColorStop(0, 'rgba(255, 255, 255, 0)');
    highlight.addColorStop(0.5, colors.glassHighlight);
    highlight.addColorStop(1, 'rgba(255, 255, 255, 0)');
    ctx.strokeStyle = highlight;
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(inset, sheetRect.y + 0.5);
    ctx.lineTo(width - inset, sheetRect.y + 0.5);
    ctx.stroke();
    ctx.restore();
  }
}

export function MiuixGlassSheet(props: MiuixGlassSheetProps): MiuixSceneNode {
  return new MiuixGlassSheetNode(props);
}
