import { LengthMetricsUnit } from '@kit.ArkUI';
import {
  MiuixCanvasColorScheme,
  MiuixCanvasColorsDark,
  MiuixCanvasColorsLight
} from './MiuixCanvasColors';
import { handDownsampleImageData } from './MiuixBlur';

export interface MiuixViewport {
  width: number; // vp
  height: number; // vp
  density: number;
  dark: boolean;
}

export interface MiuixCornerRadii {
  topLeft: number;
  topRight: number;
  bottomRight: number;
  bottomLeft: number;
}

export class MiuixRect {
  readonly x: number;
  readonly y: number;
  readonly width: number;
  readonly height: number;

  constructor(x: number, y: number, width: number, height: number) {
    this.x = x;
    this.y = y;
    this.width = width;
    this.height = height;
  }
}

// 所有场景节点只依赖这个环境；真正的像素与系统 API 都留在 Canvas 宿主里。
export interface MiuixCanvasEnv {
  ctx: OffscreenCanvasRenderingContext2D;
  viewport: MiuixViewport;
  colors: MiuixCanvasColorScheme;
  backdrop: MiuixBackdrop;
}

// 手绘玻璃所需的像素回读/合成能力；实现见 MiuixCanvasRenderer。
export interface MiuixBackdrop {
  capture(rect: MiuixRect, downsample: number): ImageData | null;
  composite(image: ImageData, rect: MiuixRect, corners: MiuixCornerRadii): void;
}

export abstract class MiuixSceneNode {
  abstract paint(env: MiuixCanvasEnv): void;
}

function buildRoundRectPath(ctx: OffscreenCanvasRenderingContext2D, x: number, y: number, width: number, height: number,
  corners: MiuixCornerRadii): void {
  const tl = Math.max(0, corners.topLeft);
  const tr = Math.max(0, corners.topRight);
  const br = Math.max(0, corners.bottomRight);
  const bl = Math.max(0, corners.bottomLeft);
  ctx.beginPath();
  ctx.moveTo(x + tl, y);
  ctx.lineTo(x + width - tr, y);
  if (tr > 0) {
    ctx.arcTo(x + width, y, x + width, y + tr, tr);
  }
  ctx.lineTo(x + width, y + height - br);
  if (br > 0) {
    ctx.arcTo(x + width, y + height, x + width - br, y + height, br);
  }
  ctx.lineTo(x + bl, y + height);
  if (bl > 0) {
    ctx.arcTo(x, y + height, x, y + height - bl, bl);
  }
  ctx.lineTo(x, y + tl);
  if (tl > 0) {
    ctx.arcTo(x, y, x + tl, y, tl);
  }
  ctx.closePath();
}

export class MiuixCanvasRenderer implements MiuixBackdrop {
  private offscreen: OffscreenCanvas | null = null;
  private offscreenCtx: OffscreenCanvasRenderingContext2D | null = null;
  private widthPx: number = 0;
  private heightPx: number = 0;
  private density: number = 1;
  private capturing: boolean = false;

  // 渲染顺序：整棵场景树先画到离屏 Canvas，节点可在绘制中回读像素做手绘玻璃；
  // 最后一次性把结果贴到 ArkUI Canvas 上。
  render(viewport: MiuixViewport, root: MiuixSceneNode, mainCtx: CanvasRenderingContext2D): void {
    const density = viewport.density > 0 ? viewport.density : 1;
    const widthPx = Math.max(1, Math.round(viewport.width * density));
    const heightPx = Math.max(1, Math.round(viewport.height * density));
    if (this.offscreen === null || this.offscreenCtx === null || this.widthPx !== widthPx || this.heightPx !== heightPx) {
      this.offscreen = new OffscreenCanvas(widthPx, heightPx, LengthMetricsUnit.PX);
      this.offscreenCtx = this.offscreen.getContext('2d', new RenderingContextSettings(true));
      this.widthPx = widthPx;
      this.heightPx = heightPx;
    }
    const octx = this.offscreenCtx;
    if (octx === null) {
      return;
    }
    this.density = density;
    octx.clearRect(0, 0, widthPx, heightPx);
    octx.save();
    octx.scale(density, density);
    const env: MiuixCanvasEnv = {
      ctx: octx,
      viewport: viewport,
      colors: viewport.dark ? MiuixCanvasColorsDark : MiuixCanvasColorsLight,
      backdrop: this
    };
    this.capturing = true;
    try {
      root.paint(env);
    } finally {
      this.capturing = false;
      octx.restore();
    }
    const bitmap = this.offscreen.transferToImageBitmap();
    mainCtx.clearRect(0, 0, widthPx, heightPx);
    mainCtx.save();
    mainCtx.drawImage(bitmap, 0, 0, widthPx, heightPx);
    mainCtx.restore();
  }

  capture(rect: MiuixRect, downsample: number): ImageData | null {
    const octx = this.offscreenCtx;
    if (octx === null || !this.capturing) {
      return null;
    }
    let left = Math.round(rect.x * this.density);
    let top = Math.round(rect.y * this.density);
    let right = Math.round((rect.x + rect.width) * this.density);
    let bottom = Math.round((rect.y + rect.height) * this.density);
    left = Math.max(0, Math.min(this.widthPx, left));
    top = Math.max(0, Math.min(this.heightPx, top));
    right = Math.max(left, Math.min(this.widthPx, right));
    bottom = Math.max(top, Math.min(this.heightPx, bottom));
    const width = right - left;
    const height = bottom - top;
    if (width <= 0 || height <= 0) {
      return null;
    }
    const source = octx.getImageData(left, top, width, height);
    if (downsample > 1) {
      return handDownsampleImageData(source, downsample);
    }
    return source;
  }

  composite(image: ImageData, rect: MiuixRect, corners: MiuixCornerRadii): void {
    const octx = this.offscreenCtx;
    if (octx === null || image.width <= 0 || image.height <= 0) {
      return;
    }
    const temp = new OffscreenCanvas(image.width, image.height, LengthMetricsUnit.PX);
    const tempCtx = temp.getContext('2d', new RenderingContextSettings(true));
    tempCtx.putImageData(image, 0, 0);
    const bitmap = temp.transferToImageBitmap();
    octx.save();
    octx.imageSmoothingEnabled = true;
    octx.imageSmoothingQuality = 'high';
    buildRoundRectPath(octx, rect.x, rect.y, rect.width, rect.height, corners);
    octx.clip();
    octx.drawImage(bitmap, rect.x, rect.y, rect.width, rect.height);
    octx.restore();
  }
}
