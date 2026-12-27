import { MiuixCanvasColorScheme } from './MiuixCanvasColors';
import { MiuixRow, MiuixText } from './MiuixNodes';
import { MiuixIcon } from './MiuixComponents';
import { MiuixGlyph } from './MiuixGlyphs';
import { MiuixGlassBox } from './MiuixGlassBox';
import { MiuixGlassKind } from './MiuixGlassMaterial';
import { MiuixGlassShadowKind } from './MiuixGlassShadow';
import { MiuixGlass, MiuixShape, MiuixTypography } from '../MiuixTokens';
import { MiuixSceneNode } from './MiuixCanvasCore';

export interface MiuixGlassIconButtonProps {
  colors: MiuixCanvasColorScheme;
  glyph: MiuixGlyph;
  size?: number;
  iconSize?: number;
  onTap?: (() => void) | null;
  // 需要调用方给出稳定的底层内容修订键；位置/视口/深浅色已经由 GlassBox 自己纳入缓存。
  cacheKey?: string;
  debugLog?: boolean;
}

// 上游 GlassIconButton 的圆形玻璃按钮：puredThin 材质 + bloom 边缘光 + Regular 投影。
export function MiuixGlassIconButton(props: MiuixGlassIconButtonProps): MiuixSceneNode {
  const size = props.size ?? 44;
  const iconSize = props.iconSize ?? 24;
  const inset = Math.max(0, (size - iconSize) / 2);
  const content = MiuixRow({
    width: size,
    height: size,
    alignItems: 1,
    gap: 0,
    paddingLeft: inset,
    paddingRight: inset,
    onTap: props.onTap ?? null,
    children: [
      MiuixIcon({
        glyph: props.glyph,
        size: iconSize,
        color: props.colors.onSurface
      })
    ]
  });
  return MiuixGlassBox({
    colors: props.colors,
    content: content,
    width: size,
    height: size,
    cornerRadius: size / 2,
    fill: props.colors.barFill,
    blur: MiuixGlass.materialBlurPuredThin,
    material: MiuixGlassKind.PuredThin,
    shadow: MiuixGlassShadowKind.Regular,
    cacheKey: props.cacheKey,
    debugLog: props.debugLog
  });
}

export interface MiuixGlassSegmentedTabsProps {
  colors: MiuixCanvasColorScheme;
  tabs: string[];
  selected: number;
  onSelect: (index: number) => void;
  height?: number;
  cacheKey?: string;
  debugLog?: boolean;
}

// 上游 GlassSegmentedTabRow 的静态版本：puredThin 玻璃轨道 + 内嵌 pill 指示器 + bloom 边缘光 + Float 投影。
// 选中指示器是前景内容，不进入玻璃缓存；切换标签只重绘画前景，不重建玻璃底。
export function MiuixGlassSegmentedTabs(props: MiuixGlassSegmentedTabsProps): MiuixSceneNode {
  const height = props.height ?? 40;
  const trackPadding = 3;
  const innerHeight = Math.max(0, height - trackPadding * 2);
  const tabNodes: MiuixSceneNode[] = [];
  for (let i = 0; i < props.tabs.length; i++) {
    const index = i;
    const selected = i === props.selected;
    tabNodes.push(MiuixRow({
      height: innerHeight,
      flexGrow: 1,
      alignItems: 1,
      gap: 0,
      // 上游 GlassSegmentedTabRow 指示器为半透明黑/白 tint；透出玻璃底。
      backgroundColor: selected ? props.colors.press : undefined,
      cornerRadius: MiuixShape.pill,
      clip: true,
      onTap: (): void => {
        props.onSelect(index);
      },
      children: [
        MiuixText({
          text: props.tabs[i],
          fontSize: MiuixTypography.body1.size,
          fontWeight: 500,
          color: props.colors.onSurface,
          lineHeight: 22,
          maxLines: 1,
          textAlign: 1,
          flexGrow: 1
        })
      ]
    }));
  }
  const content = MiuixRow({
    height: height,
    alignItems: 1,
    gap: 8,
    paddingLeft: trackPadding,
    paddingRight: trackPadding,
    children: tabNodes
  });
  return MiuixGlassBox({
    colors: props.colors,
    content: content,
    height: height,
    cornerRadius: height / 2,
    fill: props.colors.segmentedTrackFill,
    blur: MiuixGlass.materialBlurPuredThin,
    material: MiuixGlassKind.PuredThin,
    shadow: MiuixGlassShadowKind.Float,
    cacheKey: props.cacheKey,
    debugLog: props.debugLog
  });
}
