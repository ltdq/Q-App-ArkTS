import { MiuixCanvasEnv, MiuixDrawingContext, MiuixSceneNode } from './MiuixCanvasCore';
import { MiuixCanvasColorScheme } from './MiuixCanvasColors';
import {
  MiuixColumn,
  MiuixDraw,
  MiuixInputArea,
  MiuixRow,
  MiuixStack,
  MiuixText
} from './MiuixNodes';
import { MiuixGlyph, drawMiuixGlyph } from './MiuixGlyphs';
import {
  MiuixGlass,
  MiuixShape,
  MiuixSpacing,
  MiuixTypography
} from '../MiuixTokens';

export enum MiuixButtonRole {
  Neutral,
  Primary,
  Destructive
}

export interface MiuixSurfaceProps {
  colors: MiuixCanvasColorScheme;
  children: MiuixSceneNode[];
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
  width?: number;
  height?: number;
  flexGrow?: number;
  onTap?: (() => void) | null;
  onLongPress?: ((px: number, py: number) => void) | null;
}

// 通用 Surface：默认消费 Miuix cardFill / card 圆角 / glassStroke 细边，可按场景覆盖。
export function MiuixSurface(props: MiuixSurfaceProps): MiuixSceneNode {
  return MiuixColumn({
    children: props.children,
    paddingTop: props.paddingTop ?? 0,
    paddingRight: props.paddingRight ?? 0,
    paddingBottom: props.paddingBottom ?? 0,
    paddingLeft: props.paddingLeft ?? 0,
    gap: props.gap ?? 0,
    backgroundColor: props.backgroundColor ?? props.colors.cardFill,
    cornerRadius: props.cornerRadius ?? MiuixShape.card,
    borderColor: props.borderColor ?? props.colors.glassStroke,
    borderWidth: props.borderWidth ?? MiuixGlass.strokeWidth,
    clip: props.clip ?? true,
    width: props.width ?? 0,
    height: props.height ?? 0,
    flexGrow: props.flexGrow ?? 0,
    onTap: props.onTap ?? null,
    onLongPress: props.onLongPress ?? null
  });
}

export interface MiuixCardProps {
  colors: MiuixCanvasColorScheme;
  children: MiuixSceneNode[];
  paddingTop?: number;
  paddingRight?: number;
  paddingBottom?: number;
  paddingLeft?: number;
  gap?: number;
  radius?: number;
  backgroundColor?: string;
  borderColor?: string;
  borderWidth?: number;
  clip?: boolean;
  width?: number;
  height?: number;
  flexGrow?: number;
  onTap?: (() => void) | null;
  onLongPress?: ((px: number, py: number) => void) | null;
}

// Miuix 玻璃卡片：默认使用 cardFill、card 圆角、glassStroke 描边与卡片内边距。
export function MiuixCard(props: MiuixCardProps): MiuixSceneNode {
  return MiuixSurface({
    colors: props.colors,
    children: props.children,
    paddingTop: props.paddingTop ?? MiuixSpacing.cardPaddingTop,
    paddingRight: props.paddingRight ?? MiuixSpacing.cardPaddingHorizontal,
    paddingBottom: props.paddingBottom ?? MiuixSpacing.cardPaddingBottom,
    paddingLeft: props.paddingLeft ?? MiuixSpacing.cardPaddingHorizontal,
    gap: props.gap ?? 0,
    backgroundColor: props.backgroundColor ?? props.colors.cardFill,
    cornerRadius: props.radius ?? MiuixShape.card,
    borderColor: props.borderColor ?? props.colors.glassStroke,
    borderWidth: props.borderWidth ?? MiuixGlass.strokeWidth,
    clip: props.clip ?? true,
    width: props.width ?? 0,
    height: props.height ?? 0,
    flexGrow: props.flexGrow ?? 0,
    onTap: props.onTap ?? null,
    onLongPress: props.onLongPress ?? null
  });
}

export interface MiuixIconProps {
  glyph: MiuixGlyph;
  size?: number;
  color?: string;
}

