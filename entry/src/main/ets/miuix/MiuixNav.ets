import { curves } from '@kit.ArkUI';
import { MiuixNavTokens } from './MiuixTokens';

// 原生 MiuixNav 转场（对齐上游 miuix-nav 的 MiuixDefault 语义，参数来自 canonical token `MiuixNavTokens`）：
// - Push：新页整宽从尾侧滑入（Top 层）；被覆盖页向相反方向视差 1/4 宽，alpha = 1 - 0.1 * coveredProgress。
// - Pop：当前页整宽向尾侧滑出；上一页从尾侧反向 1/4 宽处视差回到原位并恢复 alpha。
// 上游的连续栈 / 预测性返回运行时未逐行移植；本实现只对齐这组运动语义与弹簧参数。
export enum MiuixNavDirection {
  Push,
  Pop
}

export const MIUIX_NAV_DURATION: number = MiuixNavTokens.programmaticDuration;

export function miuixNavCurve(): ICurve {
  return curves.springMotion(MiuixNavTokens.springResponse, MiuixNavTokens.springDamping);
}

function navProgress(value: number): number {
  return value < 0 ? 0 : (value > 1 ? 1 : value);
}

export class MiuixNavDefault {
  // Top 层（进入的新页 / 退出的当前页）横向位移（vp）。
  static topX(width: number, progress: number, direction: MiuixNavDirection): number {
    const p = navProgress(progress);
    const travel = width * MiuixNavTokens.enterWidthRatio;
    return direction === MiuixNavDirection.Push ? travel * (1 - p) : travel * p;
  }

  // Covered 层（退场的旧页 / 入场的上一页）横向位移（vp）。
  static coveredX(width: number, progress: number, direction: MiuixNavDirection): number {
    const p = navProgress(progress);
    const shift = width * MiuixNavTokens.coveredParallaxRatio;
    return direction === MiuixNavDirection.Push ? -shift * p : -shift * (1 - p);
  }

  static coveredOpacity(progress: number, direction: MiuixNavDirection): number {
    const p = navProgress(progress);
    const falloff = MiuixNavTokens.coveredAlphaFalloff;
    return direction === MiuixNavDirection.Push ? 1 - falloff * p : 1 - falloff * (1 - p);
  }
}
