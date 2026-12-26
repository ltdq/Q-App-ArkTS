import { LengthMetrics } from '@kit.ArkUI';
import {
  MiuixAppTokens,
  MiuixColors,
  MiuixDurations,
  MiuixGlass,
  MiuixShape,
  MiuixSizes,
  MiuixSpacing,
  MiuixSprings,
  MiuixTypography
} from './MiuixTokens';
import {
  MIUIX_TRANSPARENT,
  miuixCurve,
  miuixGlassHighlight,
  miuixGlassStroke,
  miuixPressFill,
  miuixShadow
} from './MiuixTheme';
import { MiuixIcon, MiuixIconName } from './MiuixIcons';
import { RectVp } from '../util/Geometry';

// 玻璃卡片：Miuix cardFill + 细描边 + 低对比阴影；内容由调用方通过尾随闭包传入。
@Component
export struct MiuixCard {
  @Prop padTop: number = MiuixSpacing.cardPaddingTop;
  @Prop padBottom: number = MiuixSpacing.cardPaddingBottom;
  @Prop padStart: number = MiuixSpacing.cardPaddingHorizontal;
  @Prop padEnd: number = MiuixSpacing.cardPaddingHorizontal;
  @Prop radius: number = MiuixShape.card;
  @Prop nodeId: string = '';
  @BuilderParam content: () => void = this.empty;

  @Builder
  empty() {
  }

  build() {
    Column() {
      this.content()
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ top: this.padTop, bottom: this.padBottom, left: this.padStart, right: this.padEnd })
    .backgroundColor(MiuixColors.cardFill)
    .borderRadius(this.radius)
    .border({ width: MiuixGlass.strokeWidth, color: miuixGlassStroke() })
    .shadow(miuixShadow(MiuixGlass.low))
    .id(this.nodeId)
  }
}

// 可点击/长按的玻璃卡片（题库/题单行、题目结果行、目录行）。
@Component
export struct MiuixPressCard {
  @Prop padTop: number = 0;
  @Prop padBottom: number = 0;
  @Prop padStart: number = 0;
  @Prop padEnd: number = 0;
  @Prop radius: number = MiuixShape.card;
  @Prop selected: boolean = false;
  @Prop scrollableDesc: string = '';
  @Prop nodeId: string = '';
  onTap: () => void = () => {
  };
  onLongTap: (pressX: number, rowTop: number, rowBottom: number) => void = () => {
  };
  onRect: (rect: RectVp) => void = () => {
  };
  @BuilderParam content: () => void = this.empty;
  @State private pressed: boolean = false;
  @State private rowTop: number = 0;
  @State private rowBottom: number = 0;
  private longFired: boolean = false;

  @Builder
  empty() {
  }

  build() {
    Column() {
      this.content()
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ top: this.padTop, bottom: this.padBottom, left: this.padStart, right: this.padEnd })
    .backgroundColor(MiuixColors.cardFill)
    .borderRadius(this.radius)
    .border({ width: MiuixGlass.strokeWidth, color: miuixGlassStroke() })
    .shadow(miuixShadow(MiuixGlass.low))
    .scale({ x: this.pressed ? 0.985 : 1, y: this.pressed ? 0.985 : 1 })
    .animation({ duration: MiuixDurations.quick, curve: Curve.EaseOut })
    .onAreaChange((oldValue: Area, newValue: Area) => {
      const left = typeof newValue.globalPosition.x === 'number' ? newValue.globalPosition.x : 0;
      const top = typeof newValue.globalPosition.y === 'number' ? newValue.globalPosition.y : 0;
      const width = typeof newValue.width === 'number' ? newValue.width : 0;
      const height = typeof newValue.height === 'number' ? newValue.height : 0;
      this.rowTop = top;
      this.rowBottom = top + height;
      this.onRect(new RectVp(left, top, width, height));
    })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressed = true;
        this.longFired = false;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
    .onClick(() => {
      this.pressed = false;
      if (this.longFired) {
        this.longFired = false;
        return;
      }
      this.onTap();
    })
    .gesture(LongPressGesture({ repeat: false, duration: 450 }).onAction((event: GestureEvent) => {
      this.pressed = false;
      this.longFired = true;
      let pressX = 0;
      if (event.fingerList.length > 0) {
        pressX = event.fingerList[0].globalX;
      }
      this.onLongTap(pressX, this.rowTop, this.rowBottom);
    }))
    .accessibilitySelected(this.selected)
    .accessibilityText(this.scrollableDesc)
    .accessibilityDescription(this.scrollableDesc)
    .id(this.nodeId)
  }
}

