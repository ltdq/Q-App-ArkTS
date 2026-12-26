import { MiuixAppTokens, MiuixColors, MiuixSpacing, MiuixTypography } from '../miuix/MiuixTokens';
import { MiuixSheet } from '../miuix/MiuixOverlay';
import { MiuixSearchField } from '../miuix/MiuixTextField';
import { Bank, Item, Question, questionHeading, questionMatches, questionMatchDetail, Study } from '../model/Models';
import { richPlainText } from '../util/RichTextParser';
import { MiuixPressCard } from '../miuix/MiuixBasic';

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

// 目录行：heading + 当前标签 / 题干预览（2 行）/ 匹配详情。
@Component
struct DirectoryRow {
  @Prop item: Item = emptyItem();
  @Prop current: boolean = false;
  @Prop query: string = '';
  onTap: () => void = () => {
  };

  private detail(): string {
    return questionMatchDetail(this.item.question, this.query.trim());
  }

  build() {
    MiuixPressCard({
      onTap: () => {
        this.onTap();
      }
    }) {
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
}

// 题目目录浮层：仅当前题单/题库；打开时当前题居中，关闭后重开清空搜索。
@Component
export struct DirectorySheet {
  @Prop study: Study = emptyStudy();
  @Prop wide: boolean = false;
  @Prop winW: number = 0;
  @Prop winH: number = 0;
  @Prop bottomInset: number = 0;
  onClose: () => void = () => {
  };
  onJump: (index: number) => void = () => {
  };
  @State private query: string = '';
  private scroller: Scroller = new Scroller();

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

  aboutToAppear(): void {
    setTimeout(() => {
      this.centerCurrent();
    }, 160);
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
      nodeId: 'directorySheet',
      onClose: () => {
        this.onClose();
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
                  onTap: () => {
                    this.handleTap(index);
                  }
                })
              }
            }, (index: number) => this.study.items[index].id + '|' + this.query + '|' +
              (index === this.study.position ? '1' : '0'))
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: MiuixSpacing.pageHorizontal, right: MiuixSpacing.pageHorizontal, bottom: 12 })
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
          .id('directoryList')
        }
      }
      .width('100%')
      .height('100%')
    }
  }
}
