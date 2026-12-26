import { MiuixColors, MiuixSizes, MiuixTypography } from '../miuix/MiuixTokens';
import { MiuixIconButton } from '../miuix/MiuixBasic';
import { MiuixIconName } from '../miuix/MiuixIcons';
import { Study } from '../model/Models';

// 学习操作：上一题 / 查看讲解↔收起讲解 / 下一题。
// compact=true 用于手机操作胶囊（文字按钮拉伸占满剩余宽度）；否则用于平板右下浮动工具栏。
@Component
export struct LessonActions {
  @Prop study: Study | null = null;
  @Prop compact: boolean = true;
  @Prop active: boolean = true;
  onPrev: () => void = () => {
  };
  onToggleExplain: () => void = () => {
  };
  onNext: () => void = () => {
  };

  private canPrev(): boolean {
    return this.active && this.study !== null && this.study.position > 0;
  }

  private canNext(): boolean {
    return this.active && this.study !== null && this.study.bank.size > 1;
  }

  private canToggle(): boolean {
    return this.active && this.study !== null;
  }

  private isRevealed(): boolean {
    return this.study !== null && this.study.answer !== null;
  }

  private toggleLabel(): string {
    return this.isRevealed() ? '收起讲解' : '查看讲解';
  }

  private nextLabel(): string {
    if (this.study !== null && this.canNext() && this.study.position === this.study.items.length - 1) {
      return '从头浏览';
    }
    return '下一题';
  }

  private tone(enabled: boolean): ResourceColor {
    return enabled ? MiuixColors.onSurface : MiuixColors.disabledOnSurface;
  }

  @Builder
  items() {
    MiuixIconButton({
      icon: MiuixIconName.ChevronLeft,
      label: '上一题',
      buttonSize: 44,
      iconSize: 23,
      glass: false,
      isEnabled: this.canPrev(),
      color: this.tone(this.canPrev()),
      nodeId: 'lessonPrev',
      onTap: () => {
        this.onPrev();
      }
    })
    Row() {
      Text(this.toggleLabel())
        .fontSize(this.compact ? MiuixTypography.body1.size : MiuixTypography.button.size)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.tone(this.canToggle()))
        .maxLines(1)
    }
    .layoutWeight(this.compact ? 1 : 0)
    .height(44)
    .padding({
      left: this.compact ? 0 : MiuixSizes.baseButtonInsideHorizontal,
      right: this.compact ? 0 : MiuixSizes.baseButtonInsideHorizontal
    })
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      if (this.canToggle()) {
        this.onToggleExplain();
      }
    })
    .enabled(this.canToggle())
    .accessibilityText(this.toggleLabel())
    .accessibilityDescription(this.toggleLabel())
    .id('lessonToggleExplain')
    MiuixIconButton({
      icon: MiuixIconName.ChevronRight,
      label: this.nextLabel(),
      buttonSize: 44,
      iconSize: 23,
      glass: false,
      isEnabled: this.canNext(),
      color: this.tone(this.canNext()),
      nodeId: 'lessonNext',
      onTap: () => {
        this.onNext();
      }
    })
  }

  build() {
    if (this.compact) {
      Row() {
        this.items()
      }
      .width('100%')
      .height('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: 2, right: 2 })
    } else {
      Row({ space: 2 }) {
        this.items()
      }
      .alignItems(VerticalAlign.Center)
      .padding({ left: 4, right: 4 })
    }
  }
}
