import {
  MiuixCanvasEnv,
  MiuixCornerRadii,
  MiuixInputSpec,
  MiuixLayoutEnv,
  MiuixPointerSession,
  MiuixSceneNode
} from './MiuixCanvasCore';
import {
  miuixFont,
  miuixLineHeight,
  MiuixDrawTextStyle,
  roundRectPath,
  wrapMiuixText
} from './MiuixDraw';

export interface MiuixBoxStyle {
  paddingTop?: number;
  paddingRight?: number;
  paddingBottom?: number;
  paddingLeft?: number;
  gap?: number;
  backgroundColor?: string;
  cornerRadius?: number;
  borderColor?: string;
  borderWidth?: number;
  clip?: boolean;
  height?: number;
  width?: number;
  flexGrow?: number;
  onTap?: (() => void) | null;
  onLongPress?: ((px: number, py: number) => void) | null;
}

function cornersOf(radius: number): MiuixCornerRadii {
  const corners: MiuixCornerRadii = {
    topLeft: radius,
    topRight: radius,
    bottomRight: radius,
    bottomLeft: radius
  };
  return corners;
}

// 容器公共部分：内边距、间距、圆角填充/描边、裁剪与子节点命中测试。
export abstract class MiuixBoxBase extends MiuixSceneNode {
  protected children: MiuixSceneNode[] = [];
  protected padTop: number = 0;
  protected padRight: number = 0;
  protected padBottom: number = 0;
  protected padLeft: number = 0;
  protected gap: number = 0;
  protected boxBackground: string | null = null;
  protected boxRadius: number = 0;
  protected boxBorderColor: string | null = null;
  protected boxBorderWidth: number = 0;
  protected boxClip: boolean = false;
  protected fixedHeight: number = 0;

  protected configure(children: MiuixSceneNode[], style: MiuixBoxStyle): void {
    this.children = children;
    this.padTop = style.paddingTop ?? 0;
    this.padRight = style.paddingRight ?? 0;
    this.padBottom = style.paddingBottom ?? 0;
    this.padLeft = style.paddingLeft ?? 0;
    this.gap = style.gap ?? 0;
    this.boxBackground = style.backgroundColor ?? null;
    this.boxRadius = style.cornerRadius ?? 0;
    this.boxBorderColor = style.borderColor ?? null;
    this.boxBorderWidth = style.borderWidth ?? 0;
    this.boxClip = style.clip ?? false;
    this.fixedHeight = style.height ?? 0;
    this.preferredWidth = style.width ?? 0;
    this.flexGrow = style.flexGrow ?? 0;
    this.onTap = style.onTap ?? null;
    this.onLongPress = style.onLongPress ?? null;
  }

  protected drawBox(env: MiuixCanvasEnv): void {
    const ctx = env.ctx;
    if (this.boxBackground !== null) {
      ctx.save();
      if (this.boxRadius > 0) {
        roundRectPath(ctx, this.x, this.y, this.width, this.height, cornersOf(this.boxRadius));
      } else {
        ctx.beginPath();
        ctx.rect(this.x, this.y, this.width, this.height);
      }
      ctx.fillStyle = this.boxBackground;
      ctx.fill();
      ctx.restore();
    }
  }

  protected clipChildren(env: MiuixCanvasEnv): void {
    if (!this.boxClip || this.boxRadius <= 0) {
      return;
    }
    roundRectPath(env.ctx, this.x, this.y, this.width, this.height, cornersOf(this.boxRadius));
    env.ctx.clip();
  }

  protected drawBorder(env: MiuixCanvasEnv): void {
    if (this.boxBorderColor === null || this.boxBorderWidth <= 0) {
      return;
    }
    const ctx = env.ctx;
    ctx.save();
    if (this.boxRadius > 0) {
      roundRectPath(ctx, this.x, this.y, this.width, this.height, cornersOf(this.boxRadius));
    } else {
      ctx.beginPath();
      ctx.rect(this.x, this.y, this.width, this.height);
    }
    ctx.strokeStyle = this.boxBorderColor;
    ctx.lineWidth = this.boxBorderWidth;
    ctx.stroke();
    ctx.restore();
  }

  protected paintChildren(env: MiuixCanvasEnv): void {
    for (let i = 0; i < this.children.length; i++) {
      this.children[i].paint(env);
    }
  }

  protected commonPaint(env: MiuixCanvasEnv): void {
    this.drawBox(env);
    env.ctx.save();
    this.clipChildren(env);
    this.paintChildren(env);
    env.ctx.restore();
    this.drawBorder(env);
  }

  isDirectSafe(env: MiuixCanvasEnv): boolean {
    for (let i = 0; i < this.children.length; i++) {
      if (!this.children[i].isDirectSafe(env)) {
        return false;
      }
    }
    return true;
  }

