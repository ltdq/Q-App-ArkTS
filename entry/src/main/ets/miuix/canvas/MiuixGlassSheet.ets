import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  MiuixCanvasEnv,
  MiuixCornerRadii,
  MiuixInputSpec,
  MiuixLayoutEnv,
  MiuixPointerSession,
  MiuixRect,
  MiuixSceneNode
} from './MiuixCanvasCore';
import { handBlurImageData, handFadeAlphaByVertical, handProgressiveBlurImageData } from './MiuixBlur';
import { roundRectPath } from './MiuixDraw';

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
  // Header 与内容节点已按 vp 布局；GlassSheet 负责玻璃底/渐进模糊并把它们画在正确层次。
  header: MiuixSceneNode;
  content: MiuixSceneNode;
  // 手绘结果的缓存键（可选）。调用方保证其背后页面内容未变化时才传。
  cacheKey?: string;
  // 仅影响 Header 渐进带内容的修订号（子内容/滚动变化时由调用方更新）；base 玻璃不重算。
  contentRevision?: string;
  // 拖动列表期间冻结 Header 带的采样位置，避免每帧重算渐进模糊；松手后恢复。
  headerFrozen?: boolean;
  headerFreezeOffset?: number;
  // 点击 Sheet 外遮罩的回调（可为空；Sheet 打开时始终消费点击，避免穿透到底层页面）。
  onScrimTap?: (() => void) | null;
  // 列表纵向滚动：拖动时回传新的 scrollOffset；拖动结束回传一次，供调用方刷新 Header 修订缓存。
  onScroll?: ((offset: number) => void) | null;
  onScrollEnd?: (() => void) | null;
  debugLog?: boolean;
}

// 自绘 BottomSheet：玻璃底、Header 渐进模糊、内容回读与剪裁全部基于手绘模糊引擎。
// 没有调用 backdropBlur / backgroundBlurStyle / linearGradientBlur / 系统 ImageFilter。
export class MiuixGlassSheetNode extends MiuixSceneNode {
  private props: MiuixGlassSheetProps;
  private sheetTop: number = 0;
  private sheetHeight: number = 0;
  private maxScroll: number = 0;

  constructor(props: MiuixGlassSheetProps) {
    super();
    this.props = props;
    this.onTap = props.onScrimTap ?? null;
  }

  layout(env: MiuixLayoutEnv, x: number, y: number, maxWidth: number): number {
    this.x = 0;
    this.y = 0;
    this.width = env.viewport.width;
    this.height = env.viewport.height;
    const ratio = Math.min(0.98, Math.max(0.2, this.props.heightRatio));
    this.sheetHeight = this.height * ratio;
    this.sheetTop = this.height - this.sheetHeight;
    this.props.header.layout(env, 0, this.sheetTop, this.width);
    this.props.content.layout(env, 0, this.sheetTop + this.props.headerHeight - this.props.scrollOffset, this.width);
    this.maxScroll = Math.max(0, this.props.headerHeight + this.props.content.height - this.sheetHeight);
    return this.height;
  }

