import { MiuixAppTokens, MiuixColors, MiuixDurations, MiuixShape, MiuixSizes, MiuixSpacing, MiuixTypography } from './MiuixTokens';
import { MIUIX_TRANSPARENT, miuixPressFill } from './MiuixTheme';
import { MiuixIcon, MiuixIconName } from './MiuixIcons';

// 玻璃输入框：浅灰填充、16 圆角、单行，标签作为占位符。
@Component
export struct MiuixTextField {
  @Prop initial: string = '';
  @Prop label: string = '';
  @Prop nodeId: string = '';
  @Prop autoFocus: boolean = false;
  onChange: (value: string) => void = () => {
  };
  @State private value: string = '';
  @State private focused: boolean = false;

  aboutToAppear(): void {
    this.value = this.initial;
  }

  private setFocused(value: boolean): void {
    if (this.focused === value) {
      return;
    }
    this.getUIContext().animateTo({
      duration: MiuixDurations.fast,
      curve: Curve.EaseInOut
    }, () => {
      this.focused = value;
    });
  }

  build() {
    TextInput({ text: this.value, placeholder: this.label })
      .width('100%')
      .height(50)
      .padding({ left: MiuixSpacing.cardInsideCompactHorizontal, right: MiuixSpacing.cardInsideCompactHorizontal })
      .backgroundColor(MiuixColors.searchFieldFill)
      .borderRadius(MiuixShape.textField)
      .border({
        width: this.focused ? MiuixSizes.textFieldFocusBorderWidth : 0,
        color: MiuixColors.primary
      })
      .fontSize(MiuixTypography.body1.size)
      .fontColor(MiuixColors.onSurface)
      .placeholderColor(MiuixColors.onSurfaceVariantSummary)
      .placeholderFont({ size: MiuixTypography.body1.size, weight: FontWeight.Normal })
      .caretColor(MiuixColors.primary)
      .defaultFocus(this.autoFocus)
      .enterKeyType(EnterKeyType.Done)
      .onChange((value: string) => {
        this.value = value;
        this.onChange(value);
      })
      .onSubmit(() => {
        this.getUIContext().getFocusController().clearFocus();
      })
      .onFocus(() => {
        this.setFocused(true);
      })
      .onBlur(() => {
        this.setFocused(false);
      })
      .id(this.nodeId)
  }
}

// 搜索框：放大镜 + 占位“搜索” + 内容非空时的清空按钮。
@Component
export struct MiuixSearchField {
  @Prop value: string = '';
  @Prop placeholder: string = MiuixAppTokens.searchPlaceholder;
  @Prop nodeId: string = '';
  @Prop clearLabel: string = '清空搜索';
  onChange: (value: string) => void = () => {
  };
  onClear: () => void = () => {
  };
  @State private focused: boolean = false;

  private setFocused(value: boolean): void {
    if (this.focused === value) {
      return;
    }
    this.getUIContext().animateTo({
      duration: MiuixDurations.fast,
      curve: Curve.EaseInOut
    }, () => {
      this.focused = value;
    });
  }

  build() {
    Row() {
      MiuixIcon({
        name: MiuixIconName.Search,
        iconSize: MiuixSizes.searchFieldIconSize,
        color: MiuixColors.onSurfaceVariantSummary
      })
      TextInput({ text: this.value, placeholder: this.placeholder })
        .layoutWeight(1)
        .height(40)
        .padding({ left: 6, right: 2 })
        .backgroundColor(MIUIX_TRANSPARENT)
        .fontSize(MiuixTypography.body1.size)
        .fontColor(MiuixColors.onSurface)
        .placeholderColor(MiuixColors.onSurfaceVariantSummary)
        .placeholderFont({ size: MiuixTypography.body1.size, weight: FontWeight.Normal })
        .caretColor(MiuixColors.primary)
        .enterKeyType(EnterKeyType.Search)
        .onChange((text: string) => {
          this.onChange(text);
        })
        .onSubmit(() => {
          this.getUIContext().getFocusController().clearFocus();
        })
        .onFocus(() => {
          this.setFocused(true);
        })
        .onBlur(() => {
          this.setFocused(false);
        })
      if (this.value.length > 0) {
        Row() {
          MiuixIcon({
            name: MiuixIconName.Close,
            iconSize: 18,
            color: MiuixColors.onSurfaceVariantSummary
          })
        }
        .width(MiuixSizes.searchFieldClearButtonSize)
        .height(MiuixSizes.searchFieldClearButtonSize)
        .justifyContent(FlexAlign.Center)
        .borderRadius(MiuixShape.pill)
        .onClick(() => {
          this.onClear();
        })
        .accessibilityText(this.clearLabel)
        .accessibilityDescription(this.clearLabel)
        .id(this.nodeId + 'Clear')
      }
    }
    .width('100%')
    .height(46)
    .padding({ left: MiuixSizes.searchFieldInsideHorizontal, right: 5 })
    .alignItems(VerticalAlign.Center)
    .backgroundColor(MiuixColors.searchFieldFill)
    .borderRadius(MiuixShape.textField)
    .border({
      width: this.focused ? MiuixSizes.textFieldFocusBorderWidth : 0,
      color: MiuixColors.primary
    })
    .id(this.nodeId)
  }
}
