import { MiuixAppTokens, MiuixColors, MiuixSpacing, MiuixTypography } from '../miuix/MiuixTokens';
import { MiuixRadio } from '../miuix/MiuixBasic';
import { MiuixIcon, MiuixIconName } from '../miuix/MiuixIcons';
import { Option } from '../model/Models';
import { RichTextView } from './RichText';

const OPTION_ROW_GAP: number = 16;
const OPTION_ROW_VERTICAL_PADDING: number = 12;

// 选项行：字母 + 富文本选项 + 单选圈/错误 X。未作答可点击；作答后正确项强调蓝、错选项错误红并显示 X，锁定不可改选。
@Component
export struct OptionRow {
  @Prop option: Option = new Option('', false);
  @Prop index: number = 0;
  @Prop answer: number | null = null;
  onSelect: () => void = () => {
  };

  private isRight(): boolean {
    return this.answer !== null && this.option.correct;
  }

  private isWrong(): boolean {
    return this.answer !== null && this.answer === this.index && !this.option.correct;
  }

  private letter(): string {
    return String.fromCharCode(65 + this.index);
  }

  private textTone(): ResourceColor {
    if (this.isRight()) {
      return MiuixColors.primary;
    }
    if (this.isWrong()) {
      return MiuixColors.error;
    }
    return MiuixColors.onSurface;
  }

  private labelTone(): ResourceColor {
    if (this.isRight()) {
      return MiuixColors.primary;
    }
    if (this.isWrong()) {
      return MiuixColors.error;
    }
    return MiuixColors.onSurfaceVariantSummary;
  }

  private description(): string {
    if (this.isRight()) {
      return '正确答案';
    }
    if (this.isWrong()) {
      return '你的选择';
    }
    return '';
  }

  @Builder
  body() {
    Text(this.letter())
      .width(MiuixSpacing.optionLabelWidth)
      .fontSize(MiuixTypography.body1.size)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.labelTone())
    Row() {
      RichTextView({
        source: this.option.text,
        fontSize: MiuixAppTokens.optionFontSize,
        color: this.textTone()
      })
    }
    .layoutWeight(1)
    if (this.isWrong()) {
      MiuixIcon({ name: MiuixIconName.Close, iconSize: 20, color: MiuixColors.error })
    } else {
      MiuixRadio({
        selected: this.isRight(),
        color: this.isRight() ? MiuixColors.primary : MiuixColors.disabledOnSurface
      })
    }
  }

  build() {
    if (this.answer === null) {
      Row({ space: OPTION_ROW_GAP }) {
        this.body()
      }
      .width('100%')
      .constraintSize({ minHeight: MiuixSpacing.optionRowMinHeight })
      .padding({
        left: MiuixSpacing.cardPaddingHorizontal,
        right: MiuixSpacing.cardPaddingHorizontal,
        top: OPTION_ROW_VERTICAL_PADDING,
        bottom: OPTION_ROW_VERTICAL_PADDING
      })
      .alignItems(VerticalAlign.Center)
      .onClick(() => {
        this.onSelect();
      })
      .accessibilityDescription(this.description())
      .id('option_' + this.index)
    } else {
      Row({ space: OPTION_ROW_GAP }) {
        this.body()
      }
      .width('100%')
      .constraintSize({ minHeight: MiuixSpacing.optionRowMinHeight })
      .padding({
        left: MiuixSpacing.cardPaddingHorizontal,
        right: MiuixSpacing.cardPaddingHorizontal,
        top: OPTION_ROW_VERTICAL_PADDING,
        bottom: OPTION_ROW_VERTICAL_PADDING
      })
      .alignItems(VerticalAlign.Center)
      .accessibilityDescription(this.description())
      .id('option_' + this.index)
    }
  }
}
