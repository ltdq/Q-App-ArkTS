// 题库文本的轻量 Markdown/LaTeX 解析：段落、换行、加粗、行内代码、围栏代码、标题、列表符号、
// 行内 $...$ / $$...$$ 公式。公式转换为 Unicode 上下标 + 文本（无法映射的上下标保留为 script span 由渲染层缩小上/下移）。
// 不追求完整 Markdown/KaTeX 语法，但保证原始 **、$、反引号不裸露，且解析结果按源字符串缓存。

export enum RichScript {
  None,
  Sup,
  Sub
}

export enum RichBlockKind {
  Paragraph,
  Code,
  Heading
}

export class RichSpan {
  text: string;
  bold: boolean;
  code: boolean;
  script: RichScript;

  constructor(text: string, bold: boolean = false, code: boolean = false, script: RichScript = RichScript.None) {
    this.text = text;
    this.bold = bold;
    this.code = code;
    this.script = script;
  }
}

export class RichBlock {
  kind: RichBlockKind;
  spans: RichSpan[];
  code: string;
  headingLevel: number;

  constructor(kind: RichBlockKind, spans: RichSpan[], code: string = '', headingLevel: number = 0) {
    this.kind = kind;
    this.spans = spans;
    this.code = code;
    this.headingLevel = headingLevel;
  }
}

class HeadingInfo {
  level: number;
  text: string;

  constructor(level: number, text: string) {
    this.level = level;
    this.text = text;
  }
}

class LatexGroup {
  content: string;
  next: number;

  constructor(content: string, next: number) {
    this.content = content;
    this.next = next;
  }
}

const SUP_CHARS: string = '0123456789-+=()abcdefghijklmnoprstuvwxyz';
const SUP_GLYPHS: string = '⁰¹²³⁴⁵⁶⁷⁸⁹⁻⁺⁼⁽⁾ᵃᵇᶜᵈᵉᶠᵍʰⁱʲᵏˡᵐⁿᵒᵖʳˢᵗᵘᵛʷˣʸᶻ';
const SUB_CHARS: string = '0123456789-+=()aehijklmnoprstuvx';
const SUB_GLYPHS: string = '₀₁₂₃₄₅₆₇₈₉₋₊₌₍₎ₐₑₕᵢⱼₖₗₘₙₒₚᵣₛₜᵤᵥₓ';

function appendText(spans: RichSpan[], text: string, bold: boolean, code: boolean, script: RichScript): void {
  if (text.length === 0) {
    return;
  }
  if (spans.length > 0) {
    const last = spans[spans.length - 1];
    if (last.bold === bold && last.code === code && last.script === script) {
      last.text += text;
      return;
    }
  }
  spans.push(new RichSpan(text, bold, code, script));
}

function headingOf(line: string): HeadingInfo | null {
  let level = 0;
  while (level < line.length && level < 6 && line.charAt(level) === '#') {
    level++;
  }
  if (level > 0 && level < line.length && line.charAt(level) === ' ') {
    return new HeadingInfo(level, line.substring(level + 1).trim());
  }
  return null;
}

function normalizeLinePrefix(line: string): string {
  const trimmed = line.trim();
  if (trimmed.indexOf('> ') === 0) {
    return trimmed.substring(2);
  }
  if (trimmed.indexOf('- ') === 0 || trimmed.indexOf('* ') === 0 || trimmed.indexOf('+ ') === 0) {
    return '• ' + trimmed.substring(2);
  }
  return line;
}

function flushParagraph(blocks: RichBlock[], paraLines: string[]): void {
  if (paraLines.length === 0) {
    return;
  }
  const source = paraLines.join('\n');
  const spans: RichSpan[] = [];
  parseInlineInto(source, false, spans);
  if (spans.length > 0) {
    blocks.push(new RichBlock(RichBlockKind.Paragraph, spans));
  }
}

