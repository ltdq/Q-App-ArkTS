import { MiuixAppTokens, MiuixColors, MiuixDurations, MiuixShape, MiuixSizes, MiuixSpacing, MiuixTypography } from '../miuix/MiuixTokens';
import { MiuixCard, MiuixIconButton } from '../miuix/MiuixBasic';
import { MiuixIconName } from '../miuix/MiuixIcons';
import { MIUIX_TRANSPARENT } from '../miuix/MiuixTheme';
import { MIUIX_NAV_DURATION, MiuixNavDefault, MiuixNavDirection, miuixNavCurve } from '../miuix/MiuixNav';
import { Item, Option, Question, Study, questionHeading } from '../model/Models';
import { RichTextView } from './RichText';
import { OptionRow } from './OptionRow';

const LESSON_TOP_PADDING: number = MiuixSizes.topAppBarButton + MiuixSpacing.cardGap;
const LESSON_BOTTOM_CLEARANCE: number = MiuixAppTokens.phoneActionHeight + MiuixSpacing.bottomBarVertical * 2 +
  MiuixSpacing.cardGap * 2;
const TOPIC_STEM_GAP: number = MiuixSpacing.listRowGap;

function correctIndexOf(question: Question): number {
  for (let i = 0; i < question.options.length; i++) {
    if (question.options[i].correct) {
      return i;
    }
  }
  return -1;
}

function letterOf(index: number): string {
  return String.fromCharCode(65 + index);
}

function explanationTitleOf(question: Question, answer: number | null): string {
  if (answer === null) {
    return '';
  }
  const correct = correctIndexOf(question);
  if (correct < 0) {
    return '';
  }
  const correctLetter = letterOf(correct);
  if (answer === -1) {
    return '答案 ' + correctLetter;
  }
  if (answer === correct) {
    return '答对了，答案是 ' + correctLetter;
  }
  return '你选了 ' + letterOf(answer) + '，答案是 ' + correctLetter;
}

// MiuixNav 转场用的旧页静态快照：按旧题/旧作答渲染同款卡片（不滚动、不响应触摸），
// 让旧页在 Push 时向左 1/4 视差淡出、Pop 时向右整宽滑出。
@Component
struct LessonGhost {
  @Prop question: Question | null = null;
  @Prop answer: number | null = null;
  @Prop wide: boolean = false;
  @Prop inset: number = 0;
  @Prop safeTop: number = 0;
  @Prop safeBottom: number = 0;
  @Prop safeLeft: number = 0;
  @Prop safeRight: number = 0;

