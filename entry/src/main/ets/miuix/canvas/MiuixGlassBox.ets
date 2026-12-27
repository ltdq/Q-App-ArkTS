import {
  MiuixCanvasEnv,
  MiuixCornerRadii,
  MiuixInputSpec,
  MiuixLayoutEnv,
  MiuixPointerSession,
  MiuixRect,
  MiuixSceneNode
} from './MiuixCanvasCore';
import { MiuixCanvasColorScheme } from './MiuixCanvasColors';
import { handBlurImageData } from './MiuixBlur';
import { roundRectPath } from './MiuixDraw';
import { MiuixGlass } from '../MiuixTokens';
import { applyMiuixGlassMaterial, drawMiuixGlassRim, MiuixGlassKind } from './MiuixGlassMaterial';
import { drawMiuixGlassShadow, MiuixGlassShadowKind } from './MiuixGlassShadow';
import { hilog } from '@kit.PerformanceAnalysisKit';

export interface MiuixGlassBoxProps {
  colors: MiuixCanvasColorScheme;
  content: MiuixSceneNode;
  // 0/缺省时由内容高度决定；宽度缺省填满父级。
  width?: number;
  height?: number;
  flexGrow?: number;
  cornerRadius: number;
  fill: string;
  borderColor?: string;
  borderWidth?: number;
  blur?: number;
  downsample?: number;
  // 底层内容修订键；传入后启用自绘模糊/缓存，缺省则每帧离屏重算。
  cacheKey?: string;
  // 传入后改用 Miuix Glass 材质色层（模糊后按上游配方 blend）并绘制 bloom 边缘光；
  // 此时 fill/边框不再参与绘制（fill 仅作为无材质时的兜底）。
  material?: MiuixGlassKind;
  // 可选的 Miuix GlassShadows 投影（Float/Regular）；在玻璃底之下、页面内容之上绘制。
  shadow?: MiuixGlassShadowKind;
  debugLog?: boolean;
}

// 可复用的手绘玻璃容器：先回读自身区域，模糊并缓存全分辨率位图，再叠 fill + 内容 + 描边。
export class MiuixGlassBoxNode extends MiuixSceneNode {
  private props: MiuixGlassBoxProps;
  private content: MiuixSceneNode;

  constructor(props: MiuixGlassBoxProps) {
    super();
    this.props = props;
    this.content = props.content;
    this.preferredWidth = props.width ?? 0;
    this.flexGrow = props.flexGrow ?? 0;
  }

  layout(env: MiuixLayoutEnv, x: number, y: number, maxWidth: number): number {
    this.x = x;
    this.y = y;
    this.width = this.preferredWidth > 0 ? Math.min(this.preferredWidth, maxWidth) : maxWidth;
    const contentHeight = this.content.layout(env, x, y, this.width);
    this.height = this.props.height !== undefined && this.props.height > 0 ? this.props.height : contentHeight;
    return this.height;
  }

  private glassCacheKey(env: MiuixCanvasEnv): string | null {
    const pageKey = this.props.cacheKey;
    if (pageKey === undefined || pageKey.length === 0) {
      return null;
    }
    return pageKey + '|glassbox|' + env.viewport.width.toFixed(2) + 'x' + env.viewport.height.toFixed(2) + '|' +
      this.x.toFixed(2) + ',' + this.y.toFixed(2) + ',' + this.width.toFixed(2) + ',' + this.height.toFixed(2) + '|' +
      (this.props.blur ?? MiuixGlass.materialBlurPuredThin).toString() + '|' +
      (this.props.downsample ?? 8).toString() + '|' + (env.viewport.dark ? 'd' : 'l') + '|' +
      (this.props.material !== undefined ? 'm' + this.props.material.toString() : 'flat');
  }

  isDirectSafe(env: MiuixCanvasEnv): boolean {
    if (!this.content.isDirectSafe(env)) {
      return false;
    }
    const key = this.glassCacheKey(env);
    if (key === null) {
      return false;
    }
    return env.backdrop.cacheGetBitmap(key) !== null;
  }

  collectInputs(out: MiuixInputSpec[]): void {
    this.content.collectInputs(out);
  }