// 非交互图标；颜色缺省时取当前主题 onSurface。
export function MiuixIcon(props: MiuixIconProps): MiuixSceneNode {
  const size = props.size ?? 24;
  const glyph = props.glyph;
  const explicitColor = props.color;
  return MiuixDraw({
    width: size,
    height: size,
    painter: (env: MiuixCanvasEnv, node): void => {
      const color = explicitColor !== undefined ? explicitColor : env.colors.onSurface;
      drawMiuixGlyph(env.ctx, glyph, node.x + node.width / 2, node.y + node.height / 2, size, color);
    }
  });
}

export interface MiuixIconButtonProps {
  glyph: MiuixGlyph;
  buttonSize?: number;
  iconSize?: number;
  color?: string;
  backgroundColor?: string;
  borderColor?: string;
  borderWidth?: number;
  onTap?: (() => void) | null;
}

// 圆形图标按钮：可带玻璃底/描边（如关闭按钮），也可仅图标（如顶栏）。
export function MiuixIconButton(props: MiuixIconButtonProps): MiuixSceneNode {
  const buttonSize = props.buttonSize ?? 44;
  const iconSize = props.iconSize ?? 24;
  const bg = props.backgroundColor;
  const border = props.borderColor;
  const borderWidth = props.borderWidth ?? 0;
  return MiuixDraw({
    width: buttonSize,
    height: buttonSize,
    onTap: props.onTap ?? null,
    painter: (env: MiuixCanvasEnv, node): void => {
      const ctx = env.ctx;
      const cx = node.x + node.width / 2;
      const cy = node.y + node.height / 2;
      if (bg !== undefined) {
        ctx.save();
        ctx.beginPath();
        ctx.arc(cx, cy, Math.min(node.width, node.height) / 2, 0, Math.PI * 2, false);
        ctx.fillStyle = bg;
        ctx.fill();
        if (border !== undefined && borderWidth > 0) {
          ctx.strokeStyle = border;
          ctx.lineWidth = borderWidth;
          ctx.stroke();
        }
        ctx.restore();
      }
      const color = props.color !== undefined ? props.color : env.colors.onSurface;
      drawMiuixGlyph(ctx, props.glyph, cx, cy, iconSize, color);
    }
  });
}

export interface MiuixDividerProps {
  color?: string;
  thickness?: number;
}

export function MiuixDivider(props: MiuixDividerProps): MiuixSceneNode {
  const thickness = props.thickness ?? 1;
  const explicitColor = props.color;
  return MiuixDraw({
    width: 0,
    height: thickness,
    painter: (env: MiuixCanvasEnv, node): void => {
      const ctx = env.ctx;
      ctx.save();
      ctx.strokeStyle = explicitColor !== undefined ? explicitColor : env.colors.dividerLine;
      ctx.lineWidth = thickness;
      ctx.beginPath();
      ctx.moveTo(node.x, node.y + thickness / 2);
      ctx.lineTo(node.x + node.width, node.y + thickness / 2);
      ctx.stroke();
      ctx.restore();
    }
  });
}

export interface MiuixRadioButtonProps {
  selected: boolean;
  size?: number;
  onTap?: (() => void) | null;
}

export function MiuixRadioButton(props: MiuixRadioButtonProps): MiuixSceneNode {
  const size = props.size ?? 28;
  const selected = props.selected;
  return MiuixDraw({
    width: size,
    height: size,
    onTap: props.onTap ?? null,
    painter: (env: MiuixCanvasEnv, node): void => {
      const ctx = env.ctx;
      const cx = node.x + node.width / 2;
      const cy = node.y + node.height / 2;
      const outer = size * 0.32;
      ctx.save();
      ctx.beginPath();
      ctx.arc(cx, cy, outer, 0, Math.PI * 2, false);
      ctx.strokeStyle = selected ? env.colors.primary : env.colors.onSurfaceVariantSummary;
      ctx.lineWidth = 2;
      ctx.stroke();
      if (selected) {
        ctx.beginPath();
        ctx.arc(cx, cy, outer * 0.45, 0, Math.PI * 2, false);
        ctx.fillStyle = env.colors.primary;
        ctx.fill();
      }
      ctx.restore();
    }
  });
}