// 圆形/胶囊图标按钮。glass 形态带胶囊玻璃底（侧栏折叠、弹层关闭等），plain 形态仅图标（顶栏）。
@Component
export struct MiuixIconButton {
  @Prop icon: MiuixIconName = MiuixIconName.Close;
  @Prop label: string = '';
  @Prop buttonSize: number = MiuixSizes.topAppBarButton;
  @Prop iconSize: number = 23;
  @Prop color: ResourceColor = MiuixColors.onSurface;
  @Prop isEnabled: boolean = true;
  @Prop glass: boolean = true;
  @Prop nodeId: string = '';
  @Prop round: boolean = true;
  onTap: () => void = () => {
  };
  @State private pressed: boolean = false;

  private radius(): number {
    return this.round ? this.buttonSize / 2 : MiuixShape.button;
  }

  @Builder
  iconContent() {
    MiuixIcon({ name: this.icon, iconSize: this.iconSize, color: this.color })
  }

  build() {
    if (this.glass) {
      Row() {
        this.iconContent()
      }
      .width(this.buttonSize)
      .height(this.buttonSize)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(MiuixColors.barFill)
      .borderRadius(this.radius())
      .border({ width: MiuixGlass.strokeWidth, color: miuixGlassStroke() })
      .shadow(miuixShadow(MiuixGlass.float))
      .scale({ x: this.pressed ? 0.92 : 1, y: this.pressed ? 0.92 : 1 })
      .animation({ duration: MiuixDurations.quick, curve: Curve.EaseOut })
      .onTouch((event: TouchEvent) => {
        if (!this.isEnabled) {
          return;
        }
        if (event.type === TouchType.Down) {
          this.pressed = true;
        } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
          this.pressed = false;
        }
      })
      .onClick(() => {
        this.pressed = false;
        if (this.isEnabled) {
          this.onTap();
        }
      })
      .enabled(this.isEnabled)
      .accessibilityText(this.label)
      .accessibilityDescription(this.label)
      .id(this.nodeId)
    } else {
      Row() {
        this.iconContent()
      }
      .width(this.buttonSize)
      .height(this.buttonSize)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.pressed ? miuixPressFill() : MIUIX_TRANSPARENT)
      .borderRadius(this.radius())
      .scale({ x: this.pressed ? 0.92 : 1, y: this.pressed ? 0.92 : 1 })
      .animation({ duration: MiuixDurations.quick, curve: Curve.EaseOut })
      .onTouch((event: TouchEvent) => {
        if (!this.isEnabled) {
          return;
        }
        if (event.type === TouchType.Down) {
          this.pressed = true;
        } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
          this.pressed = false;
        }
      })
      .onClick(() => {
        this.pressed = false;
        if (this.isEnabled) {
          this.onTap();
        }
      })
      .enabled(this.isEnabled)
      .accessibilityText(this.label)
      .accessibilityDescription(this.label)
      .id(this.nodeId)
    }
  }
}

export enum MiuixButtonRole {
  Neutral,
  Primary,
  Destructive
}

// 对话框/空态使用的胶囊按钮；宽度由父容器决定（通常包在 layoutWeight 的 Row 内）。
@Component
export struct MiuixDialogButton {
  @Prop label: string = '';
  @Prop role: MiuixButtonRole = MiuixButtonRole.Neutral;
  @Prop isEnabled: boolean = true;
  @Prop nodeId: string = '';
  onTap: () => void = () => {
  };
  @State private pressed: boolean = false;

  private bgColor(): ResourceColor {
    if (!this.isEnabled) {
      return this.role === MiuixButtonRole.Neutral ? MiuixColors.surfaceContainerHigh : MiuixColors.disabledPrimaryButton;
    }
    if (this.role === MiuixButtonRole.Primary) {
      return MiuixColors.primary;
    }
    if (this.role === MiuixButtonRole.Destructive) {
      return MiuixColors.error;
    }
    return MiuixColors.surfaceContainerHigh;
  }

  private foreground(): ResourceColor {
    if (this.role === MiuixButtonRole.Neutral) {
      return this.isEnabled ? MiuixColors.onSurface : MiuixColors.disabledOnSurface;
    }
    return this.role === MiuixButtonRole.Primary ? MiuixColors.onPrimary : MiuixColors.onError;
  }

