import {
  MiuixCanvasEnv,
  MiuixInputSpec,
  MiuixLayoutEnv,
  MiuixPointerSession,
  MiuixSceneNode
} from './MiuixCanvasCore';
import { MiuixCanvasColorScheme } from './MiuixCanvasColors';
import { MiuixColumn, MiuixRow, MiuixText } from './MiuixNodes';
import { MiuixIcon } from './MiuixComponents';
import { MiuixGlyph } from './MiuixGlyphs';
import { MiuixGlassBox } from './MiuixGlassBox';
import { MiuixGlassKind } from './MiuixGlassMaterial';
import { MiuixGlassShadowKind } from './MiuixGlassShadow';
import {
  MiuixAppTokens,
  MiuixGlass,
  MiuixShape,
  MiuixSizes,
  MiuixSpacing
} from '../MiuixTokens';

export interface MiuixNavItemSpec {
  label: string;
  glyph: MiuixGlyph;
}

export interface MiuixNavigationBarProps {
  colors: MiuixCanvasColorScheme;
  items: MiuixNavItemSpec[];
  selected: number;
  onSelect: (index: number) => void;
  width?: number;
  flexGrow?: number;
  cacheKey?: string;
  debugLog?: boolean;
}

// 底部导航胶囊：玻璃底 + 每项图标/标签；选中项有指示胶囊。
export function MiuixNavigationBar(props: MiuixNavigationBarProps): MiuixSceneNode {
  const items: MiuixSceneNode[] = [];
  for (let i = 0; i < props.items.length; i++) {
    const index = i;
    const item = props.items[i];
    const selected = i === props.selected;
    items.push(MiuixRow({
      height: 48,
      flexGrow: 1,
      alignItems: 1,
      gap: 0,
      // 上游 GlassNavigationBar 选中胶囊是半透明黑/白 tint，而不是不透明填充。
      backgroundColor: selected ? props.colors.press : undefined,
      cornerRadius: MiuixShape.pill,
      clip: true,
      onTap: (): void => {
        props.onSelect(index);
      },
      children: [
        MiuixColumn({
          flexGrow: 1,
          alignItems: 1,
          gap: 1,
          paddingTop: 4,
          paddingBottom: 4,
          children: [
            MiuixIcon({ glyph: item.glyph, size: MiuixSizes.navigationBarIcon, color: props.colors.onSurface }),
            MiuixText({
              text: item.label,
              fontSize: MiuixSizes.navigationBarLabel,
              fontWeight: selected ? 500 : 400,
              color: props.colors.onSurface,
              lineHeight: 14,
              maxLines: 1,
              textAlign: 1
            })
          ]
        })
      ]
    }));
  }
  const content = MiuixRow({
    height: MiuixAppTokens.phoneNavigationHeight,
    alignItems: 1,
    paddingLeft: 4,
    paddingRight: 4,
    gap: 0,
    children: items
  });
  return MiuixGlassBox({
    colors: props.colors,
    content: content,
    width: props.width,
    flexGrow: props.flexGrow,
    height: MiuixAppTokens.phoneNavigationHeight,
    cornerRadius: MiuixShape.navigationBar,
    fill: props.colors.barFill,
    borderColor: props.colors.glassStroke,
    borderWidth: MiuixGlass.strokeWidth,
    blur: MiuixGlass.materialBlurPuredThin,
    material: MiuixGlassKind.PuredThin,
    shadow: MiuixGlassShadowKind.Float,
    cacheKey: props.cacheKey,
    debugLog: props.debugLog
  });
}

export interface MiuixActionCapsuleProps {
  colors: MiuixCanvasColorScheme;
  content: MiuixSceneNode;
  width?: number;
  height?: number;
  cacheKey?: string;
  debugLog?: boolean;
}

// 底部操作胶囊：定宽玻璃胶囊，内容由调用方提供（手机端学习工具栏或加号）。
export function MiuixActionCapsule(props: MiuixActionCapsuleProps): MiuixSceneNode {
  return MiuixGlassBox({
    colors: props.colors,
    content: props.content,
    width: props.width ?? 56,
    height: props.height ?? MiuixAppTokens.phoneActionHeight,
    cornerRadius: MiuixShape.floatingToolbar,
    fill: props.colors.barFill,
    borderColor: props.colors.glassStroke,
    borderWidth: MiuixGlass.strokeWidth,
    blur: MiuixGlass.materialBlurPuredThin,
    material: MiuixGlassKind.PuredThin,
    shadow: MiuixGlassShadowKind.Regular,
    cacheKey: props.cacheKey,
    debugLog: props.debugLog
  });
}

