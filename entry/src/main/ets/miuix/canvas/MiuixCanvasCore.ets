import { LengthMetricsUnit } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  MiuixCanvasColorScheme,
  MiuixCanvasColorsDark,
  MiuixCanvasColorsLight
} from './MiuixCanvasColors';
import { handDownsampleImageData } from './MiuixBlur';

export type MiuixDrawingContext = CanvasRenderingContext2D | OffscreenCanvasRenderingContext2D;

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
  ctx: MiuixDrawingContext;
  viewport: MiuixViewport;
  colors: MiuixCanvasColorScheme;
  backdrop: MiuixBackdrop;
}

// 布局阶段只依赖视口与一个按密度缩放的测量上下文（文字宽度在 vp 坐标系中测量）。
export interface MiuixLayoutEnv {
  viewport: MiuixViewport;
  measureCtx: OffscreenCanvasRenderingContext2D;
}

// 自绘文本控件与 ArkUI 原生 IME 的桥接描述：节点给出已布局的矩形与输入状态，
// 宿主在其上方叠一个透明的原生 TextInput 负责聚焦、输入法、选择与提交；视觉仍由自绘节点呈现。
export interface MiuixInputSpec {
  id: string;
  x: number;
  y: number;
  width: number;
  height: number;
  text: string;
  placeholder: string;
  onChange: (text: string) => void;
  onFocus: () => void;
  onBlur: () => void;
  onSubmit: () => void;
}

// 按住拖动类手势：pointerDown 时由节点返回一个会话并优先获得后续 Move/Up；
// 不返回会话时，Up 事件仍按原有 tapAt 路径派发点击。
export interface MiuixPointerSession {
  move(px: number, py: number): void;
  up(px: number, py: number): void;
  cancel(): void;
}

// 节点布局/命中测试的通用字段。具体节点通过重写 layout/hitTest 实现容器语义。
export class MiuixLayoutBox {
  x: number = 0;
  y: number = 0;
  width: number = 0;
  height: number = 0;
  preferredWidth: number = 0;
  preferredHeight: number = 0;
  flexGrow: number = 0;
  onTap: (() => void) | null = null;
  onLongPress: ((px: number, py: number) => void) | null = null;

  contains(px: number, py: number): boolean {
    return px >= this.x && px <= this.x + this.width && py >= this.y && py <= this.y + this.height;
  }

  intrinsicWidth(env: MiuixLayoutEnv): number {
    return this.preferredWidth;
  }
}

// 手绘玻璃所需的像素回读/合成能力；实现见 MiuixCanvasRenderer。
export interface MiuixBackdrop {
  capture(rect: MiuixRect, downsample: number): ImageData | null;
  composite(image: ImageData, rect: MiuixRect, corners: MiuixCornerRadii): void;
  // 供组件缓存手绘结果；key 必须包含影响像素的全部输入（调用方负责失效）。
  cacheGet(key: string): ImageData | null;
  cachePut(key: string, image: ImageData): void;
  // 位图缓存：缓存命中后可直接合成，省去临时 OffscreenCanvas + putImageData + transfer。
  cacheGetBitmap(key: string): ImageBitmap | null;
  cachePutBitmap(key: string, bitmap: ImageBitmap): void;
  toBitmap(image: ImageData): ImageBitmap | null;
  compositeBitmap(bitmap: ImageBitmap, rect: MiuixRect, corners: MiuixCornerRadii): void;
  // 把低分辨率模糊位图放大并按目标圆角裁切为全分辨率位图缓存（一次构建，后续 1:1 合成）。
  toFullResBitmap(bitmap: ImageBitmap, rect: MiuixRect, corners: MiuixCornerRadii): ImageBitmap | null;
  compositeMaskedBitmap(bitmap: ImageBitmap, rect: MiuixRect): void;
}

export abstract class MiuixSceneNode extends MiuixLayoutBox {
  // 与 Miuix 类似的布局约定：父节点给定 x/y/可用宽度，返回本节点高度。
  layout(env: MiuixLayoutEnv, x: number, y: number, maxWidth: number): number {
    this.x = x;
    this.y = y;
    this.width = this.preferredWidth > 0 ? Math.min(this.preferredWidth, maxWidth) : maxWidth;
    this.height = this.preferredHeight;
    return this.height;
  }

  abstract paint(env: MiuixCanvasEnv): void;

