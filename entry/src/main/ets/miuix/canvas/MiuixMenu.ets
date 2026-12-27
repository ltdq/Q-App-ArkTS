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
import { MiuixColumn, MiuixRow, MiuixText } from './MiuixNodes';
import { MiuixIcon } from './MiuixComponents';
import { MiuixGlyph } from './MiuixGlyphs';
import { handBlurImageData } from './MiuixBlur';
import { applyMiuixGlassMaterial, drawMiuixGlassRim, MiuixGlassKind } from './MiuixGlassMaterial';
import { drawMiuixGlassShadow, MiuixGlassShadowKind } from './MiuixGlassShadow';
import { roundRectPath } from './MiuixDraw';
import { MiuixGlass, MiuixShape, MiuixSizes, MiuixTypography } from '../MiuixTokens';
import { hilog } from '@kit.PerformanceAnalysisKit';

export interface MiuixMenuItemSpec {
  label: string;
  glyph?: MiuixGlyph;
  destructive?: boolean;
  onTap: () => void;
}

export interface MiuixMenuProps {
  colors: MiuixCanvasColorScheme;
  items: MiuixMenuItemSpec[];
  anchorX: number;
  anchorY: number;
  width?: number;
  onDismiss?: (() => void) | null;
  // 底层页面修订键；传入后启用玻璃模糊/位图缓存。
  cacheKey?: string;
  baseBlur?: number;
  downsample?: number;
  debugLog?: boolean;
}

// 长按/点击触发的浮层菜单：透明模态层 + 手绘玻璃卡片。
export class MiuixMenuNode extends MiuixSceneNode {
  private props: MiuixMenuProps;
  private card: MiuixSceneNode;
  private menuWidth: number = 224;

  constructor(props: MiuixMenuProps) {
    super();
    this.props = props;
    const rows: MiuixSceneNode[] = [];
    for (let i = 0; i < props.items.length; i++) {
      const item = props.items[i];
      const rowChildren: MiuixSceneNode[] = [];
      if (item.glyph !== undefined) {
        rowChildren.push(MiuixIcon({
          glyph: item.glyph,
          size: 24,
          color: item.destructive === true ? props.colors.error : props.colors.onSurface
        }));
      }
      rowChildren.push(MiuixText({
        text: item.label,
        fontSize: MiuixTypography.main.size,
        fontWeight: 400,
        color: item.destructive === true ? props.colors.error : props.colors.onSurface,
        lineHeight: 24,
        maxLines: 1,
        flexGrow: 1
      }));
      rows.push(MiuixRow({
        height: 48,
        alignItems: 1,
        paddingLeft: MiuixSizes.popupItemPaddingHorizontal,
        paddingRight: MiuixSizes.popupItemPaddingHorizontal,
        gap: MiuixSizes.popupItemIconGap,
        onTap: item.onTap,
        children: rowChildren
      }));
    }
    this.card = MiuixColumn({
      children: rows,
      paddingTop: MiuixSizes.popupContentPaddingVertical,
      paddingBottom: MiuixSizes.popupContentPaddingVertical,
      paddingLeft: 0,
      paddingRight: 0,
      gap: 0,
      cornerRadius: MiuixShape.popup,
      clip: true
    });
  }

  layout(env: MiuixLayoutEnv, x: number, y: number, maxWidth: number): number {
    this.x = 0;
    this.y = 0;
    this.width = env.viewport.width;
    this.height = env.viewport.height;
    const margin = MiuixSizes.popupSafeMargin;
    this.menuWidth = Math.min(Math.max(MiuixSizes.popupMinWidth, this.props.width ?? 224),
      Math.max(120, env.viewport.width - margin * 2));
    // 先量高度，再决定在锚点上方或下方展开并做视口裁切。
    this.card.layout(env, 0, 0, this.menuWidth);
    const menuHeight = this.card.height;
    const preferredBelow = this.props.anchorY + 8;
    let top = preferredBelow;
    if (top + menuHeight > env.viewport.height - margin) {
      top = this.props.anchorY - 8 - menuHeight;
    }
    top = Math.min(Math.max(margin, top), Math.max(margin, env.viewport.height - menuHeight - margin));
    const left = Math.min(Math.max(margin, this.props.anchorX - 16),
      Math.max(margin, env.viewport.width - this.menuWidth - margin));
    this.card.layout(env, left, top, this.menuWidth);
    return this.height;
  }