  pressTargetAt(px: number, py: number): MiuixSceneNode | null {
    if (this.contains(px, py)) {
      return this.content.pressTargetAt(px, py);
    }
    return null;
  }

  beginPointer(px: number, py: number): MiuixPointerSession | null {
    if (this.contains(px, py)) {
      return this.content.beginPointer(px, py);
    }
    return null;
  }

  tapAt(px: number, py: number): boolean {
    if (!this.contains(px, py)) {
      return false;
    }
    return this.content.tapAt(px, py);
  }

  paint(env: MiuixCanvasEnv): void {
    const ctx = env.ctx;
    const radius = this.props.cornerRadius;
    const corners: MiuixCornerRadii = {
      topLeft: radius,
      topRight: radius,
      bottomRight: radius,
      bottomLeft: radius
    };
    const boxRect = new MiuixRect(this.x, this.y, this.width, this.height);
    const fullKey = this.glassCacheKey(env);
    let bitmap: ImageBitmap | null = fullKey !== null ? env.backdrop.cacheGetBitmap(fullKey) : null;
    const hit = bitmap !== null;
    if (bitmap === null) {
      const start = Date.now();
      const ds = Math.max(1, Math.round(this.props.downsample ?? 8));
      const image = env.backdrop.capture(boxRect, ds);
      if (image !== null) {
        const factor = image.width / Math.max(1, boxRect.width * env.viewport.density);
        const sigma = (this.props.blur ?? MiuixGlass.materialBlurPuredThin) * env.viewport.density * factor;
        const blurStart = Date.now();
        const blurred = handBlurImageData(image, sigma, 2);
        if (this.props.material !== undefined) {
          applyMiuixGlassMaterial(blurred, this.props.material, env.viewport.dark);
        }
        const lowBitmap = env.backdrop.toBitmap(blurred);
        if (lowBitmap !== null) {
          bitmap = env.backdrop.toFullResBitmap(lowBitmap, boxRect, corners);
          if (bitmap !== null && fullKey !== null) {
            env.backdrop.cachePutBitmap(fullKey, bitmap);
          }
        }
        if (this.props.debugLog === true) {
          hilog.info(0x0000, 'MiuixGlassBox', 'capture=' + (blurStart - start).toString() + 'ms blur=' +
            (Date.now() - blurStart).toString() + 'ms sigma=' + sigma.toFixed(1) + ' cached=false');
        }
      }
    }
    const compositeStart = Date.now();
    if (this.props.shadow !== undefined) {
      drawMiuixGlassShadow(env, boxRect.x, boxRect.y, boxRect.width, boxRect.height, corners, this.props.shadow);
    }
    if (bitmap !== null) {
      env.backdrop.compositeMaskedBitmap(bitmap, boxRect);
    }
    const material = this.props.material;
    if (material === undefined) {
      ctx.save();
      roundRectPath(ctx, boxRect.x, boxRect.y, boxRect.width, boxRect.height, corners);
      ctx.fillStyle = this.props.fill;
      ctx.fill();
      ctx.restore();
    }
    ctx.save();
    roundRectPath(ctx, boxRect.x, boxRect.y, boxRect.width, boxRect.height, corners);
    ctx.clip();
    this.content.paint(env);
    ctx.restore();
    if (material !== undefined) {
      drawMiuixGlassRim(ctx, boxRect.x, boxRect.y, boxRect.width, boxRect.height, corners, material,
        env.viewport.dark);
    } else if (this.props.borderColor !== undefined && (this.props.borderWidth ?? 0) > 0) {
      ctx.save();
      roundRectPath(ctx, boxRect.x, boxRect.y, boxRect.width, boxRect.height, corners);
      ctx.strokeStyle = this.props.borderColor;
      ctx.lineWidth = this.props.borderWidth ?? 1;
      ctx.stroke();
      ctx.restore();
    }
    if (this.props.debugLog === true && hit) {
      hilog.info(0x0000, 'MiuixGlassBox', 'glass cache hit composite=' +
        (Date.now() - compositeStart).toString() + 'ms');
    }
  }
}

export function MiuixGlassBox(props: MiuixGlassBoxProps): MiuixSceneNode {
  return new MiuixGlassBoxNode(props);
}