export interface MiuixFloatingToolbarProps {
  colors: MiuixCanvasColorScheme;
  content: MiuixSceneNode;
  width?: number;
  height?: number;
  cacheKey?: string;
  debugLog?: boolean;
}

// 悬浮工具栏（平板右下等）：与操作胶囊同样的玻璃底，高度由内容决定或显式传入。
export function MiuixFloatingToolbar(props: MiuixFloatingToolbarProps): MiuixSceneNode {
  return MiuixGlassBox({
    colors: props.colors,
    content: props.content,
    width: props.width,
    height: props.height ?? MiuixAppTokens.phoneActionHeight,
    cornerRadius: MiuixShape.floatingToolbar,
    fill: props.colors.barFill,
    borderColor: props.colors.glassStroke,
    borderWidth: MiuixGlass.strokeWidth,
    blur: MiuixGlass.materialBlurPuredThin,
    material: MiuixGlassKind.PuredThin,
    shadow: MiuixGlassShadowKind.Regular,
    cacheKey: props.cacheKey,
    debugLog: props.debugLog
  });
}

export interface MiuixPhoneBarProps {
  colors: MiuixCanvasColorScheme;
  items: MiuixNavItemSpec[];
  selectedPage: number;
  onSelectPage: (index: number) => void;
  actionContent: MiuixSceneNode;
  actionWidth: number;
  bottomInset?: number;
  cacheKey?: string;
  debugLog?: boolean;
}

// 手机底栏：自身定位在视口底部并居中，左侧导航胶囊 + 右侧操作胶囊。
// 背景是手绘玻璃：其截图来自同一 Canvas 中已绘制的页面内容，因此只能用于自绘画布内的完整页面。
export class MiuixPhoneBarNode extends MiuixSceneNode {
  private props: MiuixPhoneBarProps;
  private bar: MiuixSceneNode;

  constructor(props: MiuixPhoneBarProps) {
    super();
    this.props = props;
    const nav = MiuixNavigationBar({
      colors: props.colors,
      items: props.items,
      selected: props.selectedPage,
      onSelect: props.onSelectPage,
      flexGrow: 1,
      cacheKey: props.cacheKey,
      debugLog: props.debugLog
    });
    const action = MiuixActionCapsule({
      colors: props.colors,
      content: props.actionContent,
      width: props.actionWidth,
      height: MiuixAppTokens.phoneActionHeight,
      cacheKey: props.cacheKey,
      debugLog: props.debugLog
    });
    this.bar = MiuixRow({
      gap: MiuixSpacing.cardGap,
      alignItems: 1,
      children: [nav, action]
    });
  }

  layout(env: MiuixLayoutEnv, x: number, y: number, maxWidth: number): number {
    const horizontal = MiuixAppTokens.phoneBarHorizontal;
    const barWidth = Math.min(Math.max(0, env.viewport.width - horizontal * 2), MiuixAppTokens.phoneBarMaxWidth);
    const barX = (env.viewport.width - barWidth) / 2;
    const barY = env.viewport.height - MiuixAppTokens.phoneNavigationHeight -
      MiuixAppTokens.phoneBarVertical - (this.props.bottomInset ?? 0);
    this.x = barX;
    this.y = barY;
    this.width = barWidth;
    const barHeight = this.bar.layout(env, barX, barY, barWidth);
    this.height = barHeight;
    return this.height;
  }

  paint(env: MiuixCanvasEnv): void {
    this.bar.paint(env);
  }

  isDirectSafe(env: MiuixCanvasEnv): boolean {
    return this.bar.isDirectSafe(env);
  }

  collectInputs(out: MiuixInputSpec[]): void {
    this.bar.collectInputs(out);
  }

  pressTargetAt(px: number, py: number): MiuixSceneNode | null {
    if (this.contains(px, py)) {
      return this.bar.pressTargetAt(px, py);
    }
    return null;
  }

  beginPointer(px: number, py: number): MiuixPointerSession | null {
    if (this.contains(px, py)) {
      return this.bar.beginPointer(px, py);
    }
    return null;
  }

  tapAt(px: number, py: number): boolean {
    if (!this.contains(px, py)) {
      return false;
    }
    return this.bar.tapAt(px, py);
  }
}

export function MiuixPhoneBar(props: MiuixPhoneBarProps): MiuixSceneNode {
  return new MiuixPhoneBarNode(props);
}
