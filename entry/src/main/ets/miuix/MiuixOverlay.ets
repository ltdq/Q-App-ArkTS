import { MiuixColors, MiuixDurations, MiuixGlass, MiuixShape, MiuixSizes, MiuixSpacing, MiuixSprings, MiuixTypography } from './MiuixTokens';
import {
  MIUIX_TRANSPARENT,
  clampNumber,
  miuixCurve,
  miuixGlassHighlight,
  miuixPressFill,
  miuixShadow
} from './MiuixTheme';
import { MiuixIcon, MiuixIconName } from './MiuixIcons';
import { MiuixButtonRole, MiuixDialogButton, MiuixIconButton } from './MiuixBasic';
import { RectVp } from '../util/Geometry';

// 玻璃对话框：遮罩 + 32 圆角居中面板；标题/说明 + 自定义内容。
@Component
export struct MiuixDialog {
  @Prop title: string = '';
  @Prop summary: string = '';
  @Prop nodeId: string = '';
  onDismiss: () => void = () => {
  };
  @BuilderParam content: () => void = this.empty;
  @State private anim: number = 0;

  @Builder
  empty() {
  }

  aboutToAppear(): void {
    setTimeout(() => {
      this.getUIContext().animateTo({
        duration: MiuixDurations.standard,
        curve: miuixCurve(MiuixSprings.standard)
      }, () => {
        this.anim = 1;
      });
    }, 16);
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Row()
        .width('100%')
        .height('100%')
        .backgroundColor(MiuixColors.scrim)
        .opacity(this.anim)
        .onClick(() => {
          this.onDismiss();
        })
      Column() {
        Text(this.title)
          .width('100%')
          .fontSize(MiuixTypography.title3.size)
          .fontWeight(FontWeight.Medium)
          .fontColor(MiuixColors.onSurface)
          .maxLines(2)
        if (this.summary.length > 0) {
          Text(this.summary)
            .width('100%')
            .margin({ top: 8 })
            .fontSize(MiuixTypography.body2.size)
            .fontColor(MiuixColors.onSurfaceVariantSummary)
            .lineHeight(20)
        }
        Column() {
          this.content()
        }
        .width('100%')
        .margin({ top: 16 })
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .constraintSize({ maxWidth: MiuixSizes.dialogMaxWidth })
      .padding({
        top: 24,
        bottom: 24,
        left: MiuixSpacing.dialogHorizontal,
        right: MiuixSpacing.dialogHorizontal
      })
      .backgroundColor(MiuixColors.dialogFill)
      .backdropBlur(MiuixGlass.materialBlurDialog)
      .borderRadius(MiuixShape.dialog)
      .border({ width: 1, color: miuixGlassHighlight() })
      .shadow(miuixShadow(MiuixGlass.sheet))
      .opacity(this.anim)
      .scale({ x: 0.94 + 0.06 * this.anim, y: 0.94 + 0.06 * this.anim })
      .id(this.nodeId)
    }
    .width('100%')
    .height('100%')
    .padding({ left: MiuixSpacing.dialogHorizontal, right: MiuixSpacing.dialogHorizontal })
  }
}

// 底部玻璃弹层：拖拽条 + 标题/关闭按钮 + 自定义内容；高度/宽度由业务传入。
@Component
export struct MiuixSheet {
  @Prop title: string = '';
  @Prop closeLabel: string = '关闭';
  @Prop sheetHeight: number = 0;
  @Prop sheetWidth: number = 0;
  @Prop bottomInset: number = 0;
  // true 时内容区不再整体避让 bottomInset，由内部滚动容器用 contentEndOffset 自行留白，让面板内容伸到导航条下方。
  @Prop contentUnderBottomInset: boolean = false;
  @Prop nodeId: string = '';
  // 关闭动画：父级置 closing=true，Sheet 用 directoryClose 弹簧下滑/遮罩淡出，结束后回调 onClosed 再卸载。
  @Prop @Watch('onClosingChange') closing: boolean = false;
  onClose: () => void = () => {
  };
  onClosed: () => void = () => {
  };
  @BuilderParam content: () => void = this.empty;
  @State private anim: number = 0;
  private closeStarted: boolean = false;
  private closeNotified: boolean = false;
  private closeFallback: number = -1;

