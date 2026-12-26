import { curves } from '@kit.ArkUI';
import { MiuixColors, MiuixGlass, MiuixShadow, MiuixSpring } from './MiuixTokens';

export {
  MiuixAppTokens,
  MiuixColors,
  MiuixDelays,
  MiuixDurations,
  MiuixGlass,
  MiuixShape,
  MiuixSizes,
  MiuixSpacing,
  MiuixSprings,
  MiuixTypography
} from './MiuixTokens';

export const MIUIX_TRANSPARENT: Color = Color.Transparent;

// 生成器只输出颜色/字阶/圆角等 token；玻璃描边、按压高亮等由 MiuixGlass 的 alpha 派生成应用级颜色资源。
export function miuixCurve(spring: MiuixSpring): ICurve {
  return curves.springMotion(spring.response, spring.damping);
}

export function miuixShadowColor(shadow: MiuixShadow): string {
  return 'rgba(0, 0, 0, ' + shadow.alpha.toString() + ')';
}

export function miuixShadow(shadow: MiuixShadow): ShadowOptions {
  const options: ShadowOptions = {
    radius: shadow.radius,
    color: miuixShadowColor(shadow),
    offsetX: shadow.offsetX,
    offsetY: shadow.offsetY
  };
  return options;
}

export function miuixGlassStroke(): ResourceColor {
  return MiuixColors.glassStroke;
}

export function miuixGlassHighlight(): ResourceColor {
  return MiuixColors.glassHighlight;
}

export function miuixPressFill(): ResourceColor {
  return MiuixColors.press;
}

export function clampNumber(value: number, min: number, max: number): number {
  return Math.min(Math.max(value, min), max);
}

export function lerpNumber(from: number, to: number, fraction: number): number {
  return from + (to - from) * fraction;
}