export interface MiuixCheckboxProps {
  checked: boolean;
  size?: number;
  onTap?: (() => void) | null;
}

export function MiuixCheckbox(props: MiuixCheckboxProps): MiuixSceneNode {
  const size = props.size ?? 24;
  const checked = props.checked;
  return MiuixDraw({
    width: size,
    height: size,
    onTap: props.onTap ?? null,
    painter: (env: MiuixCanvasEnv, node): void => {
      const ctx = env.ctx;
      const cx = node.x + node.width / 2;
      const cy = node.y + node.height / 2;
      const half = size * 0.32;
      ctx.save();
      ctx.beginPath();
      roundRect(ctx, cx - half, cy - half, half * 2, half * 2, size * 0.16);
      if (checked) {
        ctx.fillStyle = env.colors.primary;
        ctx.fill();
      } else {
        ctx.strokeStyle = env.colors.onSurfaceVariantSummary;
        ctx.lineWidth = 2;
        ctx.stroke();
      }
      ctx.restore();
      if (checked) {
        drawMiuixGlyph(ctx, MiuixGlyph.Check, cx, cy, size * 0.62, env.colors.onPrimary);
      }
    }
  });
}

function roundRect(ctx: MiuixDrawingContext, x: number, y: number, w: number, h: number, r: number): void {
  const rr = Math.max(0, Math.min(r, Math.min(w, h) / 2));
  ctx.beginPath();
  ctx.moveTo(x + rr, y);
  ctx.lineTo(x + w - rr, y);
  ctx.arcTo(x + w, y, x + w, y + rr, rr);
  ctx.lineTo(x + w, y + h - rr);
  ctx.arcTo(x + w, y + h, x + w - rr, y + h, rr);
  ctx.lineTo(x + rr, y + h);
  ctx.arcTo(x, y + h, x, y + h - rr, rr);
  ctx.lineTo(x, y + rr);
  ctx.arcTo(x, y, x + rr, y, rr);
  ctx.closePath();
}


function buttonBackground(colors: MiuixCanvasColorScheme, role: MiuixButtonRole, enabled: boolean): string {
  if (!enabled) {
    return role === MiuixButtonRole.Primary || role === MiuixButtonRole.Destructive
      ? colors.disabledPrimaryButton : colors.surfaceContainerHigh;
  }
  if (role === MiuixButtonRole.Primary) {
    return colors.primary;
  }
  if (role === MiuixButtonRole.Destructive) {
    return colors.error;
  }
  return colors.surfaceContainerHigh;
}

function buttonForeground(colors: MiuixCanvasColorScheme, role: MiuixButtonRole, enabled: boolean): string {
  if (!enabled) {
    return role === MiuixButtonRole.Primary || role === MiuixButtonRole.Destructive
      ? colors.disabledOnPrimaryButton : colors.disabledOnSurface;
  }
  if (role === MiuixButtonRole.Primary) {
    return colors.onPrimary;
  }
  if (role === MiuixButtonRole.Destructive) {
    return colors.onError;
  }
  return colors.onSurface;
}

export interface MiuixButtonProps {
  colors: MiuixCanvasColorScheme;
  label: string;
  role?: MiuixButtonRole;
  enabled?: boolean;
  height?: number;
  width?: number;
  flexGrow?: number;
  paddingLeft?: number;
  paddingRight?: number;
  onTap?: (() => void) | null;
}

