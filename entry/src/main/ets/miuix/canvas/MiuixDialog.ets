import {
  MiuixCanvasEnv,
  MiuixInputSpec,
  MiuixLayoutEnv,
  MiuixPointerSession,
  MiuixSceneNode
} from './MiuixCanvasCore';
import { MiuixCanvasColorScheme } from './MiuixCanvasColors';
import { MiuixColumn, MiuixRow, MiuixSpacer, MiuixText } from './MiuixNodes';
import { MiuixButton, MiuixButtonRole } from './MiuixComponents';
import { MiuixShape, MiuixSizes, MiuixTypography } from '../MiuixTokens';

export interface MiuixDialogProps {
  colors: MiuixCanvasColorScheme;
  title: string;
  summary?: string;
  children: MiuixSceneNode[];
  onDismiss?: (() => void) | null;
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
      // 暂用不透明 surfaceContainerHigh 代替半透明 dialogFill：在接入自绘玻璃对话框前避免底层内容透出。
      backgroundColor: props.colors.surfaceContainerHigh,
      cornerRadius: MiuixShape.dialog,
      borderColor: props.colors.glassHighlight,
      borderWidth: 1,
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
    ctx.save();
    ctx.fillStyle = env.colors.scrim;
    ctx.fillRect(0, 0, env.viewport.width, env.viewport.height);
    ctx.restore();
    this.card.paint(env);
  }

  isDirectSafe(env: MiuixCanvasEnv): boolean {
    return this.card.isDirectSafe(env);
  }

  collectInputs(out: MiuixInputSpec[]): void {
    this.card.collectInputs(out);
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

export function MiuixDialogButtons(props: MiuixDialogButtonsProps): MiuixSceneNode {
  return MiuixRow({
    height: 50,
    alignItems: 0,
    gap: 10,
    children: [
      MiuixButton({
        colors: props.colors,
        label: props.cancelLabel ?? '取消',
        role: MiuixButtonRole.Neutral,
        enabled: true,
        height: 50,
        flexGrow: 1,
        onTap: props.onCancel
      }),
      MiuixButton({
        colors: props.colors,
        label: props.confirmLabel,
        role: props.role ?? MiuixButtonRole.Primary,
        enabled: props.confirmEnabled ?? true,
        height: 50,
        flexGrow: 1,
        onTap: props.onConfirm
      })
    ]
  });
}
