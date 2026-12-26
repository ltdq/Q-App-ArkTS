import { MiuixAppTokens, MiuixColors, MiuixDurations, MiuixGlass, MiuixShape, MiuixSizes, MiuixSpacing, MiuixTypography } from '../miuix/MiuixTokens';
import { MiuixCard, MiuixIconButton } from '../miuix/MiuixBasic';
import { MiuixIconName } from '../miuix/MiuixIcons';
import { MIUIX_TRANSPARENT, clampNumber } from '../miuix/MiuixTheme';
import { MiuixNavDirection, MiuixNavParallel, miuixNavQuestionCurve } from '../miuix/MiuixNav';
import { Item, Option, Question, Study, questionHeading } from '../model/Models';
import { RectVp } from '../util/Geometry';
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
// 切题使用平行式翻页（对齐 Kotlin AnimatedContent）：新旧页同时整宽反向移动、无重叠/视差/淡出；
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
  @Prop hideFace: boolean = false;
  @Prop hideCard: boolean = false;
  // 目录打开 1→0 / 关闭 0→1：选项/解析按 Kotlin cards 进度渐隐（Linear tween 由 Index 驱动）。
  @Prop cardsProgress: number = 1;
  @Prop suppressNav: boolean = false;
  onFaceRect: (rect: RectVp) => void = () => {
  };
  onCardRect: (rect: RectVp) => void = () => {
  };
  onTitleRect: (rect: RectVp) => void = () => {
  };
  onBookmark: () => void = () => {
  };
  onDirectory: () => void = () => {
  };
  onRespond: (index: number) => void = () => {
  };
  @State private scrolled: boolean = false;
  @State private explainAnim: number = 1;
  @State private displayedAnswer: number | null = null;
  @State private ghostActive: boolean = false;
  @State private ghostQuestion: Question | null = null;
  @State private ghostAnswer: number | null = null;
  @State private navProgress: number = 1;
  @State private navDirectionSign: number = 1;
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
  private explainSeq: number = 0;

  aboutToAppear(): void {
    this.captureState();
    this.initialized = this.study !== null;
    this.displayedAnswer = this.currentAnswer();
    this.explainAnim = this.displayedAnswer !== null ? 1 : 0;
    this.navProgress = 1;
    this.navDirectionSign = 1;
    this.ghostActive = false;
    this.ghostQuestion = null;
  }

  // 讲解收起：先把卡片的 1→0 动画播完（200ms Linear，对齐 Kotlin popupMorphBlur），结束后再移除卡片。
  private showExplanation(answer: number): void {
    const seq = ++this.explainSeq;
    const already = this.displayedAnswer !== null;
    this.displayedAnswer = answer;
    if (!already) {
      this.explainAnim = 0;
      setTimeout(() => {
        if (seq !== this.explainSeq) {
          return;
        }
        this.getUIContext().animateTo({
          duration: MiuixDurations.popupMorphBlur,
          curve: Curve.Linear
        }, () => {
          this.explainAnim = 1;
        });
      }, 0);
      return;
    }
    this.getUIContext().animateTo({
      duration: MiuixDurations.popupMorphBlur,
      curve: Curve.Linear
    }, () => {
      this.explainAnim = 1;
    });
  }

  private hideExplanation(): void {
    if (this.displayedAnswer === null) {
      return;
    }
    const seq = ++this.explainSeq;
    this.getUIContext().animateTo({
      duration: MiuixDurations.popupMorphBlur,
      curve: Curve.Linear,
      onFinish: () => {
        if (seq !== this.explainSeq) {
          return;
        }
        this.displayedAnswer = null;
        this.explainAnim = 0;
      }
    }, () => {
      this.explainAnim = 0;
    });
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
      this.explainSeq++;
      this.displayedAnswer = null;
      this.explainAnim = 0;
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
      this.displayedAnswer = answer;
      this.explainAnim = answer !== null ? 1 : 0;
      this.navProgress = 1;
      this.navDirectionSign = 1;
      this.ghostActive = false;
      this.ghostQuestion = null;
      return;
    }
    const itemChanged = item.id !== this.lastItemId;
    if (itemChanged) {
      this.explainSeq++;
      this.displayedAnswer = answer;
      this.explainAnim = answer !== null ? 1 : 0;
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
        this.navDirectionSign = 1;
        this.navProgress = 1;
        this.navAnimating = false;
      } else {
        this.ghostQuestion = previousQuestion;
        this.ghostAnswer = previousAnswer;
        this.ghostActive = true;
        this.navDirectionSign = forward ? 1 : -1;
        this.navProgress = 0;
        this.navAnimating = true;
        const seq = ++this.navSeq;
        setTimeout(() => {
          if (seq !== this.navSeq) {
            return;
          }
          this.getUIContext().animateTo({
            curve: miuixNavQuestionCurve(),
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
      this.showExplanation(answer);
    } else if (answer === null && this.lastAnswer !== null) {
      // 保持讲解卡片在 displayedAnswer 中渲染，让 1→0 的收起动画播完再卸载。
      this.hideExplanation();
    } else if (answer !== null) {
      this.displayedAnswer = answer;
      if (this.explainAnim < 1) {
        this.showExplanation(answer);
      }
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

  private hasExplanationCard(): boolean {
    return this.currentAnswer() !== null;
  }

  private optionsEnd(): number {
    return this.hasExplanationCard() ? 0.73 : 1;
  }

  private optionsCardAlpha(): number {
    return clampNumber(this.cardsProgress / (this.optionsEnd() * 0.55), 0, 1);
  }

  private optionRowAlpha(index: number): number {
    const count = this.optionList().length;
    const start = count <= 1 ? 0 : 0.43 * index / (count - 1);
    return clampNumber((this.cardsProgress / this.optionsEnd() - start) / 0.57, 0, 1);
  }

  private explanationCardsAlpha(): number {
    return clampNumber((this.cardsProgress - 0.52) / 0.48, 0, 1);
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
    return question === null || this.displayedAnswer === null ? '' : explanationTitleOf(question, this.displayedAnswer);
  }

  private slideWidth(): number {
    return this.viewportWidth > 0 ? this.viewportWidth : 360;
  }

  private navDirection(): MiuixNavDirection {
    return this.navDirectionSign >= 0 ? MiuixNavDirection.Push : MiuixNavDirection.Pop;
  }

  private contentX(): number {
    return MiuixNavParallel.incomingX(this.slideWidth(), this.navProgress, this.navDirection());
  }

  private ghostX(): number {
    return MiuixNavParallel.outgoingX(this.slideWidth(), this.navProgress, this.navDirection());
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
        .onAreaChange((oldValue: Area, newValue: Area) => {
          const x = typeof newValue.globalPosition.x === 'number' ? newValue.globalPosition.x : 0;
          const y = typeof newValue.globalPosition.y === 'number' ? newValue.globalPosition.y : 0;
          const w = typeof newValue.width === 'number' ? newValue.width : 0;
          const h = typeof newValue.height === 'number' ? newValue.height : 0;
          if (w > 0 && h > 0) {
            this.onTitleRect(new RectVp(x, y, w, h));
          }
        })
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
    .backdropBlur(this.scrolled ? MiuixGlass.materialBlurActionBarLight : 0)
    .hitTestBehavior(HitTestMode.Transparent)
    .zIndex(3)
  }

  @Builder
  questionCard() {
    Column() {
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
            .opacity(this.hideFace ? 0 : 1)
            .id('questionTopic')
          Row() {
            RichTextView({
              source: this.stemText(),
              fontSize: MiuixAppTokens.questionStemFontSize,
              color: MiuixColors.onSurface
            })
          }
          .width('100%')
          .opacity(this.hideFace || this.hideStem ? 0 : 1)
          .id('questionStem')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .onAreaChange((oldValue: Area, newValue: Area) => {
          const x = typeof newValue.globalPosition.x === 'number' ? newValue.globalPosition.x : 0;
          const y = typeof newValue.globalPosition.y === 'number' ? newValue.globalPosition.y : 0;
          const w = typeof newValue.width === 'number' ? newValue.width : 0;
          const h = typeof newValue.height === 'number' ? newValue.height : 0;
          if (w > 0 && h > 0) {
            this.onFaceRect(new RectVp(x, y, w, h));
          }
        })
        .id('questionFace')
      }
    }
    .width('100%')
    .opacity(this.hideCard ? 0 : 1)
    .onAreaChange((oldValue: Area, newValue: Area) => {
      const x = typeof newValue.globalPosition.x === 'number' ? newValue.globalPosition.x : 0;
      const y = typeof newValue.globalPosition.y === 'number' ? newValue.globalPosition.y : 0;
      const w = typeof newValue.width === 'number' ? newValue.width : 0;
      const h = typeof newValue.height === 'number' ? newValue.height : 0;
      if (w > 0 && h > 0) {
        this.onCardRect(new RectVp(x, y, w, h));
      }
    })
    .id('questionCardWrap')
  }

  @Builder
  optionsCard() {
    Row() {
      MiuixCard({ padTop: 0, padBottom: 0, padStart: 0, padEnd: 0, nodeId: 'optionsCard' }) {
        Column() {
          ForEach(this.optionList(), (option: Option, index: number) => {
            Column() {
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
            }
            .width('100%')
            .opacity(this.optionRowAlpha(index))
          }, (option: Option, index: number) => this.currentItemId() + ':' + index.toString() + ':' + option.text + ':' +
            option.correct.toString() + ':' + this.answerKey())
        }
        .width('100%')
      }
    }
    .width('100%')
    .opacity(this.optionsCardAlpha())
    .id('optionsCardWrap')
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
    .opacity(this.explainAnim * this.explanationCardsAlpha())
    .translate({ y: (1 - this.explainAnim) * 12 })
  }

  @Builder
  contentLayer() {
    Scroll(this.scroller) {
      Column() {
        Column({ space: MiuixSpacing.cardGap }) {
          this.questionCard()
          this.optionsCard()
          if (this.displayedAnswer !== null) {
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
        .zIndex(1)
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
      .zIndex(2)
      .hitTestBehavior(this.navAnimating ? HitTestMode.None : HitTestMode.Default)
      this.topBar()
    }
    .width('100%')
    .height('100%')
    .clip(true)
  }
}