export function MiuixButton(props: MiuixButtonProps): MiuixSceneNode {
  const enabled = props.enabled ?? true;
  const role = props.role ?? MiuixButtonRole.Neutral;
  return MiuixRow({
    height: props.height ?? 44,
    width: props.width ?? 0,
    flexGrow: props.flexGrow ?? 0,
    alignItems: 1,
    paddingLeft: props.paddingLeft ?? 18,
    paddingRight: props.paddingRight ?? 18,
    gap: 0,
    backgroundColor: buttonBackground(props.colors, role, enabled),
    cornerRadius: MiuixShape.button,
    clip: true,
    onTap: enabled ? (props.onTap ?? null) : null,
    children: [
      MiuixText({
        text: props.label,
        fontSize: MiuixTypography.body1.size,
        fontWeight: 500,
        color: buttonForeground(props.colors, role, enabled),
        lineHeight: 22.4,
        maxLines: 1,
        flexGrow: 1,
        textAlign: 1
      })
    ]
  });
}

export interface MiuixTextButtonProps {
  colors: MiuixCanvasColorScheme;
  label: string;
  enabled?: boolean;
  height?: number;
  width?: number;
  flexGrow?: number;
  onTap?: (() => void) | null;
}

export function MiuixTextButton(props: MiuixTextButtonProps): MiuixSceneNode {
  const enabled = props.enabled ?? true;
  return MiuixRow({
    height: props.height ?? 40,
    width: props.width ?? 0,
    flexGrow: props.flexGrow ?? 0,
    alignItems: 1,
    paddingLeft: 12,
    paddingRight: 12,
    gap: 0,
    onTap: enabled ? (props.onTap ?? null) : null,
    children: [
      MiuixText({
        text: props.label,
        fontSize: MiuixTypography.body1.size,
        fontWeight: 500,
        color: enabled ? props.colors.primary : props.colors.disabledOnSurface,
        lineHeight: 22.4,
        maxLines: 1,
        flexGrow: 1,
        textAlign: 1
      })
    ]
  });
}

export interface MiuixSearchFieldProps {
  colors: MiuixCanvasColorScheme;
  id: string;
  value: string;
  placeholder: string;
  focused: boolean;
  onChange: (text: string) => void;
  onFocus: () => void;
  onBlur: () => void;
  onSubmit?: (() => void) | null;
  height?: number;
  cornerRadius?: number;
}

// 自绘搜索框 + 透明原生 TextInput 桥：视觉与文本都由自绘节点呈现，IME 由宿主代持。
export function MiuixSearchField(props: MiuixSearchFieldProps): MiuixSceneNode {
  const height = props.height ?? 44;
  const iconColor = props.colors.onSurfaceVariantSummary;
  return MiuixStack({
    height: height,
    backgroundColor: props.colors.searchFieldFill,
    cornerRadius: props.cornerRadius ?? MiuixShape.textField,
    borderColor: props.focused ? props.colors.primary : undefined,
    borderWidth: props.focused ? 1.5 : 0,
    clip: true,
    children: [
      MiuixRow({
        height: height,
        alignItems: 1,
        paddingLeft: 12,
        paddingRight: 12,
        gap: 8,
        children: [
          MiuixIcon({ glyph: MiuixGlyph.Search, size: 24, color: iconColor }),
          MiuixText({
            text: props.value.length > 0 ? props.value : props.placeholder,
            fontSize: MiuixTypography.body1.size,
            fontWeight: 400,
            color: props.value.length > 0 ? props.colors.onSurface : props.colors.onSurfaceVariantSummary,
            lineHeight: 22,
            maxLines: 1,
            flexGrow: 1
          })
        ]
      }),
      MiuixInputArea({
        id: props.id,
        text: props.value,
        placeholder: props.placeholder,
        height: height,
        onChange: props.onChange,
        onFocus: props.onFocus,
        onBlur: props.onBlur,
        onSubmit: props.onSubmit ?? undefined
      })
    ]
  });
}

export interface MiuixTextFieldProps {
  colors: MiuixCanvasColorScheme;
  id: string;
  value: string;
  placeholder: string;
  focused: boolean;
  onChange: (text: string) => void;
  onFocus: () => void;
  onBlur: () => void;
  onSubmit?: (() => void) | null;
  height?: number;
  cornerRadius?: number;
}