  @Builder
  empty() {
  }

  aboutToAppear(): void {
    this.closeStarted = false;
    this.closeNotified = false;
    if (this.closing) {
      this.startClose();
      return;
    }
    setTimeout(() => {
      if (this.closing) {
        return;
      }
      this.getUIContext().animateTo({
        curve: miuixCurve(MiuixSprings.directoryOpen)
      }, () => {
        this.anim = 1;
      });
    }, 16);
  }

  aboutToDisappear(): void {
    if (this.closeFallback >= 0) {
      clearTimeout(this.closeFallback);
      this.closeFallback = -1;
    }
  }

  onClosingChange(): void {
    if (this.closing) {
      this.startClose();
    }
  }

  private notifyClosed(): void {
    if (this.closeNotified) {
      return;
    }
    this.closeNotified = true;
    if (this.closeFallback >= 0) {
      clearTimeout(this.closeFallback);
      this.closeFallback = -1;
    }
    this.onClosed();
  }

  private startClose(): void {
    if (this.closeStarted) {
      return;
    }
    this.closeStarted = true;
    // 与打开/切题相同的弹簧曲线；onFinish 结束再卸载，并用兜底定时器避免极端情况下卡住。
    this.getUIContext().animateTo({
      curve: miuixCurve(MiuixSprings.directoryClose),
      onFinish: () => {
        this.notifyClosed();
      }
    }, () => {
      this.anim = 0;
    });
    this.closeFallback = setTimeout(() => {
      this.notifyClosed();
    }, 900);
  }

  private sheetAnim(): number {
    return clampNumber(this.anim, 0, 1);
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Row()
        .width('100%')
        .height('100%')
        .backgroundColor(MiuixColors.scrim)
        .opacity(this.sheetAnim())
        .onClick(() => {
          if (!this.closing) {
            this.onClose();
          }
        })
      Column() {
        Row()
          .width(36)
          .height(4)
          .borderRadius(MiuixShape.pill)
          .backgroundColor(MiuixColors.onSurfaceVariantActions)
          .margin({ top: 8, bottom: 2 })
        Row() {
          Text(this.title)
            .layoutWeight(1)
            .fontSize(MiuixTypography.title3.size)
            .fontWeight(FontWeight.Medium)
            .fontColor(MiuixColors.onSurface)
            .maxLines(1)
          Row() {
            MiuixIconButton({
              icon: MiuixIconName.Close,
              label: this.closeLabel,
              buttonSize: MiuixSizes.bottomSheetButtonSize,
              iconSize: 22,
              glass: true,
              onTap: () => {
                if (!this.closing) {
                  this.onClose();
                }
              }
            })
          }
        }
        .width('100%')
        .padding({ left: 24, right: 12, top: 4, bottom: 8 })
        .alignItems(VerticalAlign.Center)
        Column() {
          this.content()
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ bottom: this.contentUnderBottomInset ? 0 : this.bottomInset })
      }
      .width(this.sheetWidth > 0 ? this.sheetWidth : '100%')
      .height(this.sheetHeight)
      .backgroundColor(MiuixColors.sheetFill)
      .backdropBlur(MiuixGlass.materialBlurDialog)
      .borderRadius({ topLeft: MiuixShape.bottomSheet, topRight: MiuixShape.bottomSheet })
      .border({ width: { top: 1 }, color: miuixGlassHighlight() })
      .shadow(miuixShadow(MiuixGlass.sheet))
      .clip(true)
      .translate({ y: (1 - this.sheetAnim()) * this.sheetHeight })
      .hitTestBehavior(this.closing ? HitTestMode.None : HitTestMode.Default)
      .id(this.nodeId)
    }
    .width('100%')
    .height('100%')
  }
}