  build() {
    Row() {
      Text(this.label)
        .fontSize(MiuixTypography.button.size)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.foreground())
        .maxLines(1)
    }
    .width('100%')
    .height(MiuixSizes.glassDialogButtonMinHeight)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.bgColor())
    .borderRadius(MiuixShape.dialogButton)
    .opacity(this.pressed ? 0.82 : 1)
    .animation({ duration: MiuixDurations.quick, curve: Curve.EaseOut })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressed = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
    .onClick(() => {
      this.pressed = false;
      if (this.isEnabled) {
        this.onTap();
      }
    })
    .enabled(this.isEnabled)
    .accessibilityText(this.label)
    .accessibilityDescription(this.label)
    .id(this.nodeId)
  }
}

// 单选圈：未选空心；正确项选中为强调色实心点。错误选择由调用方换用关闭图标。
@Component
export struct MiuixRadio {
  @Prop selected: boolean = false;
  @Prop color: ResourceColor = MiuixColors.disabledOnSurface;
  @Prop diameter: number = 22;

  build() {
    Stack() {
      Row()
        .width(this.diameter)
        .height(this.diameter)
        .borderRadius(this.diameter / 2)
        .border({ width: 2, color: this.color })
      if (this.selected) {
        Row()
          .width(this.diameter * 0.46)
          .height(this.diameter * 0.46)
          .borderRadius(this.diameter * 0.23)
          .backgroundColor(this.color)
      }
    }
    .width(this.diameter)
    .height(this.diameter)
  }
}

// 多选圈：未选浅灰实心圆，选中强调色带对勾（创建题单选题）。
@Component
export struct MiuixCheckbox {
  @Prop checked: boolean = false;
  @Prop diameter: number = 24;

  build() {
    Stack() {
      if (this.checked) {
        Row()
          .width(this.diameter)
          .height(this.diameter)
          .borderRadius(this.diameter / 2)
          .backgroundColor(MiuixColors.primary)
        MiuixIcon({
          name: MiuixIconName.Check,
          iconSize: this.diameter * 0.62,
          color: MiuixColors.onPrimary
        })
      } else {
        Row()
          .width(this.diameter)
          .height(this.diameter)
          .borderRadius(this.diameter / 2)
          .backgroundColor(MiuixColors.outline)
      }
    }
    .width(this.diameter)
    .height(this.diameter)
  }
}

@Component
export struct MiuixDivider {
  @Prop insetStart: number = 0;
  @Prop insetEnd: number = 0;
  @Prop color: ResourceColor = MiuixColors.dividerLine;

  build() {
    Row() {
      Row()
        .width('100%')
        .height(MiuixSizes.popupDividerThickness)
        .backgroundColor(this.color)
    }
    .width('100%')
    .padding({ left: this.insetStart, right: this.insetEnd })
  }
}

// 自适应宽度的浮动工具栏（平板右下操作胶囊）：内容决定宽度。
@Component
export struct MiuixFloatingToolbar {
  @Prop nodeId: string = '';
  @Prop padHorizontal: number = MiuixSpacing.bottomBarGap;
  @Prop padVertical: number = 2;
  @BuilderParam content: () => void = this.empty;

  @Builder
  empty() {
  }

  build() {
    Row() {
      this.content()
    }
    .height(MiuixAppTokens.phoneActionHeight)
    .padding({ left: this.padHorizontal, right: this.padHorizontal, top: this.padVertical, bottom: this.padVertical })
    .backgroundColor(MiuixColors.barFill)
    .backdropBlur(MiuixGlass.materialBlurPuredThin)
    .borderRadius(MiuixShape.floatingToolbar)
    .border({ width: MiuixGlass.strokeWidth, color: miuixGlassStroke() })
    .shadow(miuixShadow(MiuixGlass.float))
    .id(this.nodeId)
  }
}

// 定宽操作胶囊（手机底栏右侧）：宽度随页面在圆形与学习工具栏之间形变。
@Component
export struct MiuixActionCapsule {
  @Prop capsuleWidth: number = 56;
  @Prop capsuleHeight: number = 56;
  @Prop nodeId: string = '';
  @BuilderParam content: () => void = this.empty;

  @Builder
  empty() {
  }

  build() {
    Row() {
      this.content()
    }
    .width(this.capsuleWidth)
    .height(this.capsuleHeight)
    .animation({ duration: 300, curve: miuixCurve(MiuixSprings.navigation) })
    .justifyContent(FlexAlign.Center)
    .backgroundColor(MiuixColors.barFill)
    .backdropBlur(MiuixGlass.materialBlurPuredThin)
    .borderRadius(MiuixShape.floatingToolbar)
    .border({ width: MiuixGlass.strokeWidth, color: miuixGlassStroke() })
    .shadow(miuixShadow(MiuixGlass.float))
    .clip(true)
    .id(this.nodeId)
  }
}
