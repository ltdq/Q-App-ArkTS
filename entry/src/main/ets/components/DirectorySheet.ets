import { MiuixAppTokens, MiuixColors, MiuixSpacing, MiuixTypography } from '../miuix/MiuixTokens';
import { MiuixSheet } from '../miuix/MiuixOverlay';
import { MiuixSearchField } from '../miuix/MiuixTextField';
import { Bank, Item, Question, questionHeading, questionMatches, questionMatchDetail, Study } from '../model/Models';
import { richPlainText } from '../util/RichTextParser';
import { MiuixPressCard } from '../miuix/MiuixBasic';
import { RectVp } from '../util/Geometry';

const DIRECTORY_ROW_GAP: number = 10;
const DIRECTORY_PREVIEW_LINE_HEIGHT: number = MiuixTypography.body1.size * 1.4;
const DIRECTORY_DETAIL_GAP: number = 6;
const DIRECTORY_RESULT_FADE_MS: number = 80;

function emptyStudy(): Study {
  return new Study([], new Bank('', '', 0, false), [], 0, null);
}

function emptyItem(): Item {
  return new Item(new Question(1, '', [], '', ''), '');
}

// 目录行共享动效状态：@ObjectLink 直连，避免 ForEach 同 key 复用导致 rowProgress/hide 变化不刷新子项。
@Observed
class DirectoryYieldState {
  progress: number = 0;
  unit: number = 126;
}

// 目录行：heading + 当前标签 / 题干预览（2 行）/ 匹配详情。
@Component
struct DirectoryRow {
  @Prop item: Item = emptyItem();
  @Prop current: boolean = false;
  @Prop query: string = '';
  @Prop hideContent: boolean = false;
  @Prop hideCard: boolean = false;
  // 目录整卡 morph：隐藏当前行整卡（含卡片表面/标签）；非当前行围绕当前行让位并淡入。
  @ObjectLink yieldState: DirectoryYieldState;
  @Prop distance: number = 0;
  onTap: () => void = () => {
  };
  onFaceRect: (rect: RectVp) => void = () => {
  };
  onRowRect: (rect: RectVp) => void = () => {
  };

  private detail(): string {
    return questionMatchDetail(this.item.question, this.query.trim());
  }

  private yieldProgress(): number {
    return Math.min(1, Math.max(0, this.yieldState.progress));
  }

  // 近似目录行让位：非当前行相对自然位置向当前行收拢（distance ×（当前行高 + 行间距）），
  // 打开时随 progress² 从当前行位置展开到位，关闭时反向收拢；alpha = clamp(progress*2, 0, 1)。
  private rowOffset(): number {
    if (this.current) {
      return 0;
    }
    const p = this.yieldProgress();
    return this.distance * this.yieldState.unit * (p * p - 1);
  }

  private rowAlpha(): number {
    if (this.current) {
      return 1;
    }
    return Math.min(1, Math.max(0, this.yieldProgress() * 2));
  }

