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
import { MiuixColumn, MiuixRow, MiuixSpacer, MiuixText } from './MiuixNodes';
import { MiuixButtonRole } from './MiuixComponents';
import { handBlurImageData } from './MiuixBlur';
import { applyMiuixGlassMaterial, drawMiuixGlassRim, MiuixGlassKind } from './MiuixGlassMaterial';
import { roundRectPath } from './MiuixDraw';
import { MiuixGlass, MiuixShape, MiuixSizes, MiuixTypography } from '../MiuixTokens';
import { hilog } from '@kit.PerformanceAnalysisKit';

export interface MiuixDialogProps {
  colors: MiuixCanvasColorScheme;
  title: string;
  summary?: string;
  children: MiuixSceneNode[];
  onDismiss?: (() => void) | null;
  // 底层页面内容的修订键（由调用方维护）；传入后启用自绘玻璃卡片的模糊/位图缓存，缺省则每帧离屏重算。
  cacheKey?: string;
  baseBlur?: number;
  downsample?: number;
  debugLog?: boolean;
}

// 模态对话框：scrim + 居中卡片；内容（TextField/按钮等）仍走自绘节点与现有输入桥。
export class MiuixDialogNode extends MiuixSceneNode {
  private props: MiuixDialogProps;
  private card: MiuixSceneNode;
  private cardWidth: number = 0;

  constructor(props: MiuixDialogProps) {
    super();
    this.props = props;
    const cardChildren: MiuixSceneNode[] = [];
    if (props.title.length > 0) {
      cardChildren.push(MiuixText({
        text: props.title,
        fontSize: MiuixTypography.title3.size,
        fontWeight: 500,
        color: props.colors.onSurface,
        lineHeight: 28,
        maxLines: 2
      }));
    }
    if (props.summary !== undefined && props.summary.length > 0) {
      if (cardChildren.length > 0) {
        cardChildren.push(MiuixSpacer({ height: 8 }));
      }
      cardChildren.push(MiuixText({
        text: props.summary,
        fontSize: MiuixTypography.body2.size,
        fontWeight: 400,
        color: props.colors.onSurfaceVariantSummary,
        lineHeight: 20,
        maxLines: 4
      }));
    }
    if (props.children.length > 0) {
      if (cardChildren.length > 0) {
        cardChildren.push(MiuixSpacer({ height: 16 }));
      }
      for (let i = 0; i < props.children.length; i++) {
        cardChildren.push(props.children[i]);
      }
    }
    this.card = MiuixColumn({
      children: cardChildren,
      paddingTop: 24,
      paddingBottom: 24,
      paddingLeft: 24,
      paddingRight: 24,
      gap: 0,
      // 背景由 DialogNode 的 Miuix Glass 材质与边缘光提供；卡片本身只负责圆角裁剪与内容。
      cornerRadius: MiuixShape.dialog,
      clip: true
    });
  }

  layout(env: MiuixLayoutEnv, x: number, y: number, maxWidth: number): number {
    this.x = 0;
    this.y = 0;
    this.width = env.viewport.width;
    this.height = env.viewport.height;
    this.cardWidth = Math.min(Math.max(0, env.viewport.width - 48), MiuixSizes.dialogMaxWidth);
    const cardX = (env.viewport.width - this.cardWidth) / 2;
    // 先量卡片高度，再按视口居中二次布局。
    this.card.layout(env, cardX, 0, this.cardWidth);
    const cardY = Math.max(24, (env.viewport.height - this.card.height) / 2);
    this.card.layout(env, cardX, cardY, this.cardWidth);
    return this.height;
  }