// 锚定浮层：在锚点下方 8vp 展开，空间不足时自动向上翻转；点击外部关闭。
@Component
export struct MiuixPopup {
  @Prop anchor: RectVp = new RectVp();
  @Prop popupWidth: number = 224;
  @Prop estimatedHeight: number = 160;
  @Prop winW: number = 0;
  @Prop winH: number = 0;
  @Prop sideMargin: number = MiuixSizes.popupSafeMargin;
  @Prop gap: number = 8;
  @Prop insetTop: number = 0;
  @Prop insetBottom: number = 0;
  @Prop insetLeft: number = 0;
  @Prop insetRight: number = 0;
  @Prop preferEnd: boolean = false;
  @Prop nodeId: string = '';
  onDismiss: () => void = () => {
  };
  @BuilderParam content: () => void = this.empty;
  @State private anim: number = 0;
  @State private measuredHeight: number = 0;

  @Builder
  empty() {
  }

  aboutToAppear(): void {
    setTimeout(() => {
      this.getUIContext().animateTo({
        duration: 200,
        curve: miuixCurve(MiuixSprings.popup)
      }, () => {
        this.anim = 1;
      });
    }, 16);
  }

  private panelHeight(): number {
    return this.measuredHeight > 0 ? this.measuredHeight : this.estimatedHeight;
  }

  private placeBelow(): boolean {
    const below = this.winH - this.insetBottom - (this.anchor.bottom + this.gap);
    const above = this.anchor.y - this.insetTop - this.gap;
    const need = this.panelHeight();
    return below >= need || below >= above;
  }

  private panelY(): number {
    const height = this.panelHeight();
    const want = this.placeBelow() ? this.anchor.bottom + this.gap : this.anchor.y - this.gap - height;
    const minY = this.insetTop + this.sideMargin;
    const maxY = Math.max(minY, this.winH - this.insetBottom - height - this.sideMargin);
    return clampNumber(want, minY, maxY);
  }

  private panelX(): number {
    const raw = this.preferEnd ? this.anchor.right - this.popupWidth : this.anchor.x - 14;
    const minX = this.insetLeft + this.sideMargin;
    const maxX = Math.max(minX, this.winW - this.insetRight - this.popupWidth - this.sideMargin);
    return clampNumber(raw, minX, maxX);
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Row()
        .width('100%')
        .height('100%')
        .backgroundColor(MIUIX_TRANSPARENT)
        .onClick(() => {
          this.onDismiss();
        })
      Column() {
        this.content()
      }
      .width(this.popupWidth)
      .constraintSize({ maxHeight: Math.max(120, this.winH - this.insetTop - this.insetBottom - this.sideMargin * 2) })
      .position({ x: this.panelX(), y: this.panelY() })
      .padding({
        top: MiuixSizes.popupContentPaddingVertical,
        bottom: MiuixSizes.popupContentPaddingVertical
      })
      .backgroundColor(MiuixColors.barFill)
      .backdropBlur(MiuixGlass.materialBlurPopup)
      .borderRadius(MiuixShape.popup)
      .border({ width: 1, color: miuixGlassHighlight() })
      .shadow(miuixShadow(MiuixGlass.regular))
      .opacity(this.anim)
      .scale({ x: 0.9 + 0.1 * this.anim, y: 0.9 + 0.1 * this.anim })
      .clip(true)
      .onAreaChange((oldValue: Area, newValue: Area) => {
        if (typeof newValue.height === 'number' && Math.abs(newValue.height - this.measuredHeight) > 0.5) {
          this.measuredHeight = newValue.height;
        }
      })
      .id(this.nodeId)
    }
    .width('100%')
    .height('100%')
  }
}