export function parseRichText(source: string): RichBlock[] {
  const blocks: RichBlock[] = [];
  const lines: string[] = source.replace(/\r\n?/g, '\n').split('\n');
  let inFence = false;
  let fenceLines: string[] = [];
  let paraLines: string[] = [];
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    const trimmed = line.trim();
    if (inFence) {
      if (trimmed.indexOf('```') === 0) {
        blocks.push(new RichBlock(RichBlockKind.Code, [], fenceLines.join('\n')));
        fenceLines = [];
        inFence = false;
      } else {
        fenceLines.push(line);
      }
      continue;
    }
    if (trimmed.indexOf('```') === 0) {
      flushParagraph(blocks, paraLines);
      paraLines = [];
      inFence = true;
      continue;
    }
    if (trimmed.length === 0) {
      flushParagraph(blocks, paraLines);
      paraLines = [];
      continue;
    }
    const heading = headingOf(trimmed);
    if (heading !== null) {
      flushParagraph(blocks, paraLines);
      paraLines = [];
      const spans: RichSpan[] = [];
      parseInlineInto(heading.text, true, spans);
      blocks.push(new RichBlock(RichBlockKind.Heading, spans, '', heading.level));
      continue;
    }
    paraLines.push(normalizeLinePrefix(line));
  }
  if (inFence && fenceLines.length > 0) {
    blocks.push(new RichBlock(RichBlockKind.Code, [], fenceLines.join('\n')));
  }
  flushParagraph(blocks, paraLines);
  return blocks;
}

function parseInlineInto(source: string, bold: boolean, spans: RichSpan[]): void {
  let i = 0;
  while (i < source.length) {
    const ch = source.charAt(i);
    if (ch === '*' && source.charAt(i + 1) === '*') {
      const end = source.indexOf('**', i + 2);
      if (end !== -1) {
        parseInlineInto(source.substring(i + 2, end), true, spans);
        i = end + 2;
        continue;
      }
    }
    if (ch === '_' && source.charAt(i + 1) === '_') {
      const end = source.indexOf('__', i + 2);
      if (end !== -1) {
        parseInlineInto(source.substring(i + 2, end), true, spans);
        i = end + 2;
        continue;
      }
    }
    if (ch === '`') {
      const end = source.indexOf('`', i + 1);
      if (end !== -1) {
        appendText(spans, source.substring(i + 1, end), bold, true, RichScript.None);
        i = end + 1;
        continue;
      }
    }
    if (ch === '$') {
      if (source.charAt(i + 1) === '$') {
        const end = source.indexOf('$$', i + 2);
        if (end !== -1) {
          parseLatexRange(source.substring(i + 2, end).trim(), 0, false, bold, RichScript.None, spans);
          i = end + 2;
          continue;
        }
      }
      const end = findClosingDollar(source, i + 1);
      if (end !== -1) {
        parseLatexRange(source.substring(i + 1, end).trim(), 0, false, bold, RichScript.None, spans);
        i = end + 1;
        continue;
      }
    }
    appendText(spans, ch, bold, false, RichScript.None);
    i++;
  }
}

function findClosingDollar(source: string, start: number): number {
  let i = start;
  while (i < source.length) {
    const ch = source.charAt(i);
    if (ch === '\\') {
      i += 2;
      continue;
    }
    if (ch === '$') {
      if (source.charAt(i + 1) === '$') {
        i += 2;
        continue;
      }
      return i;
    }
    i++;
  }
  return -1;
}

function findMatchingBrace(source: string, open: number): number {
  let depth = 0;
  for (let i = open; i < source.length; i++) {
    const ch = source.charAt(i);
    if (ch === '\\') {
      i++;
      continue;
    }
    if (ch === '{') {
      depth++;
    } else if (ch === '}') {
      depth--;
      if (depth === 0) {
        return i;
      }
    }
  }
  return -1;
}

function skipSpaces(source: string, start: number): number {
  let i = start;
  while (i < source.length && source.charAt(i) === ' ') {
    i++;
  }
  return i;
}

function extractGroup(source: string, start: number): LatexGroup {
  const i = skipSpaces(source, start);
  if (i >= source.length) {
    return new LatexGroup('', source.length);
  }
  if (source.charAt(i) === '{') {
    const close = findMatchingBrace(source, i);
    if (close === -1) {
      return new LatexGroup(source.substring(i + 1), source.length);
    }
    return new LatexGroup(source.substring(i + 1, close), close + 1);
  }
  // 无花括号时按单个 token 处理：命令或单字符
  if (source.charAt(i) === '\\') {
    let j = i + 1;
    while (j < source.length && isLetter(source.charAt(j))) {
      j++;
    }
    if (j === i + 1) {
      j = Math.min(i + 2, source.length);
    }
    return new LatexGroup(source.substring(i, j), j);
  }
  return new LatexGroup(source.charAt(i), i + 1);
}