  paint(env: MiuixCanvasEnv): void {
    const ctx = env.ctx;
    const viewport = env.viewport;
    const colors = env.colors;
    const width = viewport.width;
    const height = viewport.height;
    const top = this.sheetTop;
    const sheetHeight = this.sheetHeight;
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
    const baseKey = this.baseCacheKey(env);
    const baseFullKey = baseKey !== null ? baseKey + '|full' : null;
    let baseBitmap: ImageBitmap | null = baseFullKey !== null ? env.backdrop.cacheGetBitmap(baseFullKey) : null;
    const baseHit = baseBitmap !== null;
    if (baseBitmap === null) {
      let smallBitmap: ImageBitmap | null = baseKey !== null ? env.backdrop.cacheGetBitmap(baseKey) : null;
      if (smallBitmap === null) {
        const cachedBase = baseKey !== null ? env.backdrop.cacheGet(baseKey) : null;
        let blurredBase: ImageData | null = cachedBase;
        if (blurredBase === null) {
          const baseStart = Date.now();
          const baseImage = env.backdrop.capture(sheetRect, downsample);
          const captureDone = Date.now();
          if (baseImage !== null) {
            const factor = baseImage.width / Math.max(1, sheetRect.width * viewport.density);
            const sigma = this.props.baseBlur * viewport.density * factor;
            const blurStart = Date.now();
            blurredBase = handBlurImageData(baseImage, sigma, 2);
            const blurDone = Date.now();
            if (baseKey !== null) {
              env.backdrop.cachePut(baseKey, blurredBase);
            }
            if (this.props.debugLog === true) {
              hilog.info(0x0000, 'MiuixGlass', 'sheet base capture=' + (captureDone - baseStart).toString() +
                'ms blur=' + (blurDone - blurStart).toString() + 'ms cached=false sigma=' + sigma.toFixed(1) +
                ' image=' + baseImage.width.toString() + 'x' + baseImage.height.toString());
            }
          }
        }
        if (blurredBase !== null) {
          smallBitmap = env.backdrop.toBitmap(blurredBase);
          if (smallBitmap !== null && baseKey !== null) {
            env.backdrop.cachePutBitmap(baseKey, smallBitmap);
          }
        }
      }
      if (smallBitmap !== null) {
        const fullStart = Date.now();
        baseBitmap = env.backdrop.toFullResBitmap(smallBitmap, sheetRect, corners);
        if (baseBitmap !== null && baseFullKey !== null) {
          env.backdrop.cachePutBitmap(baseFullKey, baseBitmap);
        }
        if (this.props.debugLog === true) {
          hilog.info(0x0000, 'MiuixGlass', 'sheet base full bitmap build=' + (Date.now() - fullStart).toString() + 'ms');
        }
      }
    }
    if (baseBitmap !== null) {
      const compositeStart = Date.now();
      env.backdrop.compositeMaskedBitmap(baseBitmap, sheetRect);
      if (this.props.debugLog === true && baseHit) {
        hilog.info(0x0000, 'MiuixGlass', 'sheet base full bitmap hit composite=' + (Date.now() - compositeStart).toString() + 'ms');
      }
    }
    // 玻璃着色（半透明填充）。
    ctx.save();
    roundRectPath(ctx, sheetRect.x, sheetRect.y, sheetRect.width, sheetRect.height, corners);
    ctx.fillStyle = colors.sheetFill;
    ctx.fill();
    ctx.restore();

    // Sheet 内容：在 Header 下方开始；scrollOffset > 0 时顶部内容进入 Header 下方，供渐进模糊采样。
    ctx.save();
    roundRectPath(ctx, sheetRect.x, sheetRect.y, sheetRect.width, sheetRect.height, corners);
    ctx.clip();
    this.props.content.paint(env);
    ctx.restore();

    // Header 渐进模糊：回读 Header 带（含内容），自绘渐进模糊后覆盖；Overhang 内的内容逐渐变清晰。
    const bandHeight = Math.min(sheetHeight, this.props.headerHeight + this.props.headerOverhang);
    const bandRect = new MiuixRect(0, top, width, bandHeight);
    const bandKey = this.headerCacheKey(env);
    const bandFullKey = bandKey !== null ? bandKey + '|full' : null;
    let bandBitmap: ImageBitmap | null = bandFullKey !== null ? env.backdrop.cacheGetBitmap(bandFullKey) : null;
    const bandHit = bandBitmap !== null;
    if (bandBitmap === null) {
      let smallBitmap: ImageBitmap | null = bandKey !== null ? env.backdrop.cacheGetBitmap(bandKey) : null;
      if (smallBitmap === null) {
        const cachedBand = bandKey !== null ? env.backdrop.cacheGet(bandKey) : null;
        let faded: ImageData | null = cachedBand;
        if (faded === null) {
          const bandStart = Date.now();
          const bandImage = env.backdrop.capture(bandRect, downsample);
          const bandCaptureDone = Date.now();
          if (bandImage !== null) {
            const factor = bandImage.width / Math.max(1, bandRect.width * viewport.density);
            const strong = this.props.progressiveBlur * viewport.density * factor;
            const progressive = handProgressiveBlurImageData(bandImage, strong, strong * 0.35, 2, 3);
            faded = handFadeAlphaByVertical(progressive, 0.6);
            const bandBlurDone = Date.now();
            if (bandKey !== null) {
              env.backdrop.cachePut(bandKey, faded);
            }
            if (this.props.debugLog === true) {
              hilog.info(0x0000, 'MiuixGlass', 'header band capture=' + (bandCaptureDone - bandStart).toString() +
                'ms blur=' + (bandBlurDone - bandCaptureDone).toString() + 'ms cached=false sigma=' + strong.toFixed(1) +
                ' image=' + bandImage.width.toString() + 'x' + bandImage.height.toString());
            }
          }
        }
        if (faded !== null) {
          smallBitmap = env.backdrop.toBitmap(faded);
          if (smallBitmap !== null && bandKey !== null) {
            env.backdrop.cachePutBitmap(bandKey, smallBitmap);
          }
        }
      }
      if (smallBitmap !== null) {
        const fullStart = Date.now();
        bandBitmap = env.backdrop.toFullResBitmap(smallBitmap, bandRect, corners);
        if (bandBitmap !== null && bandFullKey !== null) {
          env.backdrop.cachePutBitmap(bandFullKey, bandBitmap);
        }
        if (this.props.debugLog === true) {
          hilog.info(0x0000, 'MiuixGlass', 'header band full bitmap build=' + (Date.now() - fullStart).toString() + 'ms');
        }
      }
    }
    if (bandBitmap !== null) {
      const compositeStart = Date.now();
      env.backdrop.compositeMaskedBitmap(bandBitmap, bandRect);
      if (this.props.debugLog === true && bandHit) {
        hilog.info(0x0000, 'MiuixGlass', 'header band full bitmap hit composite=' + (Date.now() - compositeStart).toString() + 'ms');
      }
    }
    // Header 前景（标题、关闭、搜索）最后画，保持清晰。
    ctx.save();
    roundRectPath(ctx, sheetRect.x, sheetRect.y, sheetRect.width, sheetRect.height, corners);
    ctx.clip();
    this.props.header.paint(env);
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

  private baseCacheKey(env: MiuixCanvasEnv): string | null {
    const key = this.props.cacheKey;
    if (key === undefined || key.length === 0) {
      return null;
    }
    return key + '|base|' + env.viewport.width.toFixed(2) + 'x' + env.viewport.height.toFixed(2) + '|' +
      this.props.heightRatio.toString() + '|' + this.props.cornerRadius.toString() + '|' +
      this.props.baseBlur.toString() + '|' + this.props.downsample.toString() + '|' + (env.viewport.dark ? 'd' : 'l');
  }

  private headerCacheKey(env: MiuixCanvasEnv): string | null {
    const key = this.props.cacheKey;
    if (key === undefined || key.length === 0) {
      return null;
    }
    const headerScroll = this.props.headerFrozen === true ?
      (this.props.headerFreezeOffset ?? this.props.scrollOffset) : this.props.scrollOffset;
    return key + '|header|' + env.viewport.width.toFixed(2) + 'x' + env.viewport.height.toFixed(2) + '|' +
      this.props.heightRatio.toString() + '|' + this.props.cornerRadius.toString() + '|' +
      this.props.headerHeight.toString() + '|' + this.props.headerOverhang.toString() + '|' + headerScroll.toString() + '|' +
      this.props.progressiveBlur.toString() + '|' + this.props.downsample.toString() + '|' +
      (this.props.contentRevision ?? '') + '|' + (env.viewport.dark ? 'd' : 'l');
  }

  collectInputs(out: MiuixInputSpec[]): void {
    this.props.header.collectInputs(out);
    this.props.content.collectInputs(out);
  }

  pressTargetAt(px: number, py: number): MiuixSceneNode | null {
    if (py <= this.sheetTop + this.props.headerHeight) {
      return this.props.header.pressTargetAt(px, py);
    }
    return this.props.content.pressTargetAt(px, py);
  }

  // 列表区域：只在 Header 下方、Sheet 底部以上捕获拖动，Header 按钮仍走点击路径。
  beginPointer(px: number, py: number): MiuixPointerSession | null {
    if (this.props.onScroll == null || this.maxScroll <= 0) {
      return null;
    }
    if (px < 0 || px > this.width) {
      return null;
    }
    const top = this.sheetTop + this.props.headerHeight;
    const bottom = this.sheetTop + this.sheetHeight;
    if (py < top || py > bottom) {
      return null;
    }
    return new MiuixGlassScrollSession(this, px, py, this.props.scrollOffset);
  }

  applyScrollFromDrag(offset: number): void {
    const clamped = Math.min(Math.max(offset, 0), this.maxScroll);
    if (this.props.onScroll != null) {
      this.props.onScroll(clamped);
    }
  }

  finishScrollDrag(): void {
    if (this.props.onScrollEnd != null) {
      this.props.onScrollEnd();
    }
  }

  tapContentAt(px: number, py: number): boolean {
    return this.props.content.tapAt(px, py);
  }

  isDirectSafe(env: MiuixCanvasEnv): boolean {
    const baseKey = this.baseCacheKey(env);
    const bandKey = this.headerCacheKey(env);
    if (baseKey === null || bandKey === null) {
      return false;
    }
    if (env.backdrop.cacheGetBitmap(baseKey + '|full') === null) {
      return false;
    }
    if (env.backdrop.cacheGetBitmap(bandKey + '|full') === null) {
      return false;
    }
    return this.props.header.isDirectSafe(env) && this.props.content.isDirectSafe(env);
  }

  // 模态 Sheet：优先把点击分发给 Header/内容中的热点；点遮罩关闭；其余点击一律消费，避免穿透。
  tapAt(px: number, py: number): boolean {
    if (this.props.header.tapAt(px, py)) {
      return true;
    }
    if (this.props.content.tapAt(px, py)) {
      return true;
    }
    if (py < this.sheetTop && this.onTap !== null) {
      this.onTap();
      return true;
    }
    return true;
  }
}

class MiuixGlassScrollSession implements MiuixPointerSession {
  private sheet: MiuixGlassSheetNode;
  private startX: number;
  private startY: number;
  private startOffset: number;
  private moved: boolean = false;
  private active: boolean = true;

  constructor(sheet: MiuixGlassSheetNode, startX: number, startY: number, startOffset: number) {
    this.sheet = sheet;
    this.startX = startX;
    this.startY = startY;
    this.startOffset = startOffset;
  }

  move(px: number, py: number): void {
    if (!this.active) {
      return;
    }
    const dy = py - this.startY;
    if (!this.moved && Math.abs(dy) >= 5) {
      this.moved = true;
    }
    if (!this.moved) {
      return;
    }
    this.sheet.applyScrollFromDrag(this.startOffset - dy);
  }

  up(px: number, py: number): void {
    if (!this.active) {
      return;
    }
    this.active = false;
    if (this.moved) {
      this.sheet.finishScrollDrag();
    } else {
      this.sheet.tapContentAt(this.startX, this.startY);
    }
  }

  cancel(): void {
    if (!this.active) {
      return;
    }
    this.active = false;
    if (this.moved) {
      this.sheet.finishScrollDrag();
    }
  }
}

export function MiuixGlassSheet(props: MiuixGlassSheetProps): MiuixSceneNode {
  return new MiuixGlassSheetNode(props);
}