// 弹出菜单项：图标 + 文本 + 可选对勾/chevron，支持禁用与危险色。
@Component
export struct MiuixMenuItem {
  @Prop label: string = '';
  @Prop showIcon: boolean = false;
  @Prop icon: MiuixIconName = MiuixIconName.Rename;
  @Prop color: ResourceColor = MiuixColors.onSurface;
  @Prop isEnabled: boolean = true;
  @Prop selected: boolean = false;
  @Prop showCheck: boolean = false;
  @Prop showChevron: boolean = false;
  @Prop chevronExpanded: boolean = false;
  @Prop rowHeight: number = 48;
  @Prop fontSize: number = MiuixTypography.main.size;
  @Prop fontWeight: FontWeight = FontWeight.Normal;
  @Prop nodeId: string = '';
  onTap: () => void = () => {
  };
  @State private pressed: boolean = false;

  private displayColor(): ResourceColor {
    if (!this.isEnabled) {
      return MiuixColors.disabledOnSurface;
    }
    return this.selected ? MiuixColors.primary : this.color;
  }

  build() {
    Row() {
      Row({ space: 10 }) {
        if (this.showIcon) {
          MiuixIcon({
            name: this.icon,
            iconSize: MiuixSizes.popupItemIconSize,
            color: this.displayColor()
          })
        }
        Text(this.label)
          .layoutWeight(1)
          .fontSize(this.fontSize)
          .fontWeight(this.fontWeight)
          .fontColor(this.displayColor())
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.showCheck && this.selected) {
          MiuixIcon({
            name: MiuixIconName.Check,
            iconSize: MiuixSizes.popupItemTickSize + 2,
            color: MiuixColors.primary
          })
        }
        if (this.showChevron) {
          MiuixIcon({
            name: this.chevronExpanded ? MiuixIconName.ChevronUp : MiuixIconName.ChevronRight,
            iconSize: 18,
            color: this.isEnabled ? MiuixColors.onSurfaceVariantSummary : MiuixColors.disabledOnSurface
          })
        }
      }
      .width('100%')
      .constraintSize({ minHeight: this.rowHeight })
      .padding({
        left: MiuixSizes.popupItemPaddingHorizontal,
        right: MiuixSizes.popupItemPaddingHorizontal,
        top: MiuixSizes.popupItemPaddingVertical,
        bottom: MiuixSizes.popupItemPaddingVertical
      })
      .alignItems(VerticalAlign.Center)
      .backgroundColor(this.pressed && this.isEnabled ? miuixPressFill() : MIUIX_TRANSPARENT)
      .borderRadius(MiuixShape.button)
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
      .accessibilitySelected(this.selected)
      .id(this.nodeId)
    }
    .width('100%')
    .padding({ left: 4, right: 4 })
  }
}

// 对话框底部按钮行：取消 + 主操作/危险操作，等宽胶囊。
@Component
export struct MiuixDialogButtons {
  @Prop confirmLabel: string = '';
  @Prop role: MiuixButtonRole = MiuixButtonRole.Primary;
  @Prop confirmEnabled: boolean = true;
  @Prop cancelLabel: string = '取消';
  onCancel: () => void = () => {
  };
  onConfirm: () => void = () => {
  };

  build() {
    Row({ space: 10 }) {
      Row() {
        MiuixDialogButton({
          label: this.cancelLabel,
          role: MiuixButtonRole.Neutral,
          isEnabled: true,
          nodeId: 'dialogCancel',
          onTap: () => {
            this.onCancel();
          }
        })
      }
      .layoutWeight(1)
      Row() {
        MiuixDialogButton({
          label: this.confirmLabel,
          role: this.role,
          isEnabled: this.confirmEnabled,
          nodeId: 'dialogConfirm',
          onTap: () => {
            this.onConfirm();
          }
        })
      }
      .layoutWeight(1)
    }
    .width('100%')
  }
}
