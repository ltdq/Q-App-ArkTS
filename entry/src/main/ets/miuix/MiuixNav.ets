import { curves } from '@kit.ArkUI';
import { MiuixSpring, MiuixSprings } from './MiuixTokens';

// 原生平行翻页 helper（对齐 Kotlin 参考实现，替换早先的覆盖式 MiuixDefault）：
// - 学习页切题：AnimatedContent 的 slideInHorizontally{ it * direction } togetherWith
//   slideOutHorizontally{ -it * direction }，新旧页同时整宽反向平行移动，无视差、无淡出；
//   弹簧 MiuixSprings.question (0.31, 0.95)。
// - 手机 学习↔题库：HorizontalPager 双页平行滚动，学习页 x=-W*q、题库页 x=W*(1-q)；
//   程序化/松手落位弹簧 MiuixSprings.page (0.24, 0.95)。
// - 共享元素飞行：MiuixSprings.shared (0.29, 0.94)。
export enum MiuixNavDirection {
  Push,
  Pop
}

export function miuixNavQuestionCurve(): ICurve {
  return curves.springMotion(MiuixSprings.question.response, MiuixSprings.question.damping);
}

export function miuixNavPageCurve(): ICurve {
  return curves.springMotion(MiuixSprings.page.response, MiuixSprings.page.damping);
}

export function miuixNavSharedCurve(): ICurve {
  return curves.springMotion(MiuixSprings.shared.response, MiuixSprings.shared.damping);
}

export function miuixNavCurve(spring: MiuixSpring): ICurve {
  return curves.springMotion(spring.response, spring.damping);
}

function navProgress(value: number): number {
  return value < 0 ? 0 : (value > 1 ? 1 : value);
}

export class MiuixNavParallel {
  // 进入页（新页）：Push（前进）从右侧 +W 回到 0；Pop（后退）从左侧 -W 回到 0。
  static incomingX(width: number, progress: number, direction: MiuixNavDirection): number {
    const p = navProgress(progress);
    return direction === MiuixNavDirection.Push ? width * (1 - p) : -width * (1 - p);
  }

  // 离开页（旧页）：Push 时从 0 整宽向左移到 -W；Pop 时从 0 整宽向右移到 +W。
  static outgoingX(width: number, progress: number, direction: MiuixNavDirection): number {
    const p = navProgress(progress);
    return direction === MiuixNavDirection.Push ? -width * p : width * p;
  }
}
