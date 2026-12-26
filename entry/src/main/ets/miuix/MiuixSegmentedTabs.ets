import { MiuixColors, MiuixDurations, MiuixGlass, MiuixShape, MiuixSprings, MiuixTypography } from './MiuixTokens';
import { miuixCurve, miuixGlassStroke, miuixShadow } from './MiuixTheme';

// 胶囊分段控件：轨道 + 选中指示胶囊，指示块随选中项滑动。
@Component
export struct MiuixSegmentedTabs {
  @Prop tabs: string[] = [];
  @Prop selected: number = 0;
  @Prop nodeId: string = 'segmentedTabs';
  onSelect: (index: number) => void = () => {
  };
  @State private trackWidth: number = 0;
  private readonly trackHeight: number = 46;
  private readonly inset: number = 2;

  private indicatorWidth(): number {
    const width = (this.trackWidth - this.inset * 2) / Math.max(this.tabs.length, 1);
    return width > 0 ? width : 0;
  }

  private indicatorOffset(): number {
    return this.inset + this.indicatorWidth() * this.selected;
  }

  build() {
    Stack({ alignContent: Alignment.Start }) {
      // 阴影与底色单独一层，不裁切，阴影完整；轨道内容层负责裁剪指示胶囊。
      Row()
        .width('100%')
        .height(this.trackHeight)
        .backgroundColor(MiuixColors.segmentedTrackFill)
        .borderRadius(MiuixShape.pill)
        .border({ width: MiuixGlass.strokeWidth, color: miuixGlassStroke() })
        .shadow(miuixShadow(MiuixGlass.low))
      // 必须 TopStart：Alignment.Start 是垂直居中，再叠加 y 偏移会把指示胶囊压到下边缘。
      Stack({ alignContent: Alignment.TopStart }) {
        if (this.trackWidth > 0) {
          Row()
            .width(this.indicatorWidth())
            .height(this.trackHeight - this.inset * 2)
            .backgroundColor(MiuixColors.segmentedIndicatorFill)
            .borderRadius(MiuixShape.pill)
            .offset({ x: this.indicatorOffset(), y: this.inset })
            .animation({
              duration: 260,
              curve: miuixCurve(MiuixSprings.navigation)
            })
        }
        Row() {
          ForEach(this.tabs, (tab: string, index: number) => {
            Row() {
              Text(tab)
                .fontSize(MiuixTypography.body1.size)
                .fontWeight(FontWeight.Medium)
                .fontColor(MiuixColors.onSurface)
                .maxLines(1)
            }
            .layoutWeight(1)
            .height('100%')
            .justifyContent(FlexAlign.Center)
            .onClick(() => {
              this.onSelect(index);
            })
            .accessibilityText(tab)
            .accessibilitySelected(index === this.selected)
            .id(this.nodeId + '_' + index)
          }, (tab: string, index: number) => tab + index)
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height(this.trackHeight)
      .borderRadius(MiuixShape.pill)
      .clip(true)
    }
    .width('100%')
    .height(this.trackHeight)
    .onAreaChange((oldValue: Area, newValue: Area) => {
      if (typeof newValue.width === 'number') {
        this.trackWidth = newValue.width;
      }
    })
  }
}