  private glassCacheKey(env: MiuixCanvasEnv): string | null {
    const pageKey = this.props.cacheKey;
    if (pageKey === undefined || pageKey.length === 0) {
      return null;
    }
    const c = this.card;
    return pageKey + '|menu|' + env.viewport.width.toFixed(2) + 'x' + env.viewport.height.toFixed(2) + '|' +
      c.x.toFixed(2) + ',' + c.y.toFixed(2) + ',' + c.width.toFixed(2) + ',' + c.height.toFixed(2) + '|' +
      (this.props.baseBlur ?? MiuixGlass.materialBlurPopup).toString() + '|' +
      (this.props.downsample ?? 8).toString() + '|' + (env.viewport.dark ? 'd' : 'l');
  }

  isDirectSafe(env: MiuixCanvasEnv): boolean {
    if (!this.card.isDirectSafe(env)) {
      return false;
    }
    const key = this.glassCacheKey(env);
    if (key === null) {
      return false;
    }
    return env.backdrop.cacheGetBitmap(key) !== null;
  }

  collectInputs(out: MiuixInputSpec[]): void {
    this.card.collectInputs(out);
  }

  pressTargetAt(px: number, py: number): MiuixSceneNode | null {
    if (this.card.contains(px, py)) {
      return this.card.pressTargetAt(px, py);
    }
    return null;
  }

  beginPointer(px: number, py: number): MiuixPointerSession | null {
    if (this.card.contains(px, py)) {
      return this.card.beginPointer(px, py);
    }
    return null;
  }

  tapAt(px: number, py: number): boolean {
    if (this.card.contains(px, py)) {
      this.card.tapAt(px, py);
    } else if (this.props.onDismiss != null) {
      this.props.onDismiss();
    }
    return true;
  }

  paint(env: MiuixCanvasEnv): void {
    const ctx = env.ctx;
    const corners: MiuixCornerRadii = {
      topLeft: MiuixShape.popup,
      topRight: MiuixShape.popup,
      bottomRight: MiuixShape.popup,
      bottomLeft: MiuixShape.popup
    };
    const cardRect = new MiuixRect(this.card.x, this.card.y, this.card.width, this.card.height);
    const fullKey = this.glassCacheKey(env);
    let bitmap: ImageBitmap | null = fullKey !== null ? env.backdrop.cacheGetBitmap(fullKey) : null;
    const hit = bitmap !== null;
    if (bitmap === null) {
      const start = Date.now();
      const ds = Math.max(1, Math.round(this.props.downsample ?? 8));
      const image = env.backdrop.capture(cardRect, ds);
      if (image !== null) {
        const factor = image.width / Math.max(1, cardRect.width * env.viewport.density);
        const sigma = (this.props.baseBlur ?? MiuixGlass.materialBlurPopup) * env.viewport.density * factor;
        const blurStart = Date.now();
        const blurred = handBlurImageData(image, sigma, 2);
        applyMiuixGlassMaterial(blurred, MiuixGlassKind.Dialog, env.viewport.dark);
        const lowBitmap = env.backdrop.toBitmap(blurred);
        if (lowBitmap !== null) {
          bitmap = env.backdrop.toFullResBitmap(lowBitmap, cardRect, corners);
          if (bitmap !== null && fullKey !== null) {
            env.backdrop.cachePutBitmap(fullKey, bitmap);
          }
        }
        if (this.props.debugLog === true) {
          hilog.info(0x0000, 'MiuixMenu', 'capture=' + (blurStart - start).toString() + 'ms blur=' +
            (Date.now() - blurStart).toString() + 'ms sigma=' + sigma.toFixed(1) + ' cached=false');
        }
      }
    }
    const compositeStart = Date.now();
    drawMiuixGlassShadow(env, cardRect.x, cardRect.y, cardRect.width, cardRect.height, corners,
      MiuixGlassShadowKind.Regular);
    if (bitmap !== null) {
      env.backdrop.compositeMaskedBitmap(bitmap, cardRect);
    }
    this.card.paint(env);
    drawMiuixGlassRim(ctx, cardRect.x, cardRect.y, cardRect.width, cardRect.height, corners,
      MiuixGlassKind.Dialog, env.viewport.dark);
    if (this.props.debugLog === true && hit) {
      hilog.info(0x0000, 'MiuixMenu', 'glass cache hit composite=' + (Date.now() - compositeStart).toString() + 'ms');
    }
  }
}

export function MiuixMenu(props: MiuixMenuProps): MiuixSceneNode {
  return new MiuixMenuNode(props);
}