  collectInputs(out: MiuixInputSpec[]): void {
    for (let i = 0; i < this.children.length; i++) {
      this.children[i].collectInputs(out);
    }
  }

  beginPointer(px: number, py: number): MiuixPointerSession | null {
    for (let i = this.children.length - 1; i >= 0; i--) {
      if (!this.children[i].contains(px, py)) {
        continue;
      }
      const session = this.children[i].beginPointer(px, py);
      if (session !== null) {
        return session;
      }
    }
    return null;
  }

  pressTargetAt(px: number, py: number): MiuixSceneNode | null {
    for (let i = this.children.length - 1; i >= 0; i--) {
      if (!this.children[i].contains(px, py)) {
        continue;
      }
      const target = this.children[i].pressTargetAt(px, py);
      if (target !== null) {
        return target;
      }
    }
    if (this.onLongPress !== null && this.contains(px, py)) {
      return this;
    }
    return null;
  }

  hitTest(px: number, py: number): MiuixSceneNode | null {
    for (let i = this.children.length - 1; i >= 0; i--) {
      const hit = this.children[i].hitTest(px, py);
      if (hit !== null) {
        return hit;
      }
    }
    if (this.onTap !== null && this.contains(px, py)) {
      return this;
    }
    return null;
  }

  tapAt(px: number, py: number): boolean {
    for (let i = this.children.length - 1; i >= 0; i--) {
      if (this.children[i].tapAt(px, py)) {
        return true;
      }
    }
    if (this.onTap !== null && this.contains(px, py)) {
      this.onTap();
      return true;
    }
    return false;
  }
}

export interface MiuixColumnProps extends MiuixBoxStyle {
  children: MiuixSceneNode[];
  // 0 = 左对齐，1 = 水平居中，2 = 右对齐；填满宽度的子节点不受影响。
  alignItems?: number;
}

export class MiuixColumnNode extends MiuixBoxBase {
  private align: number = 0;

  constructor(props: MiuixColumnProps) {
    super();
    this.configure(props.children, props);
    this.align = props.alignItems ?? 0;
  }

  layout(env: MiuixLayoutEnv, x: number, y: number, maxWidth: number): number {
    this.x = x;
    this.y = y;
    this.width = this.preferredWidth > 0 ? Math.min(this.preferredWidth, maxWidth) : maxWidth;
    const innerWidth = Math.max(0, this.width - this.padLeft - this.padRight);
    let cursorY = y + this.padTop;
    const childYs: number[] = [];
    for (let i = 0; i < this.children.length; i++) {
      const child = this.children[i];
      childYs.push(cursorY);
      const childHeight = child.layout(env, x + this.padLeft, cursorY, innerWidth);
      cursorY += childHeight;
      if (i < this.children.length - 1) {
        cursorY += this.gap;
      }
    }
    if (this.align !== 0) {
      // 对固定宽度的子节点（图标等）按内宽做水平对齐；填满内宽的子节点（Text/Row）保持原宽。
      for (let i = 0; i < this.children.length; i++) {
        const child = this.children[i];
        if (child.width >= innerWidth - 0.01) {
          continue;
        }
        const offset = this.align === 1 ? (innerWidth - child.width) / 2 : innerWidth - child.width;
        if (offset > 0) {
          child.layout(env, x + this.padLeft + offset, childYs[i], child.width);
        }
      }
    }
    const naturalHeight = cursorY - y + this.padBottom;
    this.height = this.fixedHeight > 0 ? this.fixedHeight : naturalHeight;
    return this.height;
  }

  paint(env: MiuixCanvasEnv): void {
    this.commonPaint(env);
  }
}

export interface MiuixRowProps extends MiuixBoxStyle {
  children: MiuixSceneNode[];
  // 0 = 顶部对齐，1 = 垂直居中，2 = 底部对齐。
  alignItems?: number;
}

export class MiuixRowNode extends MiuixBoxBase {
  private align: number = 0;
  private columnWidths: number[] = [];
  private columnHeights: number[] = [];

  constructor(props: MiuixRowProps) {
    super();
    this.configure(props.children, props);
    this.align = props.alignItems ?? 0;
  }

