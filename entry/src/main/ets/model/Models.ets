import { uuidV7 } from './Uuid';

export const SINGLE_CHOICE: number = 1;
export const SINGLE_CHOICE_LABEL: string = '单选题';
export const SEARCH_PAGE_SIZE: number = 64;

export class Option {
  text: string;
  correct: boolean;

  constructor(text: string, correct: boolean = false) {
    this.text = text;
    this.correct = correct;
  }
}

export class Question {
  type: number;
  stem: string;
  options: Option[];
  analysis: string;
  topic: string;

  constructor(type: number, stem: string, options: Option[], analysis: string = '', topic: string = '') {
    this.type = type;
    this.stem = stem;
    this.options = options;
    this.analysis = analysis;
    this.topic = topic;
  }
}

export class Bank {
  id: string;
  name: string;
  size: number;
  isList: boolean;

  constructor(id: string, name: string, size: number, isList: boolean = false) {
    this.id = id;
    this.name = name;
    this.size = size;
    this.isList = isList;
  }
}

export class Item {
  question: Question;
  id: string;
  listIds: Set<string>;

  constructor(question: Question, id: string = uuidV7(), listIds: Set<string> = new Set<string>()) {
    this.question = question;
    this.id = id;
    this.listIds = listIds;
  }

  get saved(): boolean {
    return this.listIds.size > 0;
  }
}

export class Study {
  banks: Bank[];
  bank: Bank;
  items: Item[];
  position: number;
  answer: number | null;

  constructor(banks: Bank[], bank: Bank, items: Item[], position: number, answer: number | null = null) {
    this.banks = banks;
    this.bank = bank;
    this.items = items;
    this.position = position;
    this.answer = answer;
  }

  get current(): Item {
    return this.items[this.position];
  }

  respond(choice: number): Study {
    return new Study(this.banks, this.bank, this.items, this.position, choice);
  }

  focus(index: number): Study {
    if (index < 0 || index >= this.items.length) {
      throw new Error('题目位置超出范围。');
    }
    return new Study(this.banks, this.bank, this.items, index, null);
  }

  focusById(id: string): Study {
    if (this.current.id === id) {
      return this;
    }
    for (let i = 0; i < this.items.length; i++) {
      if (this.items[i].id === id) {
        return this.focus(i);
      }
    }
    throw new Error('当前题库中不存在这道题。');
  }
}

export class SearchHit {
  bankId: string;
  id: string;
  heading: string;
  stem: string;
  detail: string;
  cursor: number;

  constructor(bankId: string, id: string, heading: string, stem: string, detail: string, cursor: number) {
    this.bankId = bankId;
    this.id = id;
    this.heading = heading;
    this.stem = stem;
    this.detail = detail;
    this.cursor = cursor;
  }
}

export function isBlankText(text: string): boolean {
  return text.trim().length === 0;
}

export function normalizeQuery(query: string): string {
  return query.trim();
}

export function questionHeading(question: Question): string {
  return isBlankText(question.topic) ? SINGLE_CHOICE_LABEL : question.topic;
}

// 按 UTF-16 码元做不区分大小写的包含判断，等价于 Kotlin 的 contains(ignoreCase = true) 常用场景。
export function containsIgnoreCase(text: string, query: string): boolean {
  return text.toLowerCase().indexOf(query.toLowerCase()) !== -1;
}

// 调用方应传入 trim 后的查询词（与 Kotlin 的 Question.matches 一致）。
export function questionMatches(question: Question, query: string): boolean {
  if (containsIgnoreCase(question.topic, query) || containsIgnoreCase(question.stem, query)) {
    return true;
  }
  if (SINGLE_CHOICE_LABEL.indexOf(query) !== -1) {
    return true;
  }
  for (let i = 0; i < question.options.length; i++) {
    if (containsIgnoreCase(question.options[i].text, query)) {
      return true;
    }
  }
  return containsIgnoreCase(question.analysis, query);
}

// 目录/新建题单等界面使用：命中的是题干或知识点时不显示摘要。
export function questionMatchDetail(question: Question, query: string): string {
  if (query.length === 0) {
    return '';
  }
  if (containsIgnoreCase(questionHeading(question), query) || containsIgnoreCase(question.stem, query)) {
    return '';
  }
  if (SINGLE_CHOICE_LABEL.indexOf(query) !== -1) {
    return SINGLE_CHOICE_LABEL;
  }
  for (let i = 0; i < question.options.length; i++) {
    const option = question.options[i];
    if (containsIgnoreCase(option.text, query)) {
      return '选项 · ' + excerpt(option.text, query);
    }
  }
  if (containsIgnoreCase(question.analysis, query)) {
    return '解析 · ' + excerpt(question.analysis, query);
  }
  return '';
}

// 题库搜索命中行的详情，与 Kotlin Library.search 的 SQL 分支语义一致。
export function questionSearchDetail(question: Question, query: string): string {
  if (SINGLE_CHOICE_LABEL.indexOf(query) !== -1) {
    return isBlankText(question.topic) ? '' : SINGLE_CHOICE_LABEL;
  }
  if (containsIgnoreCase(question.topic, query) || containsIgnoreCase(question.stem, query)) {
    return '';
  }
  for (let i = 0; i < question.options.length; i++) {
    const option = question.options[i];
    if (containsIgnoreCase(option.text, query)) {
      return '选项 · ' + excerpt(option.text, query);
    }
  }
  if (containsIgnoreCase(question.analysis, query)) {
    return '解析 · ' + excerpt(question.analysis, query);
  }
  return '';
}

// 从首次命中位置往前 12 个码元开始，最多 64 个码元；换行换成空格；截断处加省略号。
export function excerpt(text: string, query: string): string {
  const match = text.toLowerCase().indexOf(query.toLowerCase());
  const start = Math.max(match - 12, 0);
  const end = Math.min(start + 64, text.length);
  let result = '';
  if (start > 0) {
    result += '…';
  }
  result += text.substring(start, end).split('\n').join(' ');
  if (end < text.length) {
    result += '…';
  }
  return result;
}
