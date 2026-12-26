import { MiuixAppTokens, MiuixColors, MiuixSizes, MiuixSpacing, MiuixTypography } from '../miuix/MiuixTokens';
import { MiuixPressCard } from '../miuix/MiuixBasic';
import { MiuixIcon, MiuixIconName } from '../miuix/MiuixIcons';
import { Bank, SearchHit } from '../model/Models';
import { richPlainText } from '../util/RichTextParser';
import { RectVp } from '../util/Geometry';

const PREVIEW_LINE_HEIGHT: number = MiuixTypography.body1.size * 1.4;
const ROW_STACK_GAP: number = 4;

// 题库/题单列表行：可选择、可长按管理；当前项蓝字 + 对勾。
@Component
export struct BankRow {
  @Prop bank: Bank = new Bank('', '', 0, false);
  @Prop active: boolean = false;
  @Prop hideName: boolean = false;
  onRowRect: (rect: RectVp) => void = () => {
  };
  onNameRect: (rect: RectVp) => void = () => {
  };
  onSelect: (rect: RectVp, nameRect: RectVp) => void = () => {
  };
  onManage: (pressX: number, rowTop: number, rowBottom: number) => void = () => {
  };

  private selfRect: RectVp = new RectVp();
  private nameRect: RectVp = new RectVp();

  private description(): string {
    const kind = this.bank.isList ? '题单' : '题库';
    return (this.active ? '当前' : '') + kind + ' ' + this.bank.name;
  }

  build() {
    MiuixPressCard({
      selected: this.active,
      scrollableDesc: this.description(),
      onRect: (rect: RectVp) => {
        this.selfRect = rect;
        this.onRowRect(rect);
      },
      onTap: () => {
        if (this.bank.size > 0) {
          this.onSelect(this.selfRect, this.nameRect);
        }
      },
      onLongTap: (pressX: number, rowTop: number, rowBottom: number) => {
        this.onManage(pressX, rowTop, rowBottom);
      }
    }) {
      Row({ space: 10 }) {
        if (this.bank.isList) {
          MiuixIcon({
            name: MiuixIconName.Bookmark,
            iconSize: 22,
            color: this.active ? MiuixColors.primary : MiuixColors.onSurface
          })
        }
        Text(this.bank.name)
          .layoutWeight(1)
          .fontSize(MiuixTypography.body1.size)
          .fontColor(this.active ? MiuixColors.primary : MiuixColors.onSurface)
          .opacity(this.hideName ? 0 : 1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .onAreaChange((oldValue: Area, newValue: Area) => {
            const x = typeof newValue.globalPosition.x === 'number' ? newValue.globalPosition.x : 0;
            const y = typeof newValue.globalPosition.y === 'number' ? newValue.globalPosition.y : 0;
            const w = typeof newValue.width === 'number' ? newValue.width : 0;
            const h = typeof newValue.height === 'number' ? newValue.height : 0;
            if (w > 0 && h > 0) {
              this.nameRect = new RectVp(x, y, w, h);
              this.onNameRect(this.nameRect);
            }
          })
        Text(this.bank.size.toString() + ' 题')
          .fontSize(MiuixTypography.footnote1.size)
          .fontColor(this.active ? MiuixColors.primary : MiuixColors.onSurfaceVariantSummary)
          .maxLines(1)
        if (this.active) {
          MiuixIcon({
            name: MiuixIconName.Check,
            iconSize: 20,
            color: MiuixColors.primary
          })
        }
      }
      .width('100%')
      .padding({
        left: MiuixSpacing.listRowPaddingHorizontal,
        right: MiuixSpacing.listRowPaddingHorizontal,
        top: MiuixSpacing.listRowPaddingVertical,
        bottom: MiuixSpacing.listRowPaddingVertical
      })
      .alignItems(VerticalAlign.Center)
    }
  }
}

// 题目搜索结果行：heading · 来源 / 题干预览（2 行）/ 匹配详情。
@Component
export struct QuestionResultRow {
  @Prop hit: SearchHit = new SearchHit('', '', '', '', '', 0);
  @Prop source: string = '';
  @Prop current: boolean = false;
  @Prop hideStem: boolean = false;
  onTap: (rect: RectVp) => void = () => {
  };