  build() {
    Column() {
      if (this.question !== null) {
        Column({ space: MiuixSpacing.cardGap }) {
          MiuixCard({
            padTop: MiuixSpacing.cardPaddingTop,
            padBottom: MiuixSpacing.cardPaddingBottom,
            padStart: MiuixSpacing.cardPaddingHorizontal,
            padEnd: MiuixSpacing.cardPaddingHorizontal
          }) {
            Column({ space: TOPIC_STEM_GAP }) {
              Text(questionHeading(this.question))
                .fontSize(MiuixTypography.body2.size)
                .fontWeight(FontWeight.Medium)
                .fontColor(MiuixColors.primary)
                .lineHeight(20)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              RichTextView({
                source: this.question.stem,
                fontSize: MiuixAppTokens.questionStemFontSize,
                color: MiuixColors.onSurface
              })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
          }
          MiuixCard({ padTop: 0, padBottom: 0, padStart: 0, padEnd: 0 }) {
            Column() {
              ForEach(this.question.options, (option: Option, index: number) => {
                if (index > 0) {
                  Row() {
                    Row()
                      .width('100%')
                      .height(MiuixSizes.popupDividerThickness)
                      .backgroundColor(MiuixColors.dividerLine)
                  }
                  .width('100%')
                  .padding({ left: MiuixSpacing.cardPaddingHorizontal, right: MiuixSpacing.cardPaddingHorizontal })
                }
                OptionRow({ option: option, index: index, answer: this.answer })
              }, (option: Option, index: number) => index.toString() + ':' + option.text + ':' +
                (this.answer === null ? 'n' : this.answer.toString()))
            }
            .width('100%')
          }
          if (this.answer !== null) {
            MiuixCard({
              padTop: MiuixSpacing.explanationPadding,
              padBottom: MiuixSpacing.explanationPadding,
              padStart: MiuixSpacing.explanationPadding,
              padEnd: MiuixSpacing.explanationPadding
            }) {
              Column({ space: MiuixSpacing.explanationGap }) {
                Text(explanationTitleOf(this.question, this.answer))
                  .fontSize(MiuixAppTokens.explanationTitleFontSize)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(MiuixColors.primary)
                if (this.question.analysis.trim().length > 0) {
                  RichTextView({
                    source: this.question.analysis,
                    fontSize: MiuixTypography.main.size,
                    color: MiuixColors.onSurface,
                    selectable: false
                  })
                }
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            }
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: MiuixAppTokens.bodyMaxWidth })
        .padding({
          left: MiuixSpacing.pageHorizontal,
          right: MiuixSpacing.pageHorizontal,
          top: LESSON_TOP_PADDING + this.safeTop,
          bottom: LESSON_BOTTOM_CLEARANCE + this.safeBottom
        })
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: this.safeLeft + this.inset, right: this.safeRight })
    .alignItems(HorizontalAlign.Center)
  }
}

// 学习页：顶栏（题库名/书签/目录）+ 题干卡 + 选项卡 + 讲解卡。
// 切题使用原生 MiuixNav（Push：新页从右整宽滑入、旧页快照向左 1/4 视差淡出；Pop 反向），
// 同题内的“查看/收起讲解”与作答走轻量淡入/展开动画。
@Component
export struct LessonPage {
  @Prop @Watch('onStudyChange') study: Study | null = null;
  @Prop wide: boolean = false;
  @Prop inset: number = 0;
  @Prop titleOffset: number = 0;
  @Prop locked: boolean = false;
  @Prop safeTop: number = 0;
  @Prop safeBottom: number = 0;
  @Prop safeLeft: number = 0;
  @Prop safeRight: number = 0;
  @Prop viewportWidth: number = 0;
  @Prop hideTitle: boolean = false;
  @Prop hideStem: boolean = false;
  @Prop suppressNav: boolean = false;
  onBookmark: () => void = () => {
  };
  onDirectory: () => void = () => {
  };
  onRespond: (index: number) => void = () => {
  };
  @State private scrolled: boolean = false;
  @State private explainAnim: number = 1;
  @State private ghostActive: boolean = false;
  @State private ghostQuestion: Question | null = null;
  @State private ghostAnswer: number | null = null;
  @State private navProgress: number = 1;
  @State private navDirection: number = 1;
  @State private navAnimating: boolean = false;
  private scroller: Scroller = new Scroller();
  private lastItemId: string = '';
  private lastPosition: number = 0;
  private lastItemCount: number = 0;
  private lastBankId: string = '';
  private lastAnswer: number | null = null;
  private lastQuestion: Question | null = null;
  private initialized: boolean = false;
  private navSeq: number = 0;

  aboutToAppear(): void {
    this.captureState();
    this.initialized = this.study !== null;
    this.explainAnim = 1;
    this.navProgress = 1;
    this.navDirection = 1;
    this.ghostActive = false;
    this.ghostQuestion = null;
  }

  private captureState(): void {
    const item = this.currentItem();
    const study = this.study;
    this.lastItemId = item === null ? '' : item.id;
    this.lastPosition = study === null ? 0 : study.position;
    this.lastItemCount = study === null ? 0 : study.items.length;
    this.lastBankId = study === null ? '' : study.bank.id;
    this.lastAnswer = study === null ? null : study.answer;
    this.lastQuestion = this.currentQuestion();
  }

  onStudyChange(): void {
    const item = this.currentItem();
    const study = this.study;
    if (item === null || study === null) {
      this.lastItemId = '';
      this.initialized = false;
      this.ghostActive = false;
      this.ghostQuestion = null;
      return;
    }
    const answer = study.answer;
    if (!this.initialized) {
      this.initialized = true;
      this.captureState();
      this.explainAnim = 1;
      this.navProgress = 1;
      this.navDirection = 1;
      this.ghostActive = false;
      this.ghostQuestion = null;
      return;
    }
    const itemChanged = item.id !== this.lastItemId;
    if (itemChanged) {
      const previousQuestion = this.lastQuestion;
      const previousAnswer = this.lastAnswer;
      const forward = study.bank.id !== this.lastBankId || study.position > this.lastPosition ||
        (this.lastPosition === this.lastItemCount - 1 && study.position === 0 && study.items.length > 1);
      this.scroller.scrollEdge(Edge.Top);
      if (this.suppressNav || previousQuestion === null) {
        // 来自题库页的打开/切库由上层页面 MiuixNav + 共享元素飞行负责，内容不再叠加一次内部转场；
        // 同理，同一题库内从搜索结果打开时也直接呈现，避免双层滑动。
        this.navSeq++;
        this.ghostActive = false;
        this.ghostQuestion = null;
        this.navDirection = 1;
        this.navProgress = 1;
        this.navAnimating = false;
        this.explainAnim = answer !== null ? 1 : 0;
      } else {
        this.ghostQuestion = previousQuestion;
        this.ghostAnswer = previousAnswer;
        this.ghostActive = true;
        this.navDirection = forward ? 1 : -1;
        this.navProgress = 0;
        this.explainAnim = answer !== null ? 0 : 0;
        this.navAnimating = true;
        const seq = ++this.navSeq;
        setTimeout(() => {
          if (seq !== this.navSeq) {
            return;
          }
          this.getUIContext().animateTo({
            duration: MIUIX_NAV_DURATION,
            curve: miuixNavCurve(),
            onFinish: () => {
              if (seq !== this.navSeq) {
                return;
              }
              this.ghostActive = false;
              this.ghostQuestion = null;
              this.navAnimating = false;
            }
          }, () => {
            this.navProgress = 1;
          });
        }, 0);
      }
    } else if (answer !== null && this.lastAnswer === null) {
      this.explainAnim = 0;
      setTimeout(() => {
        this.getUIContext().animateTo({
          duration: MiuixDurations.sheetAnswered,
          curve: Curve.EaseOut
        }, () => {
          this.explainAnim = 1;
        });
      }, 0);
    } else if (answer !== null) {
      this.explainAnim = 1;
    }
    this.lastItemId = item.id;
    this.lastPosition = study.position;
    this.lastItemCount = study.items.length;
    this.lastBankId = study.bank.id;
    this.lastAnswer = answer;
    this.lastQuestion = this.currentQuestion();
  }

  private currentItem(): Item | null {
    const study = this.study;
    if (study === null || study.items.length === 0) {
      return null;
    }
    return study.items[study.position];
  }

  private currentQuestion(): Question | null {
    const item = this.currentItem();
    return item === null ? null : item.question;
  }

  private currentAnswer(): number | null {
    return this.study === null ? null : this.study.answer;
  }

  private topicText(): string {
    const question = this.currentQuestion();
    return question === null ? '' : questionHeading(question);
  }

  private stemText(): string {
    const question = this.currentQuestion();
    return question === null ? '' : question.stem;
  }

  private analysisText(): string {
    const question = this.currentQuestion();
    return question === null ? '' : question.analysis;
  }

  private optionList(): Option[] {
    const question = this.currentQuestion();
    return question === null ? [] : question.options;
  }

  private bankName(): string {
    return this.study === null ? '' : this.study.bank.name;
  }

  private isSaved(): boolean {
    const item = this.currentItem();
    return item !== null && item.listIds.size > 0;
  }

  private currentItemId(): string {
    const item = this.currentItem();
    return item === null ? '' : item.id;
  }

  private answerKey(): string {
    const answer = this.currentAnswer();
    return answer === null ? 'none' : answer.toString();
  }

  private explanationTitle(): string {
    const question = this.currentQuestion();
    return question === null ? '' : explanationTitleOf(question, this.currentAnswer());
  }

  private slideWidth(): number {
    return this.viewportWidth > 0 ? this.viewportWidth : 360;
  }

  private contentX(): number {
    if (this.navDirection >= 0) {
      return MiuixNavDefault.topX(this.slideWidth(), this.navProgress, MiuixNavDirection.Push);
    }
    return MiuixNavDefault.coveredX(this.slideWidth(), this.navProgress, MiuixNavDirection.Pop);
  }

  private contentOpacity(): number {
    return this.navDirection >= 0 ? 1 :
      MiuixNavDefault.coveredOpacity(this.navProgress, MiuixNavDirection.Pop);
  }

  private ghostX(): number {
    if (this.navDirection >= 0) {
      return MiuixNavDefault.coveredX(this.slideWidth(), this.navProgress, MiuixNavDirection.Push);
    }
    return MiuixNavDefault.topX(this.slideWidth(), this.navProgress, MiuixNavDirection.Pop);
  }

  private ghostOpacity(): number {
    return this.navDirection >= 0 ?
      MiuixNavDefault.coveredOpacity(this.navProgress, MiuixNavDirection.Push) : 1;
  }

  @Builder
  topBar() {
    Row() {
      Text(this.bankName())
        .layoutWeight(1)
        .fontSize(MiuixTypography.title3.size)
        .fontWeight(FontWeight.Medium)
        .fontColor(MiuixColors.onSurface)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .opacity(this.hideTitle ? 0 : 1)
        .id('lessonTitle')
      Row({ space: 8 }) {
        MiuixIconButton({
          icon: this.isSaved() ? MiuixIconName.BookmarkFilled : MiuixIconName.Bookmark,
          label: this.isSaved() ? '管理收藏' : '收藏本题',
          buttonSize: MiuixSizes.topAppBarButton,
          iconSize: 23,
          glass: false,
          color: this.isSaved() ? MiuixColors.primary : MiuixColors.onSurface,
          nodeId: 'bookmarkButton',
          onTap: () => {
            this.onBookmark();
          }
        })
        MiuixIconButton({
          icon: MiuixIconName.Grid,
          label: '题目目录',
          buttonSize: MiuixSizes.topAppBarButton,
          iconSize: 25,
          glass: false,
          color: MiuixColors.onSurface,
          nodeId: 'directoryButton',
          onTap: () => {
            this.onDirectory();
          }
        })
      }
    }
    .width('100%')
    .height(MiuixSizes.topAppBarButton + this.safeTop)
    .padding({
      left: this.safeLeft + MiuixSpacing.topBarHorizontal + (this.wide ? this.titleOffset : 0),
      right: this.safeRight + MiuixSpacing.topBarHorizontal,
      top: this.safeTop
    })
    .alignItems(VerticalAlign.Center)
    .backgroundColor(this.scrolled ? MiuixColors.barFill : MIUIX_TRANSPARENT)
    .backdropBlur(this.scrolled ? 24 : 0)
    .hitTestBehavior(HitTestMode.Transparent)
    .zIndex(3)
  }

  @Builder
  questionCard() {
    MiuixCard({
      padTop: MiuixSpacing.cardPaddingTop,
      padBottom: MiuixSpacing.cardPaddingBottom,
      padStart: MiuixSpacing.cardPaddingHorizontal,
      padEnd: MiuixSpacing.cardPaddingHorizontal,
      nodeId: 'questionCard'
    }) {
      Column({ space: TOPIC_STEM_GAP }) {
        Text(this.topicText())
          .fontSize(MiuixTypography.body2.size)
          .fontWeight(FontWeight.Medium)
          .fontColor(MiuixColors.primary)
          .lineHeight(20)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .id('questionTopic')
        Row() {
          RichTextView({
            source: this.stemText(),
            fontSize: MiuixAppTokens.questionStemFontSize,
            color: MiuixColors.onSurface
          })
        }
        .width('100%')
        .opacity(this.hideStem ? 0 : 1)
        .id('questionStem')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  optionsCard() {
    MiuixCard({ padTop: 0, padBottom: 0, padStart: 0, padEnd: 0, nodeId: 'optionsCard' }) {
      Column() {
        ForEach(this.optionList(), (option: Option, index: number) => {
          if (index > 0) {
            Row() {
              Row()
                .width('100%')
                .height(MiuixSizes.popupDividerThickness)
                .backgroundColor(MiuixColors.dividerLine)
            }
            .width('100%')
            .padding({ left: MiuixSpacing.cardPaddingHorizontal, right: MiuixSpacing.cardPaddingHorizontal })
          }
          OptionRow({
            option: option,
            index: index,
            answer: this.currentAnswer(),
            onSelect: () => {
              this.onRespond(index);
            }
          })
        }, (option: Option, index: number) => this.currentItemId() + ':' + index.toString() + ':' + option.text + ':' +
          option.correct.toString() + ':' + this.answerKey())
      }
      .width('100%')
    }
  }

  @Builder
  explanationCard() {
    Row() {
      MiuixCard({
        padTop: MiuixSpacing.explanationPadding,
        padBottom: MiuixSpacing.explanationPadding,
        padStart: MiuixSpacing.explanationPadding,
        padEnd: MiuixSpacing.explanationPadding
      }) {
        Column({ space: MiuixSpacing.explanationGap }) {
          Text(this.explanationTitle())
            .fontSize(MiuixAppTokens.explanationTitleFontSize)
            .fontWeight(FontWeight.Medium)
            .fontColor(MiuixColors.primary)
            .id('explanationTitle')
          if (this.analysisText().trim().length > 0) {
            RichTextView({
              source: this.analysisText(),
              fontSize: MiuixTypography.main.size,
              color: MiuixColors.onSurface,
              selectable: true
            })
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
    }
    .width('100%')
    .id('explanation')
    .opacity(this.explainAnim)
    .translate({ y: (1 - this.explainAnim) * 12 })
  }

  @Builder
  contentLayer() {
    Scroll(this.scroller) {
      Column() {
        Column({ space: MiuixSpacing.cardGap }) {
          this.questionCard()
          this.optionsCard()
          if (this.currentAnswer() !== null) {
            this.explanationCard()
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: MiuixAppTokens.bodyMaxWidth })
        .padding({
          left: MiuixSpacing.pageHorizontal,
          right: MiuixSpacing.pageHorizontal,
          top: LESSON_TOP_PADDING + this.safeTop,
          bottom: LESSON_BOTTOM_CLEARANCE + this.safeBottom
        })
      }
      .width('100%')
      .padding({ left: this.safeLeft + this.inset, right: this.safeRight })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .enableScrollInteraction(!this.locked)
    .onDidScroll(() => {
      const y = this.scroller.currentOffset().yOffset;
      const scrolled = y > 1;
      if (scrolled !== this.scrolled) {
        this.scrolled = scrolled;
      }
    })
    .id('lessonScroll')
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.ghostActive && this.ghostQuestion !== null) {
        Stack() {
          LessonGhost({
            question: this.ghostQuestion,
            answer: this.ghostAnswer,
            wide: this.wide,
            inset: this.inset,
            safeTop: this.safeTop,
            safeBottom: this.safeBottom,
            safeLeft: this.safeLeft,
            safeRight: this.safeRight
          })
        }
        .width('100%')
        .height('100%')
        .backgroundColor(MiuixColors.surface)
        .translate({ x: this.ghostX() })
        .opacity(this.ghostOpacity())
        .zIndex(this.navDirection < 0 ? 2 : 1)
        .hitTestBehavior(HitTestMode.None)
        .id('lessonGhost')
      }
      Stack() {
        this.contentLayer()
      }
      .width('100%')
      .height('100%')
      .backgroundColor(MiuixColors.surface)
      .translate({ x: this.contentX() })
      .opacity(this.contentOpacity())
      .zIndex(this.navDirection >= 0 ? 2 : 1)
      .hitTestBehavior(this.navAnimating ? HitTestMode.None : HitTestMode.Default)
      this.topBar()
    }
    .width('100%')
    .height('100%')
    .clip(true)
  }
}