  paint(env: MiuixCanvasEnv): void {
    const ctx = env.ctx;
    const corners: MiuixCornerRadii = {
      topLeft: MiuixShape.dialog,
      topRight: MiuixShape.dialog,
      bottomRight: MiuixShape.dialog,
      bottomLeft: MiuixShape.dialog
    };
    const cardRect = new MiuixRect(this.card.x, this.card.y, this.card.width, this.card.height);
    // 上游 GlassDialog 的 backdrop 是先压暗（scrim）再模糊/着色的；因此先画 scrim 再回读卡片区域。
    ctx.save();
    ctx.fillStyle = env.colors.scrim;
    ctx.fillRect(0, 0, env.viewport.width, env.viewport.height);
    ctx.restore();
    const fullKey = this.glassCacheKey(env);
    let bitmap: ImageBitmap | null = fullKey !== null ? env.backdrop.cacheGetBitmap(fullKey) : null;
    const hit = bitmap !== null;
    if (bitmap === null) {
      const start = Date.now();
      const ds = Math.max(1, Math.round(this.props.downsample ?? 8));
      const image = env.backdrop.capture(cardRect, ds);
      if (image !== null) {
        const factor = image.width / Math.max(1, cardRect.width * env.viewport.density);
        const sigma = (this.props.baseBlur ?? MiuixGlass.materialBlurDialog) * env.viewport.density * factor;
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
        const blurDone = Date.now();
        if (this.props.debugLog === true) {
          hilog.info(0x0000, 'MiuixDialog', 'capture=' + (blurStart - start).toString() +
            'ms blur=' + (blurDone - blurStart).toString() + 'ms sigma=' + sigma.toFixed(1) +
            ' image=' + image.width.toString() + 'x' + image.height.toString() + ' cached=false');
        }
      }
    }
    const compositeStart = Date.now();
    if (bitmap !== null) {
      env.backdrop.compositeMaskedBitmap(bitmap, cardRect);
    }
    this.card.paint(env);
    drawMiuixGlassRim(ctx, cardRect.x, cardRect.y, cardRect.width, cardRect.height, corners,
      MiuixGlassKind.Dialog, env.viewport.dark);
    if (this.props.debugLog === true && hit) {
      hilog.info(0x0000, 'MiuixDialog', 'glass cache hit composite=' + (Date.now() - compositeStart).toString() + 'ms');
    }
  }

  private glassCacheKey(env: MiuixCanvasEnv): string | null {
    const pageKey = this.props.cacheKey;
    if (pageKey === undefined || pageKey.length === 0) {
      return null;
    }
    const c = this.card;
    return pageKey + '|dialog|' + env.viewport.width.toFixed(2) + 'x' + env.viewport.height.toFixed(2) + '|' +
      c.x.toFixed(2) + ',' + c.y.toFixed(2) + ',' + c.width.toFixed(2) + ',' + c.height.toFixed(2) + '|' +
      (this.props.baseBlur ?? MiuixGlass.materialBlurDialog).toString() + '|' +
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
    // 模态：卡片内可捕获拖动/长按，卡片外返回空；Up 仍走 tapAt→root 的模态路由。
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
}

export function MiuixDialog(props: MiuixDialogProps): MiuixSceneNode {
  return new MiuixDialogNode(props);
}

export interface MiuixDialogButtonsProps {
  colors: MiuixCanvasColorScheme;
  confirmLabel: string;
  role?: MiuixButtonRole;
  confirmEnabled?: boolean;
  cancelLabel?: string;
  onCancel: () => void;
  onConfirm: () => void;
}

// 对照上游 GlassDialogButton：Normal/Destructive 使用半透明 tonal 填充（复用 press token），
// Primary 使用 primary 填充；Destructive 只有文字是 error 色，不整块填红。
// 当前尚无按压指示层；悬停/按压反馈留待后续。
function dialogButtonFill(colors: MiuixCanvasColorScheme, role: MiuixButtonRole, enabled: boolean): string {
  if (role === MiuixButtonRole.Primary) {
    return enabled ? colors.primary : colors.disabledPrimaryButton;
  }
  return colors.press;
}

function dialogButtonTextColor(colors: MiuixCanvasColorScheme, role: MiuixButtonRole, enabled: boolean): string {
  if (role === MiuixButtonRole.Primary) {
    return enabled ? colors.onPrimary : colors.disabledOnPrimaryButton;
  }
  if (!enabled) {
    return colors.disabledOnSurface;
  }
  return role === MiuixButtonRole.Destructive ? colors.error : colors.onSurface;
}

function glassDialogButton(colors: MiuixCanvasColorScheme, label: string, role: MiuixButtonRole, enabled: boolean,
  onTap: () => void): MiuixSceneNode {
  return MiuixRow({
    height: 50,
    flexGrow: 1,
    alignItems: 1,
    paddingLeft: 24,
    paddingRight: 24,
    gap: 0,
    backgroundColor: dialogButtonFill(colors, role, enabled),
    cornerRadius: MiuixShape.button,
    clip: true,
    onTap: enabled ? onTap : null,
    children: [
      MiuixText({
        text: label,
        fontSize: MiuixTypography.body1.size,
        fontWeight: 500,
        color: dialogButtonTextColor(colors, role, enabled),
        lineHeight: 22.4,
        maxLines: 1,
        flexGrow: 1,
        textAlign: 1
      })
    ]
  });
}

export function MiuixDialogButtons(props: MiuixDialogButtonsProps): MiuixSceneNode {
  return MiuixRow({
    height: 50,
    alignItems: 0,
    gap: 10,
    children: [
      glassDialogButton(props.colors, props.cancelLabel ?? '取消', MiuixButtonRole.Neutral, true, props.onCancel),
      glassDialogButton(props.colors, props.confirmLabel, props.role ?? MiuixButtonRole.Primary,
        props.confirmEnabled ?? true, props.onConfirm)
    ]
  });
}