function isLetter(ch: string): boolean {
  return (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z');
}

function fractionNeedsParens(raw: string): boolean {
  const trimmed = raw.trim();
  if (trimmed.length === 0) {
    return false;
  }
  for (let i = 0; i < trimmed.length; i++) {
    const ch = trimmed.charAt(i);
    if (ch === ' ' || ch === '+' || ch === '-' || ch === '=' || ch === '(' || ch === ')' || ch === '\\') {
      return true;
    }
  }
  return false;
}

function symbolFor(name: string): string | null {
  switch (name) {
    case 'times':
      return '×';
    case 'div':
      return '÷';
    case 'pm':
      return '±';
    case 'mp':
      return '∓';
    case 'le':
    case 'leq':
      return '≤';
    case 'ge':
    case 'geq':
      return '≥';
    case 'ne':
    case 'neq':
      return '≠';
    case 'approx':
      return '≈';
    case 'cdot':
      return '·';
    case 'ldots':
    case 'dots':
    case 'cdots':
      return '…';
    case 'infty':
      return '∞';
    case 'pi':
      return 'π';
    case 'alpha':
      return 'α';
    case 'beta':
      return 'β';
    case 'gamma':
      return 'γ';
    case 'delta':
      return 'δ';
    case 'Delta':
      return 'Δ';
    case 'theta':
      return 'θ';
    case 'lambda':
      return 'λ';
    case 'mu':
      return 'μ';
    case 'sigma':
      return 'σ';
    case 'omega':
      return 'ω';
    case 'Omega':
      return 'Ω';
    case 'sum':
      return '∑';
    case 'prod':
      return '∏';
    case 'int':
      return '∫';
    case 'to':
    case 'rightarrow':
      return '→';
    case 'leftarrow':
      return '←';
    case 'in':
      return '∈';
    case 'notin':
      return '∉';
    case 'subset':
      return '⊂';
    case 'cup':
      return '∪';
    case 'cap':
      return '∩';
    case 'quad':
    case 'qquad':
      return ' ';
    default:
      return null;
  }
}

function handleLatexCommand(name: string, source: string, after: number, bold: boolean, script: RichScript,
  spans: RichSpan[]): number {
  if (name === 'frac' || name === 'dfrac' || name === 'tfrac') {
    const numGroup = extractGroup(source, after);
    const denGroup = extractGroup(source, numGroup.next);
    const parenNum = fractionNeedsParens(numGroup.content);
    const parenDen = fractionNeedsParens(denGroup.content);
    if (parenNum) {
      appendText(spans, '(', bold, false, script);
    }
    parseLatexRange(numGroup.content, 0, false, bold, script, spans);
    if (parenNum) {
      appendText(spans, ')', bold, false, script);
    }
    appendText(spans, '/', bold, false, script);
    if (parenDen) {
      appendText(spans, '(', bold, false, script);
    }
    parseLatexRange(denGroup.content, 0, false, bold, script, spans);
    if (parenDen) {
      appendText(spans, ')', bold, false, script);
    }
    return denGroup.next;
  }
  if (name === 'text' || name === 'mathrm' || name === 'mathbf' || name === 'operatorname' || name === 'mbox' ||
    name === 'mathit') {
    const idx = skipSpaces(source, after);
    if (idx < source.length && source.charAt(idx) === '{') {
      const group = extractGroup(source, idx);
      appendText(spans, group.content.replace(/\n/g, ' '), bold || name === 'mathbf', false, script);
      return group.next;
    }
    return after;
  }
  if (name === 'sqrt') {
    const idx = skipSpaces(source, after);
    if (idx < source.length && source.charAt(idx) === '{') {
      const group = extractGroup(source, idx);
      appendText(spans, '√', bold, false, script);
      const complex = fractionNeedsParens(group.content) || group.content.length > 1;
      if (complex) {
        appendText(spans, '(', bold, false, script);
      }
      parseLatexRange(group.content, 0, false, bold, script, spans);
      if (complex) {
        appendText(spans, ')', bold, false, script);
      }
      return group.next;
    }
    appendText(spans, '√', bold, false, script);
    return after;
  }
  const symbol = symbolFor(name);
  if (symbol !== null) {
    appendText(spans, symbol, bold, false, script);
    return after;
  }
  if (name === 'left' || name === 'right' || name === 'big' || name === 'Big' || name === 'bigl' || name === 'bigr' ||
    name === 'displaystyle' || name === 'limits' || name === 'nolimits') {
    return after;
  }
  if (!isLetter(name)) {
    if (name === ',' || name === ';' || name === ':' || name === '!' || name === '\\' || name === ' ') {
      appendText(spans, ' ', bold, false, script);
    } else if (name === '%' || name === '{' || name === '}' || name === '_' || name === '&' || name === '#') {
      appendText(spans, name, bold, false, script);
    } else {
      appendText(spans, name, bold, false, script);
    }
    return after;
  }
  appendText(spans, name, bold, false, script);
  return after;
}

function parseLatexRange(source: string, start: number, stopAtBrace: boolean, bold: boolean, script: RichScript,
  spans: RichSpan[]): number {
  let i = start;
  while (i < source.length) {
    const ch = source.charAt(i);
    if (ch === '}') {
      if (stopAtBrace) {
        return i + 1;
      }
      i++;
      continue;
    }
    if (ch === '{') {
      const group = extractGroup(source, i);
      parseLatexRange(group.content, 0, false, bold, script, spans);
      i = group.next;
      continue;
    }
    if (ch === '^' || ch === '_') {
      const target = ch === '^' ? RichScript.Sup : RichScript.Sub;
      const effective = script === RichScript.None ? target : script;
      const group = extractGroup(source, i + 1);
      if (group.content.length > 0) {
        parseLatexRange(group.content, 0, false, bold, effective, spans);
      }
      i = group.next > i ? group.next : i + 1;
      continue;
    }
    if (ch === '\\') {
      let j = i + 1;
      if (j >= source.length) {
        break;
      }
      let name = '';
      if (isLetter(source.charAt(j))) {
        while (j < source.length && isLetter(source.charAt(j))) {
          name += source.charAt(j);
          j++;
        }
      } else {
        name = source.charAt(j);
        j++;
      }
      i = handleLatexCommand(name, source, j, bold, script, spans);
      continue;
    }
    if (ch === '-') {
      appendText(spans, '−', bold, false, script);
      i++;
      continue;
    }
    if (ch === ' ' || ch === '\t' || ch === '\n') {
      let j = i;
      while (j < source.length && (source.charAt(j) === ' ' || source.charAt(j) === '\t' || source.charAt(j) === '\n')) {
        j++;
      }
      appendText(spans, ' ', bold, false, script);
      i = j;
      continue;
    }
    appendText(spans, ch, bold, false, script);
    i++;
  }
  return i;
}

function scriptToUnicode(text: string, script: RichScript): string {
  const chars = script === RichScript.Sup ? SUP_CHARS : SUB_CHARS;
  const glyphs = script === RichScript.Sup ? SUP_GLYPHS : SUB_GLYPHS;
  let mapped = '';
  for (let i = 0; i < text.length; i++) {
    const index = chars.indexOf(text.charAt(i));
    if (index < 0) {
      return (script === RichScript.Sup ? '^(' : '_(') + text + ')';
    }
    mapped += glyphs.charAt(index);
  }
  return mapped;
}

const blockCache: Map<string, RichBlock[]> = new Map<string, RichBlock[]>();

export function richBlocks(source: string): RichBlock[] {
  const cached = blockCache.get(source);
  if (cached !== undefined) {
    return cached;
  }
  const parsed = parseRichText(source);
  if (blockCache.size >= 600) {
    blockCache.clear();
  }
  blockCache.set(source, parsed);
  return parsed;
}

// 列表/搜索/目录预览用：去掉 Markdown 标记、公式转可读文本，折叠换行与连续空白。
export function richPlainText(source: string): string {
  const blocks = richBlocks(source);
  const parts: string[] = [];
  for (let b = 0; b < blocks.length; b++) {
    const block = blocks[b];
    if (block.kind === RichBlockKind.Code) {
      parts.push(block.code);
      continue;
    }
    let line = '';
    for (let s = 0; s < block.spans.length; s++) {
      const span = block.spans[s];
      if (span.script === RichScript.None) {
        line += span.text;
      } else {
        line += scriptToUnicode(span.text, span.script);
      }
    }
    parts.push(line);
  }
  return parts.join(' ').replace(/\s+/g, ' ').trim();
}
