import { MiuixAppTokens, MiuixColors, MiuixSpacing, MiuixTypography } from '../miuix/MiuixTokens';
import { MiuixButtonRole, MiuixCheckbox, MiuixDialogButton } from '../miuix/MiuixBasic';
import { MiuixSheet } from '../miuix/MiuixOverlay';
import { MiuixSearchField, MiuixTextField } from '../miuix/MiuixTextField';
import { Bank, Item, Question, questionHeading, questionMatches, questionMatchDetail, Study } from '../model/Models';
import { richPlainText } from '../util/RichTextParser';

const LIST_ROW_PREVIEW_LINE_HEIGHT: number = MiuixTypography.body1.size * 1.4;
const LIST_CREATE_BUTTON_WIDTH: number = 96;

function emptyStudyForList(): Study {
  return new Study([], new Bank('', '', 0, false), [], 0, null);
}

function emptyItemForList(): Item {
  return new Item(new Question(1, '', [], '', ''), '');
}

// 创建题单的可选题行：heading · 来源 / 题干预览 / 匹配详情 + 多选圈。
@Component
struct PickRow {
  @Prop item: Item = emptyItemForList();
  @Prop checked: boolean = false;
  @Prop query: string = '';
  @Prop source: string = '';
  @Prop nodeId: string = '';
  onToggle: () => void = () => {
  };

  private detail(): string {
    return questionMatchDetail(this.item.question, this.query.trim());
  }