// 自绘单行输入框（无前导图标）：与 SearchField 共用透明原生 TextInput 桥与聚焦描边。
export function MiuixTextField(props: MiuixTextFieldProps): MiuixSceneNode {
  const height = props.height ?? 50;
  return MiuixStack({
    height: height,
    backgroundColor: props.colors.searchFieldFill,
    cornerRadius: props.cornerRadius ?? MiuixShape.textField,
    borderColor: props.focused ? props.colors.primary : undefined,
    borderWidth: props.focused ? 1.5 : 0,
    clip: true,
    children: [
      MiuixRow({
        height: height,
        alignItems: 1,
        paddingLeft: MiuixSpacing.cardInsideCompactHorizontal,
        paddingRight: MiuixSpacing.cardInsideCompactHorizontal,
        gap: 0,
        children: [
          MiuixText({
            text: props.value.length > 0 ? props.value : props.placeholder,
            fontSize: MiuixTypography.body1.size,
            fontWeight: 400,
            color: props.value.length > 0 ? props.colors.onSurface : props.colors.onSurfaceVariantSummary,
            lineHeight: 22,
            maxLines: 1,
            flexGrow: 1
          })
        ]
      }),
      MiuixInputArea({
        id: props.id,
        text: props.value,
        placeholder: props.placeholder,
        height: height,
        onChange: props.onChange,
        onFocus: props.onFocus,
        onBlur: props.onBlur,
        onSubmit: props.onSubmit ?? undefined
      })
    ]
  });
}

export interface MiuixTopAppBarProps {
  colors: MiuixCanvasColorScheme;
  title: string;
  actions?: MiuixSceneNode[];
  leading?: MiuixSceneNode;
  height?: number;
}

// 基础顶栏：标题与右侧操作；页面级逻辑（滚动收起等）由上层组合。
export function MiuixTopAppBar(props: MiuixTopAppBarProps): MiuixSceneNode {
  const children: MiuixSceneNode[] = [];
  if (props.leading !== undefined) {
    children.push(props.leading);
  }
  children.push(MiuixText({
    text: props.title,
    fontSize: MiuixTypography.title3.size,
    fontWeight: 500,
    color: props.colors.onSurface,
    lineHeight: 28,
    maxLines: 1,
    flexGrow: 1
  }));
  if (props.actions !== undefined) {
    for (let i = 0; i < props.actions.length; i++) {
      children.push(props.actions[i]);
    }
  }
  return MiuixRow({
    height: props.height ?? 56,
    alignItems: 1,
    paddingLeft: MiuixSpacing.topBarHorizontal,
    paddingRight: MiuixSpacing.topBarHorizontal,
    gap: 0,
    children: children
  });
}

export interface MiuixSegmentedTabsProps {
  colors: MiuixCanvasColorScheme;
  tabs: string[];
  selected: number;
  onSelect: (index: number) => void;
  height?: number;
}

export function MiuixSegmentedTabs(props: MiuixSegmentedTabsProps): MiuixSceneNode {
  const height = props.height ?? 46;
  const tabNodes: MiuixSceneNode[] = [];
  for (let i = 0; i < props.tabs.length; i++) {
    const index = i;
    const selected = i === props.selected;
    tabNodes.push(MiuixRow({
      height: height - 4,
      flexGrow: 1,
      alignItems: 1,
      gap: 0,
      backgroundColor: selected ? props.colors.segmentedIndicatorFill : undefined,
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
          flexGrow: 1,
          textAlign: 1
        })
      ]
    }));
  }
  return MiuixRow({
    height: height,
    alignItems: 0,
    paddingTop: 2,
    paddingBottom: 2,
    paddingLeft: 2,
    paddingRight: 2,
    gap: 0,
    backgroundColor: props.colors.segmentedTrackFill,
    cornerRadius: MiuixShape.pill,
    borderColor: props.colors.glassStroke,
    borderWidth: MiuixGlass.strokeWidth,
    clip: true,
    children: tabNodes
  });
}
