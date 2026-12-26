import { MiuixAppTokens, MiuixColors, MiuixGlass, MiuixShape, MiuixSizes, MiuixTypography } from './MiuixTokens';
import { miuixShadow } from './MiuixTheme';
import { MiuixIcon, MiuixIconName } from './MiuixIcons';

export class MiuixNavItem {
  label: string;
  icon: MiuixIconName;

  constructor(label: string, icon: MiuixIconName) {
    this.label = label;
    this.icon = icon;
  }
}

// 手机底部导航胶囊：图标 + 标签，选中项带指示胶囊。
@Component
export struct MiuixNavigationBar {
  @Prop items: MiuixNavItem[] = [];
  @Prop selected: number = 0;
  @Prop nodeId: string = 'phoneNavigation';
  onSelect: (index: number) => void = () => {
  };

  build() {
    Row() {
      ForEach(this.items, (item: MiuixNavItem, index: number) => {
        Stack() {
          if (index === this.selected) {
            Row()
              .width('100%')
              .height('100%')
              .backgroundColor(MiuixColors.navigationIndicatorFill)
              .borderRadius(MiuixShape.pill)
          }
          Column({ space: 1 }) {
            MiuixIcon({
              name: item.icon,
              iconSize: MiuixSizes.navigationBarIcon,
              color: MiuixColors.onSurface
            })
            Text(item.label)
              .fontSize(MiuixSizes.navigationBarLabel)
              .fontWeight(index === this.selected ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(MiuixColors.onSurface)
              .maxLines(1)
          }
          .justifyContent(FlexAlign.Center)
        }
        .layoutWeight(1)
        .height('100%')
        .padding({
          top: MiuixSizes.navigationBarContentPaddingVertical,
          bottom: MiuixSizes.navigationBarContentPaddingVertical,
          left: 6,
          right: 6
        })
        .onClick(() => {
          this.onSelect(index);
        })
        .accessibilityText(item.label)
        .accessibilityDescription(item.label)
        .accessibilitySelected(index === this.selected)
        .id(this.nodeId + '_' + index)
      }, (item: MiuixNavItem, index: number) => item.label + index)
    }
    .width('100%')
    .height(MiuixAppTokens.phoneNavigationHeight)
    .padding({
      left: MiuixSizes.navigationBarContentPaddingHorizontal,
      right: MiuixSizes.navigationBarContentPaddingHorizontal
    })
    .alignItems(VerticalAlign.Center)
    .backgroundColor(MiuixColors.barFill)
    .backdropBlur(MiuixGlass.materialBlurPuredThin)
    .borderRadius(MiuixShape.navigationBar)
    .border({ width: MiuixGlass.strokeWidth, color: MiuixColors.glassStroke })
    .shadow(miuixShadow(MiuixGlass.float))
    .id(this.nodeId)
  }
}