  layout(env: MiuixLayoutEnv, x: number, y: number, maxWidth: number): number {
    this.x = x;
    this.y = y;
    this.width = this.preferredWidth > 0 ? Math.min(this.preferredWidth, maxWidth) : maxWidth;
    const innerWidth = Math.max(0, this.width - this.padLeft - this.padRight);
    const count = this.children.length;
    this.columnWidths = [];
    this.columnHeights = [];
    for (let i = 0; i < count; i++) {
      this.columnWidths.push(0);
      this.columnHeights.push(0);
    }
    let fixedTotal = 0;
    let flexTotal = 0;
    for (let i = 0; i < count; i++) {
      const child = this.children[i];
      if (child.flexGrow > 0) {
        flexTotal += child.flexGrow;
      } else {
        const width = child.preferredWidth > 0 ? child.preferredWidth : child.intrinsicWidth(env);
        this.columnWidths[i] = width;
        fixedTotal += width;
      }
    }
    const gaps = count > 1 ? this.gap * (count - 1) : 0;
    let remaining = Math.max(0, innerWidth - fixedTotal - gaps);
    if (flexTotal > 0) {
      for (let i = 0; i < count; i++) {
        const child = this.children[i];
        if (child.flexGrow > 0) {
          this.columnWidths[i] = remaining * child.flexGrow / flexTotal;
        }
      }
    }
    // 先在临时 y 布局量高；再按 alignItems 二次布局到最终 y，保证子节点自身已记录最终坐标。
    let cursorX = x + this.padLeft;
    let maxChildHeight = 0;
    for (let i = 0; i < count; i++) {
      const height = this.children[i].layout(env, cursorX, y + this.padTop, this.columnWidths[i]);
      this.columnHeights[i] = height;
      if (height > maxChildHeight) {
        maxChildHeight = height;
      }
      cursorX += this.columnWidths[i] + this.gap;
    }
    this.height = this.fixedHeight > 0 ? this.fixedHeight : this.padTop + maxChildHeight + this.padBottom;
    const availableHeight = this.fixedHeight > 0 ? this.fixedHeight - this.padTop - this.padBottom : maxChildHeight;
    if (this.align !== 0) {
      cursorX = x + this.padLeft;
      for (let i = 0; i < count; i++) {
        const offset = this.align === 1 ? (availableHeight - this.columnHeights[i]) / 2 :
          (availableHeight - this.columnHeights[i]);
        this.children[i].layout(env, cursorX, y + this.padTop + offset, this.columnWidths[i]);
        cursorX += this.columnWidths[i] + this.gap;
      }
    }
    return this.height;
  }

  paint(env: MiuixCanvasEnv): void {
    this.commonPaint(env);
  }
}

export interface MiuixTextProps {
  text: string;
  fontSize: number;
  fontWeight: number;
  color: string;
  lineHeight?: number;
  maxLines?: number;
  flexGrow?: number;
  // 0 = 左对齐，1 = 居中，2 = 右对齐（vp 宽度内）。
  textAlign?: number;
}

export class MiuixTextNode extends MiuixSceneNode {
  private text: string;
  private fontSize: number;
  private fontWeight: number;
  private color: string;
  private lineHeight: number;
  private maxLines: number;
  private textAlign: number;
  private lines: string[] = [];

  constructor(props: MiuixTextProps) {
    super();
    this.text = props.text;
    this.fontSize = props.fontSize;
    this.fontWeight = props.fontWeight;
    this.color = props.color;
    this.lineHeight = props.lineHeight ?? 0;
    this.maxLines = props.maxLines ?? 0;
    this.flexGrow = props.flexGrow ?? 0;
    this.textAlign = props.textAlign ?? 0;
  }

  private style(): MiuixDrawTextStyle {
    const style: MiuixDrawTextStyle = {
      fontSize: this.fontSize,
      fontWeight: this.fontWeight,
      lineHeight: this.lineHeight,
      color: this.color,
      maxLines: this.maxLines
    };
    return style;
  }

  intrinsicWidth(env: MiuixLayoutEnv): number {
    env.measureCtx.save();
    env.measureCtx.font = miuixFont(this.fontSize, this.fontWeight);
    const width = env.measureCtx.measureText(this.text).width;
    env.measureCtx.restore();
    return width;
  }

  layout(env: MiuixLayoutEnv, x: number, y: number, maxWidth: number): number {
    this.x = x;
    this.y = y;
    this.width = this.preferredWidth > 0 ? Math.min(this.preferredWidth, maxWidth) : maxWidth;
    const style = this.style();
    this.lines = wrapMiuixText(env.measureCtx, this.text, this.width, style);
    this.height = this.lines.length * miuixLineHeight(this.fontSize, this.lineHeight);
    return this.height;
  }

  paint(env: MiuixCanvasEnv): void {
    const ctx = env.ctx;
    const lineHeight = miuixLineHeight(this.fontSize, this.lineHeight);
    ctx.save();
    ctx.font = miuixFont(this.fontSize, this.fontWeight);
    ctx.fillStyle = this.color;
    ctx.textBaseline = 'top';
    let tx = this.x;
    if (this.textAlign === 1) {
      ctx.textAlign = 'center';
      tx = this.x + this.width / 2;
    } else if (this.textAlign === 2) {
      ctx.textAlign = 'right';
      tx = this.x + this.width;
    } else {
      ctx.textAlign = 'left';
    }
    for (let i = 0; i < this.lines.length; i++) {
      ctx.fillText(this.lines[i], tx, this.y + i * lineHeight);
    }
    ctx.restore();
  }
}