  build() {
    Row({ space: 12 }) {
      Column({ space: 4 }) {
        Text(questionHeading(this.item.question) + ' · ' + this.source)
          .fontSize(MiuixTypography.footnote1.size)
          .fontColor(MiuixColors.onSurfaceVariantSummary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(richPlainText(this.item.question.stem))
          .fontSize(MiuixTypography.body1.size)
          .lineHeight(LIST_ROW_PREVIEW_LINE_HEIGHT)
          .fontColor(MiuixColors.onSurface)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.detail().length > 0) {
          Text(this.detail())
            .fontSize(MiuixTypography.body2.size)
            .fontColor(MiuixColors.onSurfaceVariantSummary)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      MiuixCheckbox({ checked: this.checked })
    }
    .width('100%')
    .padding({ left: MiuixSpacing.pageHorizontal, right: MiuixSpacing.pageHorizontal, top: 10, bottom: 10 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.onToggle();
    })
    .accessibilityChecked(this.checked)
    .accessibilityText(richPlainText(this.item.question.stem))
    .id(this.nodeId)
  }
}

// 创建题单弹层（带选题）：题单名称、选择题目（搜索/全选/取消全选/已选 N 题）、创建。
@Component
export struct CreateListSheet {
  @Prop study: Study = emptyStudyForList();
  @Prop sheetHeight: number = 0;
  @Prop sheetWidth: number = 0;
  @Prop bottomInset: number = 0;
  @Prop closing: boolean = false;
  onClose: () => void = () => {
  };
  onClosed: () => void = () => {
  };
  onCreate: (name: string, ids: string[]) => void = () => {
  };
  @State private name: string = '';
  @State private query: string = '';
  @State private selected: string[] = [];

  private matches(): Item[] {
    const q = this.query.trim();
    const result: Item[] = [];
    for (let i = 0; i < this.study.items.length; i++) {
      const item = this.study.items[i];
      if (q.length === 0 || questionMatches(item.question, q)) {
        result.push(item);
      }
    }
    return result;
  }

  private isSelected(id: string): boolean {
    return this.selected.indexOf(id) >= 0;
  }

  private toggleOne(id: string): void {
    if (this.isSelected(id)) {
      this.selected = this.selected.filter((x: string) => x !== id);
    } else {
      this.selected = this.selected.concat([id]);
    }
  }

  private allSelected(): boolean {
    const list = this.matches();
    if (list.length === 0) {
      return false;
    }
    for (let i = 0; i < list.length; i++) {
      if (!this.isSelected(list[i].id)) {
        return false;
      }
    }
    return true;
  }

  private toggleAll(): void {
    const list = this.matches();
    if (list.length === 0) {
      return;
    }
    if (this.allSelected()) {
      const ids = list.map((item: Item): string => item.id);
      this.selected = this.selected.filter((id: string) => ids.indexOf(id) < 0);
    } else {
      const next = this.selected.slice();
      for (let i = 0; i < list.length; i++) {
        if (next.indexOf(list[i].id) < 0) {
          next.push(list[i].id);
        }
      }
      this.selected = next;
    }
  }

  private allLabel(): string {
    return this.allSelected() ? '取消全选' : '全选';
  }

  private canCreate(): boolean {
    return this.name.trim().length > 0;
  }

  private submit(): void {
    if (!this.canCreate()) {
      return;
    }
    this.onCreate(this.name, this.selected);
  }

  build() {
    MiuixSheet({
      title: '创建题单',
      closeLabel: '关闭创建题单',
      sheetHeight: this.sheetHeight,
      sheetWidth: this.sheetWidth,
      bottomInset: this.bottomInset,
      contentUnderBottomInset: true,
      nodeId: 'createListSheet',
      closing: this.closing,
      onClose: () => {
        this.onClose();
      },
      onClosed: () => {
        this.onClosed();
      }
    }) {
      Column({ space: 8 }) {
        Row() {
          MiuixTextField({
            initial: '',
            label: '题单名称',
            nodeId: 'listName',
            onChange: (value: string) => {
              this.name = value;
            }
          })
        }
        .width('100%')
        .padding({ left: MiuixSpacing.pageHorizontal, right: MiuixSpacing.pageHorizontal, top: 4 })
        Text('选择题目')
          .width('100%')
          .fontSize(MiuixTypography.body2.size)
          .fontColor(MiuixColors.onSurfaceVariantSummary)
          .padding({ left: 24, top: 4 })
        Row() {
          MiuixSearchField({
            value: this.query,
            nodeId: 'listSearch',
            onChange: (value: string) => {
              this.query = value;
            },
            onClear: () => {
              this.query = '';
            }
          })
        }
        .width('100%')
        .padding({ left: MiuixSpacing.pageHorizontal, right: MiuixSpacing.pageHorizontal })
        Row() {
          Row() {
            Text(this.allLabel())
              .fontSize(MiuixTypography.body1.size)
              .fontColor(this.matches().length > 0 ? MiuixColors.primary : MiuixColors.disabledOnSurface)
          }
          .height(44)
          .padding({ left: 12, right: 12 })
          .alignItems(VerticalAlign.Center)
          .onClick(() => {
            this.toggleAll();
          })
          .enabled(this.matches().length > 0)
          .accessibilityText(this.allLabel())
          .accessibilityDescription(this.allLabel())
          .id('createListSelectAll')
          Text('已选 ' + this.selected.length.toString() + ' 题')
            .fontSize(MiuixTypography.body2.size)
            .fontColor(MiuixColors.onSurfaceVariantSummary)
          Blank()
          Row() {
            MiuixDialogButton({
              label: '创建',
              role: MiuixButtonRole.Primary,
              isEnabled: this.canCreate(),
              nodeId: 'createListConfirm',
              onTap: () => {
                this.submit();
              }
            })
          }
          .width(LIST_CREATE_BUTTON_WIDTH)
        }
        .width('100%')
        .padding({ left: MiuixSpacing.pageHorizontal, right: MiuixSpacing.pageHorizontal })
        .alignItems(VerticalAlign.Center)
        if (this.matches().length === 0) {
          Text('没找到相关题目')
            .width('100%')
            .fontSize(MiuixTypography.body2.size)
            .fontColor(MiuixColors.onSurfaceVariantSummary)
            .padding(16)
        } else {
          List() {
            ForEach(this.matches(), (item: Item) => {
              ListItem() {
                PickRow({
                  item: item,
                  checked: this.isSelected(item.id),
                  query: this.query,
                  source: this.study.bank.name,
                  nodeId: 'pick_' + item.id,
                  onToggle: () => {
                    this.toggleOne(item.id);
                  }
                })
              }
            }, (item: Item) => item.id + ':' + this.isSelected(item.id).toString() + ':' + this.query + ':' +
              this.study.bank.name)
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: MiuixSpacing.pageHorizontal, right: MiuixSpacing.pageHorizontal })
          .contentEndOffset(this.bottomInset + 8)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
          .id('createListRows')
        }
      }
      .width('100%')
      .height('100%')
    }
  }
}
