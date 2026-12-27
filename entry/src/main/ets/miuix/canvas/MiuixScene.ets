import {
  MiuixCanvasEnv,
  MiuixInputSpec,
  MiuixLayoutEnv,
  MiuixPointerSession,
  MiuixSceneNode
} from './MiuixCanvasCore';

// 通用自定义绘制节点：给需要暂时手绘的局部（图标、特殊装饰）使用。
export class MiuixPaintNode extends MiuixSceneNode {
  private painter: (env: MiuixCanvasEnv) => void;

  constructor(painter: (env: MiuixCanvasEnv) => void) {
    super();
    this.painter = painter;
  }

  paint(env: MiuixCanvasEnv): void {
    this.painter(env);
  }

  isDirectSafe(env: MiuixCanvasEnv): boolean {
    return false;
  }
}

export function MiuixPaint(painter: (env: MiuixCanvasEnv) => void): MiuixSceneNode {
  return new MiuixPaintNode(painter);
}

// MiuixScaffold：与 upstream Miuix 的 Scaffold 槽位对应，由自绘引擎负责布局/命中。
export interface MiuixScaffoldProps {
  background: string;
  topBar?: MiuixSceneNode;
  content: MiuixSceneNode;
  // 非模态底部 chrome（导航栏/工具栏）；节点自行定位，本槽位只负责布局/绘制/命中优先级。
  bottomBar?: MiuixSceneNode;
  overlay?: MiuixSceneNode;
}

export class MiuixScaffoldNode extends MiuixSceneNode {
  private background: string;
  private topBar: MiuixSceneNode | undefined;
  private content: MiuixSceneNode;
  private overlay: MiuixSceneNode | undefined;
  private bottomBar: MiuixSceneNode | undefined;
  private topBarHeight: number = 0;

  constructor(props: MiuixScaffoldProps) {
    super();
    this.background = props.background;
    this.topBar = props.topBar;
    this.content = props.content;
    this.overlay = props.overlay;
    this.bottomBar = props.bottomBar;
  }

  layout(env: MiuixLayoutEnv, x: number, y: number, maxWidth: number): number {
    this.x = 0;
    this.y = 0;
    this.width = env.viewport.width;
    this.height = env.viewport.height;
    this.topBarHeight = 0;
    if (this.topBar !== undefined) {
      this.topBarHeight = this.topBar.layout(env, 0, 0, this.width);
    }
    this.content.layout(env, 0, this.topBarHeight, this.width);
    if (this.bottomBar !== undefined) {
      this.bottomBar.layout(env, 0, 0, this.width);
    }
    if (this.overlay !== undefined) {
      this.overlay.layout(env, 0, 0, this.width);
    }
    return this.height;
  }

  pressTargetAt(px: number, py: number): MiuixSceneNode | null {
    if (this.overlay !== undefined) {
      return this.overlay.pressTargetAt(px, py);
    }
    if (this.bottomBar !== undefined && this.bottomBar.contains(px, py)) {
      // bottomBar 覆盖区域内不向底层 content 传递长按/点击。
      return this.bottomBar.pressTargetAt(px, py);
    }
    const contentTarget = this.content.pressTargetAt(px, py);
    if (contentTarget !== null) {
      return contentTarget;
    }
    if (this.topBar !== undefined) {
      return this.topBar.pressTargetAt(px, py);
    }
    return null;
  }

  beginPointer(px: number, py: number): MiuixPointerSession | null {
    // 打开 overlay 时它是模态层：即使 overlay 不捕获拖动，也不能把会话漏给底层页面。
    if (this.overlay !== undefined) {
      return this.overlay.beginPointer(px, py);
    }
    if (this.bottomBar !== undefined && this.bottomBar.contains(px, py)) {
      // bottomBar 覆盖区域内不允许启动底层滚动/拖动；点击仍在 Up 时走 tapAt。
      return this.bottomBar.beginPointer(px, py);
    }
    if (this.content.contains(px, py)) {
      const contentSession = this.content.beginPointer(px, py);
      if (contentSession !== null) {
        return contentSession;
      }
    }
    if (this.topBar !== undefined && this.topBar.contains(px, py)) {
      return this.topBar.beginPointer(px, py);
    }
    return null;
  }

  collectInputs(out: MiuixInputSpec[]): void {
    // overlay 是模态层：打开时只让 overlay 内登记的输入框生成原生覆盖层，避免底层输入框继续占位/抢焦点。
    if (this.overlay !== undefined) {
      this.overlay.collectInputs(out);
      return;
    }
    if (this.bottomBar !== undefined) {
      this.bottomBar.collectInputs(out);
    }
    this.content.collectInputs(out);
    if (this.topBar !== undefined) {
      this.topBar.collectInputs(out);
    }
  }

  isDirectSafe(env: MiuixCanvasEnv): boolean {
    if (this.overlay !== undefined && !this.overlay.isDirectSafe(env)) {
      return false;
    }
    if (!this.content.isDirectSafe(env)) {
      return false;
    }
    if (this.bottomBar !== undefined && !this.bottomBar.isDirectSafe(env)) {
      return false;
    }
    if (this.topBar !== undefined && !this.topBar.isDirectSafe(env)) {
      return false;
    }
    return true;
  }

  paint(env: MiuixCanvasEnv): void {
    env.ctx.save();
    env.ctx.fillStyle = this.background;
    env.ctx.fillRect(0, 0, env.viewport.width, env.viewport.height);
    env.ctx.restore();
    if (this.topBar !== undefined) {
      this.topBar.paint(env);
    }
    this.content.paint(env);
    if (this.bottomBar !== undefined) {
      this.bottomBar.paint(env);
    }
    if (this.overlay !== undefined) {
      this.overlay.paint(env);
    }
  }

  hitTest(px: number, py: number): MiuixSceneNode | null {
    if (this.overlay !== undefined) {
      const overlayHit = this.overlay.hitTest(px, py);
      if (overlayHit !== null) {
        return overlayHit;
      }
    }
    const contentHit = this.content.hitTest(px, py);
    if (contentHit !== null) {
      return contentHit;
    }
    if (this.topBar !== undefined) {
      return this.topBar.hitTest(px, py);
    }
    return null;
  }

  tapAt(px: number, py: number): boolean {
    if (this.overlay !== undefined && this.overlay.tapAt(px, py)) {
      return true;
    }
    if (this.bottomBar !== undefined && this.bottomBar.contains(px, py)) {
      this.bottomBar.tapAt(px, py);
      return true;
    }
    if (this.content.tapAt(px, py)) {
      return true;
    }
    if (this.topBar !== undefined && this.topBar.tapAt(px, py)) {
      return true;
    }
    return false;
  }
}

export function MiuixScaffold(props: MiuixScaffoldProps): MiuixSceneNode {
  return new MiuixScaffoldNode(props);
}
