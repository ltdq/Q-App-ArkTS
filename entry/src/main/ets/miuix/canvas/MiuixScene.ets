import { MiuixCanvasEnv, MiuixSceneNode } from './MiuixCanvasCore';

// 第一层声明式脚手架：MiuixScaffold 保留 topBar/content/overlay 槽位；
// 具体组件的布局/节点树在后续阶段接入，这里先让整个自绘场景有统一宿主。
export class MiuixPaintNode extends MiuixSceneNode {
  private painter: (env: MiuixCanvasEnv) => void;

  constructor(painter: (env: MiuixCanvasEnv) => void) {
    super();
    this.painter = painter;
  }

  paint(env: MiuixCanvasEnv): void {
    this.painter(env);
  }
}

export function MiuixPaint(painter: (env: MiuixCanvasEnv) => void): MiuixSceneNode {
  return new MiuixPaintNode(painter);
}

export interface MiuixScaffoldProps {
  background: string;
  topBar?: MiuixSceneNode;
  content: MiuixSceneNode;
  overlay?: MiuixSceneNode;
}

export class MiuixScaffoldNode extends MiuixSceneNode {
  private props: MiuixScaffoldProps;

  constructor(props: MiuixScaffoldProps) {
    super();
    this.props = props;
  }

  paint(env: MiuixCanvasEnv): void {
    env.ctx.save();
    env.ctx.fillStyle = this.props.background;
    env.ctx.fillRect(0, 0, env.viewport.width, env.viewport.height);
    env.ctx.restore();
    if (this.props.topBar !== undefined) {
      this.props.topBar.paint(env);
    }
    this.props.content.paint(env);
    if (this.props.overlay !== undefined) {
      this.props.overlay.paint(env);
    }
  }
}

export function MiuixScaffold(props: MiuixScaffoldProps): MiuixSceneNode {
  return new MiuixScaffoldNode(props);
}
