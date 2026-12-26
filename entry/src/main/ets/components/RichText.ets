import { LengthMetrics } from '@kit.ArkUI';
import { MiuixAppTokens, MiuixColors, MiuixShape, MiuixSpacing, MiuixTypography } from '../miuix/MiuixTokens';
import { RichBlock, RichBlockKind, RichScript, RichSpan, richBlocks } from '../util/RichTextParser';

const INLINE_CODE_RADIUS: number = 4;
const CODE_BLOCK_PADDING: number = 10;

// 题目/选项/解析富文本：按块渲染，Span 承载加粗、行内代码与上下标；解析/题干支持选择复制。
@Component
export struct RichTextView {
  @Prop @Watch('onSourceChange') source: string = '';
  @Prop fontSize: number = MiuixTypography.main.size;
  @Prop color: ResourceColor = MiuixColors.onSurface;
  @Prop selectable: boolean = false;
  @State private blocks: RichBlock[] = [];

  aboutToAppear(): void {
    this.blocks = richBlocks(this.source);
  }

  onSourceChange(): void {
    this.blocks = richBlocks(this.source);
  }

  private blockFontSize(block: RichBlock): number {
    if (block.kind === RichBlockKind.Heading) {
      return block.headingLevel <= 2 ? MiuixTypography.title4.size : this.fontSize;
    }
    return this.fontSize;
  }

  private spanFontSize(span: RichSpan): number {
    return span.script === RichScript.None ? this.fontSize : this.fontSize * 0.68;
  }

  private spanBaseline(span: RichSpan): number {
    if (span.script === RichScript.Sup) {
      return this.fontSize * 0.36;
    }
    if (span.script === RichScript.Sub) {
      return -this.fontSize * 0.12;
    }
    return 0;
  }

  private copyMode(): CopyOptions {
    return this.selectable ? CopyOptions.LocalDevice : CopyOptions.None;
  }

  private spanKey(span: RichSpan, spanIndex: number): string {
    return spanIndex.toString() + ':' + span.script.toString() + ':' + span.code.toString() + ':' +
      (span.bold ? 'b' : 'n') + ':' + span.text;
  }

  private blockKey(block: RichBlock, blockIndex: number): string {
    let key = blockIndex.toString() + ':' + block.kind.toString() + ':' + block.code;
    for (let i = 0; i < block.spans.length; i++) {
      key += '|' + this.spanKey(block.spans[i], i);
    }
    return key;
  }

  build() {
    Column() {
      ForEach(this.blocks, (block: RichBlock, blockIndex: number) => {
        if (block.kind === RichBlockKind.Code) {
          Text(block.code)
            .width('100%')
            .fontSize(MiuixTypography.body2.size)
            .lineHeight(MiuixTypography.body2.size * 1.45)
            .fontFamily('monospace')
            .fontColor(this.color)
            .padding(CODE_BLOCK_PADDING)
            .backgroundColor(MiuixColors.surfaceContainerHigh)
            .borderRadius(MiuixShape.button)
            .wordBreak(WordBreak.BREAK_ALL)
            .copyOption(this.copyMode())
            .margin({ top: blockIndex > 0 ? MiuixSpacing.cardGap / 2 : 0 })
        } else {
          Text() {
            ForEach(block.spans, (span: RichSpan, spanIndex: number) => {
              if (span.code) {
                Span(span.text)
                  .fontSize(this.fontSize)
                  .fontWeight(span.bold ? FontWeight.Bold : FontWeight.Normal)
                  .fontFamily('monospace')
                  .fontColor(this.color)
                  .textBackgroundStyle({ color: MiuixColors.surfaceContainerHigh, radius: INLINE_CODE_RADIUS })
              } else {
                Span(span.text)
                  .fontSize(this.spanFontSize(span))
                  .fontWeight(span.bold || block.kind === RichBlockKind.Heading ? FontWeight.Bold : FontWeight.Normal)
                  .fontColor(this.color)
                  .baselineOffset(LengthMetrics.vp(this.spanBaseline(span)))
              }
            }, (span: RichSpan, spanIndex: number) => this.spanKey(span, spanIndex))
          }
          .width('100%')
          .fontSize(this.blockFontSize(block))
          .fontColor(this.color)
          .fontWeight(block.kind === RichBlockKind.Heading ? FontWeight.Bold : FontWeight.Normal)
          .lineHeight(this.blockFontSize(block) * MiuixAppTokens.richTextLineHeightMultiplier)
          .copyOption(this.copyMode())
          .margin({ top: blockIndex > 0 ? MiuixSpacing.cardGap / 2 : 0 })
        }
      }, (block: RichBlock, blockIndex: number) => this.blockKey(block, blockIndex))
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