  // 纯绘制节点默认可以直写宿主 Canvas；持有像素回读/自定义绘制的节点应返回 false。
  isDirectSafe(env: MiuixCanvasEnv): boolean {
    return true;
  }

  // 收集需要原生输入覆盖层的矩形/状态；容器节点递归。
  collectInputs(out: MiuixInputSpec[]): void {
  }

  // 返回需要捕获后续 Move/Up 的会话（滚动、拖拽等）；默认不捕获。
  beginPointer(px: number, py: number): MiuixPointerSession | null {
    return null;
  }

  // 长按目标：最深层的、拥有 onLongPress 的节点；容器需按模态/裁剪关系重写。
  pressTargetAt(px: number, py: number): MiuixSceneNode | null {
    if (this.onLongPress !== null && this.contains(px, py)) {
      return this;
    }
    return null;
  }

  // 命中测试（保留给需要查目标的场景）；触摸分发使用可阻断/可冒泡的 tapAt。
  hitTest(px: number, py: number): MiuixSceneNode | null {
    if (this.onTap !== null && this.contains(px, py)) {
      return this;
    }
    return null;
  }

  // 自顶向下分发一次点击；返回 true 表示本次点击被该子树消费。
  tapAt(px: number, py: number): boolean {
    if (this.onTap !== null && this.contains(px, py)) {
      this.onTap();
      return true;
    }
    return false;
  }
}