  private selfRect: RectVp = new RectVp();

  build() {
    MiuixPressCard({
      scrollableDesc: this.hit.stem,
      onRect: (rect: RectVp) => {
        this.selfRect = rect;
      },
      onTap: () => {
        this.onTap(this.selfRect);
      }
    }) {
      Row({ space: 12 }) {
        Column({ space: ROW_STACK_GAP }) {
          Text(this.hit.heading + ' · ' + this.source)
            .fontSize(MiuixTypography.footnote1.size)
            .fontColor(this.current ? MiuixColors.primary : MiuixColors.onSurfaceVariantSummary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(richPlainText(this.hit.stem))
            .fontSize(MiuixTypography.body1.size)
            .lineHeight(PREVIEW_LINE_HEIGHT)
            .fontColor(MiuixColors.onSurface)
            .opacity(this.hideStem ? 0 : 1)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          if (this.hit.detail.length > 0) {
            Text(this.hit.detail)
              .fontSize(MiuixTypography.body2.size)
              .fontColor(MiuixColors.onSurfaceVariantSummary)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .padding({
        left: MiuixSpacing.listRowPaddingHorizontal,
        right: MiuixSpacing.listRowPaddingHorizontal,
        top: 10,
        bottom: 10
      })
    }
  }
}

@Component
export struct LibraryHint {
  @Prop message: string = '';

  build() {
    Text(this.message)
      .width('100%')
      .fontSize(MiuixTypography.body2.size)
      .fontColor(MiuixColors.onSurfaceVariantSummary)
      .padding({ left: MiuixSpacing.listRowPaddingHorizontal, right: MiuixSpacing.listRowPaddingHorizontal, top: 12, bottom: 12 })
  }
}

// 侧栏分组标题：整行可点击折叠（>= 48 高），右侧 + 始终可用。
@Component
export struct SidebarSectionHeader {
  @Prop title: string = '';
  @Prop expanded: boolean = true;
  @Prop addLabel: string = '';
  onToggle: () => void = () => {
  };
  onAdd: () => void = () => {
  };

  private toggleLabel(): string {
    return (this.expanded ? '收起' : '展开') + this.title;
  }

  build() {
    Row() {
      Row({ space: 4 }) {
        Text(this.title)
          .fontSize(MiuixTypography.body2.size)
          .fontWeight(FontWeight.Medium)
          .fontColor(MiuixColors.onSurfaceVariantSummary)
        MiuixIcon({
          name: MiuixIconName.ChevronRight,
          iconSize: 14,
          color: MiuixColors.onSurfaceVariantSummary,
          rotation: this.expanded ? 90 : 0
        })
      }
      .layoutWeight(1)
      .height(MiuixSpacing.sectionTitleHeight)
      .padding({ left: 14 })
      .alignItems(VerticalAlign.Center)
      .onClick(() => {
        this.onToggle();
      })
      .accessibilityText(this.toggleLabel())
      .accessibilityDescription(this.toggleLabel())
      .id('sectionToggle_' + this.title)
      Row() {
        MiuixIcon({ name: MiuixIconName.Plus, iconSize: 20, color: MiuixColors.primary })
      }
      .width(MiuixSpacing.sectionTitleHeight)
      .height(MiuixSpacing.sectionTitleHeight)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.onAdd();
      })
      .accessibilityText(this.addLabel)
      .accessibilityDescription(this.addLabel)
      .id('sectionAdd_' + this.title)
    }
    .width('100%')
    .height(MiuixSpacing.sectionTitleHeight)
    .alignItems(VerticalAlign.Center)
  }
}

export function libraryBottomClearance(): number {
  return MiuixAppTokens.phoneActionHeight + MiuixSpacing.bottomBarVertical * 2 + MiuixSpacing.cardGap * 2;
}

export function sidebarIconSize(): number {
  return MiuixSizes.popupItemIconSize;
}