  build() {
    Column() {
      MiuixPressCard({
        onTap: () => {
          this.onTap();
        },
        onRect: (rect: RectVp) => {
          this.onRowRect(rect);
        }
      }) {
      Column({ space: DIRECTORY_DETAIL_GAP }) {
        Column({ space: DIRECTORY_DETAIL_GAP }) {
          Row() {
            Text(questionHeading(this.item.question))
              .layoutWeight(1)
              .fontSize(MiuixTypography.body2.size)
              .fontWeight(FontWeight.Medium)
              .fontColor(MiuixColors.primary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            if (this.current) {
              Text('当前')
                .fontSize(MiuixTypography.footnote1.size)
                .fontColor(MiuixColors.onSurfaceVariantSummary)
                .margin({ left: 8 })
            }
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
          Text(richPlainText(this.item.question.stem))
            .width('100%')
            .fontSize(MiuixTypography.body1.size)
            .lineHeight(DIRECTORY_PREVIEW_LINE_HEIGHT)
            .fontColor(MiuixColors.onSurface)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .opacity(this.hideContent ? 0 : 1)
        .onAreaChange((oldValue: Area, newValue: Area) => {
          const x = typeof newValue.globalPosition.x === 'number' ? newValue.globalPosition.x : 0;
          const y = typeof newValue.globalPosition.y === 'number' ? newValue.globalPosition.y : 0;
          const w = typeof newValue.width === 'number' ? newValue.width : 0;
          const h = typeof newValue.height === 'number' ? newValue.height : 0;
          if (w > 0 && h > 0) {
            this.onFaceRect(new RectVp(x, y, w, h));
          }
        })
        if (this.detail().length > 0) {
          Text(this.detail())
            .width('100%')
            .fontSize(MiuixTypography.body2.size)
            .fontColor(MiuixColors.onSurfaceVariantSummary)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({
        left: MiuixSpacing.listRowPaddingHorizontal,
        right: MiuixSpacing.listRowPaddingHorizontal,
        top: 12,
        bottom: 12
      })
      }
    }
    .width('100%')
    .opacity(this.current && this.hideCard ? 0 : this.rowAlpha())
    .translate({ y: this.rowOffset() })
  }
}

// 题目目录浮层：仅当前题单/题库；打开时当前题居中，关闭后重开清空搜索。
@Component
export struct DirectorySheet {
  @Prop study: Study = emptyStudy();
  @Prop wide: boolean = false;
  @Prop winW: number = 0;
  @Prop winH: number = 0;
  @Prop bottomInset: number = 0;
  @Prop closing: boolean = false;
  @Prop hideCurrentContent: boolean = false;
  @Prop hideCurrentCard: boolean = false;
  // 目录行让位/淡入进度（0 收拢在隐藏 → 1 自然位置全显），由 Index 用 directoryOpen/directoryClose 弹簧驱动。
  @Prop @Watch('onRowProgressChange') rowProgress: number = 1;
  onClose: () => void = () => {
  };
  onClosed: () => void = () => {
  };
  onJump: (index: number) => void = () => {
  };
  onCurrentContentRect: (index: number, rect: RectVp) => void = () => {
  };
  onCurrentCardRect: (index: number, rect: RectVp) => void = () => {
  };
  @State private query: string = '';
  @State private centerTick: number = 0;
  @State private yieldState: DirectoryYieldState = new DirectoryYieldState();
  private scroller: Scroller = new Scroller();
  private centered: boolean = false;
  private centeringPending: boolean = false;
  private hasCurrentRect: boolean = false;
  private latestCurrentRect: RectVp = new RectVp();
  private hasCurrentCardRect: boolean = false;
  private latestCurrentCardRect: RectVp = new RectVp();

  private matching(): number[] {
    const q = this.query.trim();
    const result: number[] = [];
    for (let i = 0; i < this.study.items.length; i++) {
      if (q.length === 0 || questionMatches(this.study.items[i].question, q)) {
        result.push(i);
      }
    }
    return result;
  }

  private sheetHeight(): number {
    return this.winH * (this.wide ? MiuixAppTokens.directoryWideHeightRatio : MiuixAppTokens.directoryPhoneHeightRatio);
  }

  private sheetWidth(): number {
    if (!this.wide) {
      return 0;
    }
    return Math.min(this.winW * 0.7, MiuixAppTokens.directoryMaxWidth);
  }

  private centerCurrent(): void {
    const list = this.matching();
    let row = 0;
    for (let r = 0; r < list.length; r++) {
      if (list[r] === this.study.position) {
        row = r;
        break;
      }
    }
    if (list.length > 0) {
      this.scroller.scrollToIndex(row, false, ScrollAlign.CENTER);
    }
  }

  private scrollToTopSoon(): void {
    setTimeout(() => {
      if (this.matching().length > 0) {
        this.scroller.scrollToIndex(0, false, ScrollAlign.START);
      }
    }, DIRECTORY_RESULT_FADE_MS);
  }

  onRowProgressChange(): void {
    this.yieldState.progress = this.rowProgress;
  }

  aboutToAppear(): void {
    this.centered = false;
    this.centeringPending = false;
    this.hasCurrentRect = false;
    this.hasCurrentCardRect = false;
    this.yieldState.progress = this.rowProgress;
  }

  // 列表首次完成布局后尽快居中当前行并重建当前行以拿到落定矩形，使点击目录后题目卡片无需等待固定延时即可起飞。
  private centerOnFirstLayout(): void {
    if (this.centered || this.centeringPending) {
      return;
    }
    this.centeringPending = true;
    setTimeout(() => {
      this.centerCurrent();
      setTimeout(() => {
        this.centered = true;
        this.centerTick++;
        this.centeringPending = false;
      }, 16);
    }, 16);
  }

  private handleTap(index: number): void {
    if (index === this.study.position) {
      this.onClose();
    } else {
      this.onJump(index);
    }
  }

  build() {
    MiuixSheet({
      title: '题目目录',
      closeLabel: '关闭目录',
      sheetHeight: this.sheetHeight(),
      sheetWidth: this.sheetWidth(),
      bottomInset: this.bottomInset,
      contentUnderBottomInset: true,
      nodeId: 'directorySheet',
      closing: this.closing,
      onClose: () => {
        this.onClose();
      },
      onClosed: () => {
        this.onClosed();
      }
    }) {
      Column() {
        Row() {
          MiuixSearchField({
            value: this.query,
            nodeId: 'directorySearch',
            onChange: (value: string) => {
              this.query = value;
              this.scrollToTopSoon();
            },
            onClear: () => {
              this.query = '';
              this.scrollToTopSoon();
            }
          })
        }
        .width('100%')
        .padding({ left: MiuixSpacing.pageHorizontal, right: MiuixSpacing.pageHorizontal, bottom: 10 })
        if (this.matching().length === 0) {
          Text('没找到相关题目')
            .width('100%')
            .fontSize(MiuixTypography.body2.size)
            .fontColor(MiuixColors.onSurfaceVariantSummary)
            .padding(16)
        } else {
          List({ space: DIRECTORY_ROW_GAP, scroller: this.scroller }) {
            ForEach(this.matching(), (index: number) => {
              ListItem() {
                DirectoryRow({
                  item: this.study.items[index],
                  current: index === this.study.position,
                  query: this.query,
                  hideContent: this.hideCurrentContent && index === this.study.position,
                  hideCard: this.hideCurrentCard && index === this.study.position,
                  yieldState: this.yieldState,
                  distance: index - this.study.position,
                  onFaceRect: (rect: RectVp) => {
                    if (index === this.study.position) {
                      this.latestCurrentRect = new RectVp(rect.x, rect.y, rect.w, rect.h);
                      this.hasCurrentRect = true;
                      if (this.centered) {
                        this.onCurrentContentRect(index, rect);
                      }
                    }
                  },
                  onRowRect: (rect: RectVp) => {
                    if (index === this.study.position) {
                      this.latestCurrentCardRect = new RectVp(rect.x, rect.y, rect.w, rect.h);
                      this.hasCurrentCardRect = true;
                      const unit = rect.h + DIRECTORY_ROW_GAP;
                      if (Math.abs(unit - this.yieldState.unit) > 0.5) {
                        this.yieldState.unit = unit;
                      }
                      if (this.centered) {
                        this.onCurrentCardRect(index, rect);
                      }
                    }
                  },
                  onTap: () => {
                    this.handleTap(index);
                  }
                })
              }
            }, (index: number) => this.study.items[index].id + '|' + this.query + '|' +
              (index === this.study.position ? '1|c' + this.centerTick.toString() + '|h' +
                (this.hideCurrentCard ? '1' : '0') + '|c' + (this.hideCurrentContent ? '1' : '0') : '0'))
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: MiuixSpacing.pageHorizontal, right: MiuixSpacing.pageHorizontal })
          .contentEndOffset(this.bottomInset + 12)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
          .onAreaChange(() => {
            this.centerOnFirstLayout();
          })
          .id('directoryList')
        }
      }
      .width('100%')
      .height('100%')
    }
  }
}
