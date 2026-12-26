import { MiuixAppTokens, MiuixColors, MiuixGlass, MiuixShape } from './MiuixTokens';
import { MiuixIconButton } from './MiuixBasic';
import { MiuixIconName } from './MiuixIcons';
import { clampNumber, lerpNumber, miuixGlassStroke, miuixShadow } from './MiuixTheme';

// 平板可折叠侧栏：GLASS 面板 + 左上角折叠按钮；折叠时收成 44 圆形只留按钮。
// 宽度/圆角/内容透明度由页面按弹簧进度计算后传入，标题位移与面板宽度同步。
@Component
export struct MiuixSidePanel {
  @Prop panelWidth: number = MiuixAppTokens.sidePanelCollapsedSize;
  @Prop contentWidth: number = 0;
  @Prop panelHeight: number = 0;
  @Prop panelRadius: number = MiuixShape.navigationRailCollapsed;
  @Prop progress: number = 0;
  @Prop expanded: boolean = true;
  @Prop toggleLabel: string = '';
  @Prop contentOpacity: number = 0;
  @Prop nodeId: string = 'tabletPanel';
  onToggle: () => void = () => {
  };
  @BuilderParam content: () => void = this.empty;

  @Builder
  empty() {
  }

  private toggleOffset(): number {
    return 8 * this.progress;
  }

  // 折叠时面板收成 44 圆形；展开时恢复完整高度。
  private currentHeight(): number {
    return lerpNumber(MiuixAppTokens.sidePanelCollapsedSize, this.panelHeight,
      clampNumber(this.progress, 0, 1));
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.progress > 0.02) {
        Column() {
          this.content()
        }
        .width(this.contentWidth)
        .height(this.panelHeight)
        .opacity(this.contentOpacity)
      }
      Row() {
        MiuixIconButton({
          icon: this.expanded ? MiuixIconName.SidebarCollapse : MiuixIconName.Sidebar,
          label: this.toggleLabel,
          buttonSize: MiuixAppTokens.sidePanelCollapsedSize,
          iconSize: MiuixSizesSidebarIcon(),
          glass: true,
          nodeId: 'sidebarToggle',
          onTap: () => {
            this.onToggle();
          }
        })
      }
      .position({ x: this.toggleOffset(), y: this.toggleOffset() })
    }
    .width(this.panelWidth)
    .height(this.currentHeight())
    .backgroundColor(MiuixColors.barFill)
    .backdropBlur(MiuixGlass.materialBlurPuredThin)
    .borderRadius(this.panelRadius)
    .border({ width: MiuixGlass.strokeWidth, color: miuixGlassStroke() })
    .shadow(miuixShadow(MiuixGlass.regular))
    .clip(true)
    .id(this.nodeId)
  }
}

function MiuixSizesSidebarIcon(): number {
  return 25;
}
