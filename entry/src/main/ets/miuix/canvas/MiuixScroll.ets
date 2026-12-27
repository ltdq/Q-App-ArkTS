import {
  MiuixCanvasEnv,
  MiuixCornerRadii,
  MiuixInputSpec,
  MiuixLayoutEnv,
  MiuixPointerSession,
  MiuixSceneNode
} from './MiuixCanvasCore';
import { roundRectPath } from './MiuixDraw';

export interface MiuixScrollProps {
  content: MiuixSceneNode;
  scrollOffset: number;
  // 不传或 <=0 时：高度补齐到视口底部（要求放在页面根部/上方高度固定的容器中）；传值则使用固定高度。
  height?: number;
  onScroll?: ((offset: number) => void) | null;
  onScrollEnd?: (() => void) | null;
  cornerRadius?: number;
}

// 通用纵向滚动容器：自绘内容 + 拖动会话 + 圆角裁剪；与 GlassSheet 的手绘模糊无关。
export class MiuixScrollNode extends MiuixSceneNode {
  private props: MiuixScrollProps;

  constructor(props: MiuixScrollProps) {
    super();
    this.props = props;
  }

  private viewportHeight(env: MiuixLayoutEnv): number {
    const fixed = this.props.height ?? 0;
    if (fixed > 0) {
      return fixed;
    }
    return Math.max(0, env.viewport.height - this.y);
  }

  layout(env: MiuixLayoutEnv, x: number, y: number, maxWidth: number): number {
    this.x = x;
    this.y = y;
    this.width = maxWidth;
    this.height = this.viewportHeight(env);
    this.props.content.layout(env, x, y - this.props.scrollOffset, maxWidth);
    return this.height;
  }

  paint(env: MiuixCanvasEnv): void {
    const ctx = env.ctx;
    ctx.save();
    ctx.beginPath();
    const radius = this.props.cornerRadius ?? 0;
    if (radius > 0) {
      const corners: MiuixCornerRadii = {
        topLeft: radius,
        topRight: radius,
        bottomRight: radius,
        bottomLeft: radius
      };
      roundRectPath(ctx, this.x, this.y, this.width, this.height, corners);
    } else {
      ctx.rect(this.x, this.y, this.width, this.height);
    }
    ctx.clip();
    this.props.content.paint(env);
    ctx.restore();
  }

  isDirectSafe(env: MiuixCanvasEnv): boolean {
    return this.props.content.isDirectSafe(env);
  }

  collectInputs(out: MiuixInputSpec[]): void {
    this.props.content.collectInputs(out);
  }

  private maxScroll(): number {
    return Math.max(0, this.props.content.height - this.height);
  }

  tapAt(px: number, py: number): boolean {
    if (!this.contains(px, py)) {
      return false;
    }
    return this.props.content.tapAt(px, py);
  }

  pressTargetAt(px: number, py: number): MiuixSceneNode | null {
    if (this.contains(px, py)) {
      return this.props.content.pressTargetAt(px, py);
    }
    return null;
  }

  beginPointer(px: number, py: number): MiuixPointerSession | null {
    if (this.props.onScroll == null || this.maxScroll() <= 0 || !this.contains(px, py)) {
      return null;
    }
    return new MiuixScrollDragSession(this, px, py, this.props.scrollOffset);
  }

  // 拖动会话调用：按内容高度限制范围后回传。
  applyScrollFromDrag(offset: number): void {
    const clamped = Math.min(Math.max(offset, 0), this.maxScroll());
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
}

class MiuixScrollDragSession implements MiuixPointerSession {
  private scroll: MiuixScrollNode;
  private startX: number;
  private startY: number;
  private startOffset: number;
  private moved: boolean = false;
  private active: boolean = true;

  constructor(scroll: MiuixScrollNode, startX: number, startY: number, startOffset: number) {
    this.scroll = scroll;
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
    this.scroll.applyScrollFromDrag(this.startOffset - dy);
  }

  up(px: number, py: number): void {
    if (!this.active) {
      return;
    }
    this.active = false;
    if (this.moved) {
      this.scroll.finishScrollDrag();
    } else {
      this.scroll.tapContentAt(this.startX, this.startY);
    }
  }

  cancel(): void {
    if (!this.active) {
      return;
    }
    this.active = false;
    if (this.moved) {
      this.scroll.finishScrollDrag();
    }
  }
}

export function MiuixScroll(props: MiuixScrollProps): MiuixSceneNode {
  return new MiuixScrollNode(props);
}