function buildRoundRectPath(ctx: MiuixDrawingContext, x: number, y: number, width: number, height: number,
  corners: MiuixCornerRadii): void {
  const limit = Math.max(0, Math.min(width, height) / 2);
  const tl = Math.min(Math.max(0, corners.topLeft), limit);
  const tr = Math.min(Math.max(0, corners.topRight), limit);
  const br = Math.min(Math.max(0, corners.bottomRight), limit);
  const bl = Math.min(Math.max(0, corners.bottomLeft), limit);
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
  private root: MiuixSceneNode | null = null;
  private viewport: MiuixViewport | null = null;
  private imageCache: Map<string, ImageData> = new Map();
  private cacheOrder: string[] = [];
  private bitmapCache: Map<string, ImageBitmap> = new Map();
  private bitmapOrder: string[] = [];
  private activeCtx: MiuixDrawingContext | null = null;
  private directMode: boolean = false;
  private pointerSession: MiuixPointerSession | null = null;
  private pressTarget: MiuixSceneNode | null = null;
  private pressStartX: number = 0;
  private pressStartY: number = 0;
  private pressTimer: number = -1;
  private pressActive: boolean = false;
  private pressMoved: boolean = false;
  private pressLongFired: boolean = false;

  // 渲染顺序：整棵场景树先画到离屏 Canvas，节点可在绘制中回读像素做手绘玻璃；
  // 最后一次性把结果贴到 ArkUI Canvas 上。
  render(viewport: MiuixViewport, root: MiuixSceneNode, mainCtx: CanvasRenderingContext2D): void {
    const renderStart = Date.now();
    const density = viewport.density > 0 ? viewport.density : 1;
    const widthPx = Math.max(1, Math.round(viewport.width * density));
    const heightPx = Math.max(1, Math.round(viewport.height * density));
    this.density = density;
    this.root = root;
    this.viewport = viewport;
    const measureCanvas = new OffscreenCanvas(1, 1, LengthMetricsUnit.PX);
    const measureCtx = measureCanvas.getContext('2d', new RenderingContextSettings(true));
    measureCtx.scale(density, density);
    const layoutEnv: MiuixLayoutEnv = {
      viewport: viewport,
      measureCtx: measureCtx
    };
    root.layout(layoutEnv, 0, 0, viewport.width);
    const colors = viewport.dark ? MiuixCanvasColorsDark : MiuixCanvasColorsLight;
    const probeEnv: MiuixCanvasEnv = {
      ctx: mainCtx,
      viewport: viewport,
      colors: colors,
      backdrop: this
    };
    const direct = root.isDirectSafe(probeEnv);
    if (direct) {
      // 当所有玻璃层都命中全分辨率缓存位图时，本帧无需回读像素：直接画到宿主 Canvas，避免离屏往返与整帧贴图。
      this.directMode = true;
      this.activeCtx = mainCtx;
      this.capturing = false;
      mainCtx.clearRect(0, 0, widthPx, heightPx);
      mainCtx.save();
      mainCtx.scale(density, density);
      const env: MiuixCanvasEnv = {
        ctx: mainCtx,
        viewport: viewport,
        colors: colors,
        backdrop: this
      };
      try {
        root.paint(env);
      } finally {
        mainCtx.restore();
      }
      hilog.info(0x0000, 'MiuixCanvas', 'render total=' + (Date.now() - renderStart).toString() + 'ms mode=direct');
      return;
    }
    this.directMode = false;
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
    this.activeCtx = octx;
    octx.clearRect(0, 0, widthPx, heightPx);
    octx.save();
    octx.scale(density, density);
    const env: MiuixCanvasEnv = {
      ctx: octx,
      viewport: viewport,
      colors: colors,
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
    hilog.info(0x0000, 'MiuixCanvas', 'render total=' + (Date.now() - renderStart).toString() + 'ms mode=offscreen');
  }

  // 取本次布局后的输入覆盖层描述（由宿主渲染透明原生 TextInput）。
  collectInputs(): MiuixInputSpec[] {
    const out: MiuixInputSpec[] = [];
    if (this.root !== null) {
      this.root.collectInputs(out);
    }
    return out;
  }

  private clearPressTimer(): void {
    if (this.pressTimer >= 0) {
      clearTimeout(this.pressTimer);
      this.pressTimer = -1;
    }
  }

  private resetPress(): void {
    this.clearPressTimer();
    this.pressTarget = null;
    this.pressActive = false;
    this.pressMoved = false;
    this.pressLongFired = false;
  }

  // 触摸按下：同时建立点击/长按目标与拖动会话。移动超过阈值先取消长按；长按触发后取消拖动并吞掉本次 Up。
  pointerDown(px: number, py: number): void {
    this.resetPress();
    if (this.pointerSession !== null) {
      this.pointerSession.cancel();
      this.pointerSession = null;
    }
    const root = this.root;
    if (root === null) {
      return;
    }
    this.pressStartX = px;
    this.pressStartY = py;
    const target = root.pressTargetAt(px, py);
    if (target !== null && target.onLongPress !== null) {
      this.pressTarget = target;
      this.pressActive = true;
      this.pressStartX = px;
      this.pressStartY = py;
      const startX = px;
      const startY = py;
      this.pressTimer = setTimeout((): void => {
        this.pressTimer = -1;
        if (!this.pressActive || this.pressMoved || this.pressLongFired) {
          return;
        }
        this.pressLongFired = true;
        if (this.pointerSession !== null) {
          const session = this.pointerSession;
          this.pointerSession = null;
          session.cancel();
        }
        if (target.onLongPress !== null) {
          target.onLongPress(startX, startY);
        }
      }, 450);
    } else {
      this.pressTarget = null;
    }
    this.pointerSession = root.beginPointer(px, py);
  }

  pointerMove(px: number, py: number): void {
    // 全局触摸位移判定：即使没有启动滚动/长按，拖动后松手也不应触发点击。
    if (!this.pressMoved && (Math.abs(px - this.pressStartX) > 5 || Math.abs(py - this.pressStartY) > 5)) {
      this.pressMoved = true;
      if (this.pressActive) {
        this.clearPressTimer();
      }
    }
    if (this.pointerSession !== null) {
      this.pointerSession.move(px, py);
    }
  }

  pointerUp(px: number, py: number): void {
    this.clearPressTimer();
    const wasLong = this.pressLongFired;
    const moved = this.pressMoved;
    this.pressTarget = null;
    this.pressActive = false;
    this.pressMoved = false;
    this.pressLongFired = false;
    const session = this.pointerSession;
    this.pointerSession = null;
    if (wasLong) {
      if (session !== null) {
        session.cancel();
      }
      return;
    }
    if (session !== null) {
      session.up(px, py);
      return;
    }
    if (!moved) {
      this.tap(px, py);
    }
  }

  pointerCancel(): void {
    this.resetPress();
    const session = this.pointerSession;
    this.pointerSession = null;
    if (session !== null) {
      session.cancel();
    }
  }

  // 宿主把触摸点（vp，相对画布左上角）交给场景树做命中测试；命中即消费，不向底层穿透。
  tap(px: number, py: number): boolean {
    const root = this.root;
    if (root === null) {
      return false;
    }
    return root.tapAt(px, py);
  }

  cacheGet(key: string): ImageData | null {
    const image = this.imageCache.get(key);
    return image === undefined ? null : image;
  }

  cachePut(key: string, image: ImageData): void {
    this.imageCache.set(key, image);
    this.cacheOrder.push(key);
    while (this.cacheOrder.length > 24) {
      const oldest = this.cacheOrder.shift();
      if (oldest !== undefined) {
        this.imageCache.delete(oldest);
      }
    }
  }

  cacheGetBitmap(key: string): ImageBitmap | null {
    const bitmap = this.bitmapCache.get(key);
    return bitmap === undefined ? null : bitmap;
  }

  cachePutBitmap(key: string, bitmap: ImageBitmap): void {
    const existing = this.bitmapCache.get(key);
    if (existing !== undefined && existing !== bitmap) {
      existing.close();
    }
    this.bitmapCache.set(key, bitmap);
    this.bitmapOrder.push(key);
    while (this.bitmapOrder.length > 24) {
      const oldest = this.bitmapOrder.shift();
      if (oldest !== undefined) {
        const oldBitmap = this.bitmapCache.get(oldest);
        if (oldBitmap !== undefined && oldBitmap !== bitmap) {
          oldBitmap.close();
        }
        this.bitmapCache.delete(oldest);
      }
    }
  }

  toBitmap(image: ImageData): ImageBitmap | null {
    if (image.width <= 0 || image.height <= 0) {
      return null;
    }
    const temp = new OffscreenCanvas(image.width, image.height, LengthMetricsUnit.PX);
    const tempCtx = temp.getContext('2d', new RenderingContextSettings(true));
    tempCtx.putImageData(image, 0, 0);
    return temp.transferToImageBitmap();
  }

  compositeBitmap(bitmap: ImageBitmap, rect: MiuixRect, corners: MiuixCornerRadii): void {
    const octx = this.activeCtx;
    if (octx === null || bitmap.width <= 0 || bitmap.height <= 0) {
      return;
    }
    octx.save();
    octx.imageSmoothingEnabled = true;
    octx.imageSmoothingQuality = 'high';
    buildRoundRectPath(octx, rect.x, rect.y, rect.width, rect.height, corners);
    octx.clip();
    octx.drawImage(bitmap, rect.x, rect.y, rect.width, rect.height);
    octx.restore();
  }

  capture(rect: MiuixRect, downsample: number): ImageData | null {
    const octx = this.offscreenCtx;
    if (octx === null || !this.capturing || this.directMode) {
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

  toFullResBitmap(bitmap: ImageBitmap, rect: MiuixRect, corners: MiuixCornerRadii): ImageBitmap | null {
    const wPx = Math.max(1, Math.round(rect.width * this.density));
    const hPx = Math.max(1, Math.round(rect.height * this.density));
    const temp = new OffscreenCanvas(wPx, hPx, LengthMetricsUnit.PX);
    const tctx = temp.getContext('2d', new RenderingContextSettings(true));
    const scaledCorners: MiuixCornerRadii = {
      topLeft: corners.topLeft * this.density,
      topRight: corners.topRight * this.density,
      bottomRight: corners.bottomRight * this.density,
      bottomLeft: corners.bottomLeft * this.density
    };
    tctx.save();
    tctx.imageSmoothingEnabled = true;
    tctx.imageSmoothingQuality = 'high';
    buildRoundRectPath(tctx, 0, 0, wPx, hPx, scaledCorners);
    tctx.clip();
    tctx.drawImage(bitmap, 0, 0, wPx, hPx);
    tctx.restore();
    return temp.transferToImageBitmap();
  }

  compositeMaskedBitmap(bitmap: ImageBitmap, rect: MiuixRect): void {
    const octx = this.activeCtx;
    if (octx === null || bitmap.width <= 0 || bitmap.height <= 0) {
      return;
    }
    octx.save();
    octx.imageSmoothingEnabled = false;
    octx.drawImage(bitmap, rect.x, rect.y, rect.width, rect.height);
    octx.restore();
  }

  composite(image: ImageData, rect: MiuixRect, corners: MiuixCornerRadii): void {
    const bitmap = this.toBitmap(image);
    if (bitmap === null) {
      return;
    }
    this.compositeBitmap(bitmap, rect, corners);
  }
}