export interface MiuixSpacerProps {
  height?: number;
  width?: number;
  flexGrow?: number;
}

export class MiuixSpacerNode extends MiuixSceneNode {
  constructor(props: MiuixSpacerProps) {
    super();
    this.preferredHeight = props.height ?? 0;
    this.preferredWidth = props.width ?? 0;
    this.flexGrow = props.flexGrow ?? 0;
    this.onTap = null;
  }

  paint(env: MiuixCanvasEnv): void {
  }
}

export type MiuixDrawPainter = (env: MiuixCanvasEnv, node: MiuixDrawNode) => void;

export interface MiuixDrawProps {
  width: number;
  height: number;
  painter: MiuixDrawPainter;
  flexGrow?: number;
  onTap?: (() => void) | null;
}

export class MiuixDrawNode extends MiuixSceneNode {
  private painter: MiuixDrawPainter;

  constructor(props: MiuixDrawProps) {
    super();
    this.preferredWidth = props.width;
    this.preferredHeight = props.height;
    this.flexGrow = props.flexGrow ?? 0;
    this.painter = props.painter;
    this.onTap = props.onTap ?? null;
  }

  intrinsicWidth(env: MiuixLayoutEnv): number {
    return this.preferredWidth;
  }

  paint(env: MiuixCanvasEnv): void {
    env.ctx.save();
    this.painter(env, this);
    env.ctx.restore();
  }
}

// 可堆叠节点（后续卡片图标叠层/绝对定位会用到）；当前只提供同宽叠放。
export interface MiuixStackProps extends MiuixBoxStyle {
  children: MiuixSceneNode[];
}

export class MiuixStackNode extends MiuixBoxBase {
  constructor(props: MiuixStackProps) {
    super();
    this.configure(props.children, props);
  }

  layout(env: MiuixLayoutEnv, x: number, y: number, maxWidth: number): number {
    this.x = x;
    this.y = y;
    this.width = this.preferredWidth > 0 ? Math.min(this.preferredWidth, maxWidth) : maxWidth;
    const innerWidth = Math.max(0, this.width - this.padLeft - this.padRight);
    let maxHeight = 0;
    for (let i = 0; i < this.children.length; i++) {
      const height = this.children[i].layout(env, x + this.padLeft, y + this.padTop, innerWidth);
      if (height > maxHeight) {
        maxHeight = height;
      }
    }
    this.height = this.fixedHeight > 0 ? this.fixedHeight : this.padTop + maxHeight + this.padBottom;
    return this.height;
  }

  paint(env: MiuixCanvasEnv): void {
    this.commonPaint(env);
  }
}

export function MiuixColumn(props: MiuixColumnProps): MiuixSceneNode {
  return new MiuixColumnNode(props);
}

export function MiuixRow(props: MiuixRowProps): MiuixSceneNode {
  return new MiuixRowNode(props);
}

export function MiuixText(props: MiuixTextProps): MiuixSceneNode {
  return new MiuixTextNode(props);
}

export function MiuixSpacer(props: MiuixSpacerProps): MiuixSceneNode {
  return new MiuixSpacerNode(props);
}

export function MiuixDraw(props: MiuixDrawProps): MiuixSceneNode {
  return new MiuixDrawNode(props);
}

export function MiuixStack(props: MiuixStackProps): MiuixSceneNode {
  return new MiuixStackNode(props);
}

// 不产生自绘视觉，只把一个原生 IME 输入区域登记到宿主；通常叠在自绘字段的 Stack 上层。
export interface MiuixInputAreaProps {
  id: string;
  text: string;
  placeholder?: string;
  height: number;
  onChange: (text: string) => void;
  onFocus?: () => void;
  onBlur?: () => void;
  onSubmit?: () => void;
}

export class MiuixInputAreaNode extends MiuixSceneNode {
  private readonly props: MiuixInputAreaProps;

  constructor(props: MiuixInputAreaProps) {
    super();
    this.props = props;
    this.preferredHeight = props.height;
  }

  paint(env: MiuixCanvasEnv): void {
  }

  collectInputs(out: MiuixInputSpec[]): void {
    const spec: MiuixInputSpec = {
      id: this.props.id,
      x: this.x,
      y: this.y,
      width: this.width,
      height: this.height,
      text: this.props.text,
      placeholder: this.props.placeholder ?? '',
      onChange: this.props.onChange,
      onFocus: this.props.onFocus ?? noopInput,
      onBlur: this.props.onBlur ?? noopInput,
      onSubmit: this.props.onSubmit ?? noopInput
    };
    out.push(spec);
  }
}

function noopInput(): void {
}

export function MiuixInputArea(props: MiuixInputAreaProps): MiuixSceneNode {
  return new MiuixInputAreaNode(props);
}
