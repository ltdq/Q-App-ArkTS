import { SqlDatabase, SqlExecutor, SqlRow, SqlValue } from './Database';
import {
  Bank,
  Item,
  Option,
  Question,
  SEARCH_PAGE_SIZE,
  SearchHit,
  Study,
  questionHeading,
  questionMatches,
  questionSearchDetail
} from '../model/Models';
import { QuestionFile } from '../model/QuestionFile';
import { uuidV7 } from '../model/Uuid';

const SCHEMA_STATEMENTS: string[] = [
  'CREATE TABLE IF NOT EXISTS banks(' +
    'id TEXT NOT NULL PRIMARY KEY, ' +
    'name TEXT NOT NULL, ' +
    'is_list INTEGER NOT NULL, ' +
    'active INTEGER NOT NULL, ' +
    'size INTEGER NOT NULL, ' +
    'current_question TEXT, ' +
    'answer INTEGER)',
  'CREATE TABLE IF NOT EXISTS questions(' +
    'id TEXT NOT NULL PRIMARY KEY, ' +
    'type INTEGER NOT NULL, ' +
    'stem TEXT NOT NULL, ' +
    'analysis TEXT NOT NULL, ' +
    'topic TEXT NOT NULL)',
  'CREATE TABLE IF NOT EXISTS options(' +
    'question TEXT NOT NULL, ' +
    'choice INTEGER NOT NULL, ' +
    'text TEXT NOT NULL, ' +
    'correct INTEGER NOT NULL, ' +
    'PRIMARY KEY(question, choice), ' +
    'FOREIGN KEY(question) REFERENCES questions(id) ON DELETE CASCADE)',
  'CREATE TABLE IF NOT EXISTS bank_questions(' +
    'bank TEXT NOT NULL, ' +
    'question TEXT NOT NULL, ' +
    'PRIMARY KEY(bank, question), ' +
    'FOREIGN KEY(bank) REFERENCES banks(id) ON DELETE CASCADE, ' +
    'FOREIGN KEY(question) REFERENCES questions(id))',
  'CREATE INDEX IF NOT EXISTS question_banks ON bank_questions(question)'
];

// 移除题单中的当前题：优先顺延到更大的最近 UUID，否则回到最大 UUID；题单变空则取消 active。
const REMOVE_FROM_LIST_SQL: string =
  'UPDATE banks SET size = size - 1, ' +
  'current_question = CASE WHEN current_question = ? THEN COALESCE(' +
  '(SELECT min(question) FROM bank_questions WHERE bank = ? AND question > ?), ' +
  '(SELECT max(question) FROM bank_questions WHERE bank = ?)) ELSE current_question END, ' +
  'answer = CASE WHEN current_question = ? THEN NULL ELSE answer END, ' +
  'active = CASE WHEN size = 1 THEN 0 ELSE active END ' +
  'WHERE id = ?';

const FALLBACK_SQL: string =
  'UPDATE banks SET active = 1 ' +
  'WHERE id = (SELECT min(id) FROM banks WHERE size > 0) ' +
  'AND NOT EXISTS (SELECT 1 FROM banks WHERE active = 1)';

const CLEANUP_OPTIONS_SQL: string =
  'DELETE FROM options WHERE NOT EXISTS (' +
  'SELECT 1 FROM questions q JOIN bank_questions bq ON bq.question = q.id WHERE q.id = options.question)';

const CLEANUP_QUESTIONS_SQL: string =
  'DELETE FROM questions WHERE NOT EXISTS (SELECT 1 FROM bank_questions bq WHERE bq.question = questions.id)';

const SEARCH_SQL: string =
  'SELECT q.rowid, q.id, q.type, q.stem, q.analysis, q.topic, ' +
  '(SELECT m.bank FROM bank_questions m JOIN banks b ON b.id = m.bank ' +
  'WHERE m.question = q.id ORDER BY b.is_list, m.bank LIMIT 1) AS source_bank, ' +
  'o.text, o.correct ' +
  'FROM questions q JOIN options o ON o.question = q.id ' +
  'WHERE q.rowid > ? ORDER BY q.rowid, o.choice';

const ITEMS_SQL: string =
  'SELECT q.id, q.type, q.stem, q.analysis, q.topic, o.text, o.correct, o.choice ' +
  'FROM bank_questions b JOIN questions q ON q.id = b.question JOIN options o ON o.question = b.question ' +
  'WHERE b.bank = ? ORDER BY b.question, o.choice';

const MEMBERSHIPS_SQL: string =
  'SELECT m.question, m.bank FROM bank_questions b ' +
  'JOIN bank_questions m ON m.question = b.question JOIN banks l ON l.id = m.bank ' +
  'WHERE b.bank = ? AND l.is_list = 1 ORDER BY m.question, m.bank';

function valueAsString(row: SqlRow, index: number): string {
  return row[index] as string;
}

// 题库存取（banks / questions / options / bank_questions）。所有结构变更在事务内完成，
// 并在同一事务中清理不再被任何题库/题单引用的题目与选项，不依赖连接级外键开关。
export class Library {
  private db: SqlDatabase;

  constructor(db: SqlDatabase) {
    this.db = db;
  }

  async initialize(): Promise<Study | null> {
    await this.db.runInTransaction(async (tx: SqlExecutor): Promise<void> => {
      for (let i = 0; i < SCHEMA_STATEMENTS.length; i++) {
        await tx.exec(SCHEMA_STATEMENTS[i]);
      }
    });
    return this.load();
  }

  async banks(): Promise<Bank[]> {
    const rows = await this.db.query('SELECT id, name, size, is_list FROM banks ORDER BY id');
    const result: Bank[] = [];
    for (let i = 0; i < rows.length; i++) {
      const row = rows[i];
      result.push(new Bank(valueAsString(row, 0), valueAsString(row, 1), row[2] as number, (row[3] as number) === 1));
    }
    return result;
  }

  async importBank(source: string, name: string | null = null): Promise<Study> {
    const questions = QuestionFile.read(source);
    const items: Item[] = [];
    const ids: string[] = [];
    for (let i = 0; i < questions.length; i++) {
      const item = new Item(questions[i]);
      items.push(item);
      ids.push(item.id);
    }
    const existing = await this.banks();
    const requested = name === null ? '' : name.trim();
    const title = requested.length > 0 ? requested : this.nextName(existing);
    const bank = new Bank(uuidV7(), title, items.length, false);
    await this.db.runInTransaction(async (tx: SqlExecutor): Promise<void> => {
      await this.insertQuestions(tx, items);
      await tx.exec('UPDATE banks SET active = 0 WHERE active = 1');
      await this.insertBank(tx, bank, ids);
    });
    const banks: Bank[] = [];
    for (let i = 0; i < existing.length; i++) {
      banks.push(existing[i]);
    }
    banks.push(bank);
    return new Study(banks, bank, items, 0, null);
  }

  async createList(name: string, ids: string[]): Promise<Bank> {
    const bank = new Bank(uuidV7(), name.trim(), ids.length, true);
    await this.db.runInTransaction(async (tx: SqlExecutor): Promise<void> => {
      await this.insertBank(tx, bank, ids);
    });
    return bank;
  }

  async toggleList(id: string, item: Item): Promise<Study | null> {
    const questionId = item.id;
    await this.db.runInTransaction(async (tx: SqlExecutor): Promise<void> => {
      const links = await tx.query('SELECT 1 FROM bank_questions WHERE bank = ? AND question = ?', [id, questionId]);
      if (links.length > 0) {
        await tx.exec('DELETE FROM bank_questions WHERE bank = ? AND question = ?', [id, questionId]);
        await tx.exec(REMOVE_FROM_LIST_SQL, [questionId, id, questionId, id, questionId, id]);
        await this.cleanupUnreferenced(tx);
        await this.activateFallback(tx);
      } else {
        await tx.exec('INSERT INTO bank_questions(bank, question) VALUES (?, ?)', [id, questionId]);
        await tx.exec('UPDATE banks SET size = size + 1, current_question = COALESCE(current_question, ?) WHERE id = ?',
          [questionId, id]);
      }
    });
    return this.load();
  }

  async select(id: string): Promise<Study> {
    const rows = await this.db.query('SELECT size FROM banks WHERE id = ?', [id]);
    if (rows.length === 0 || (rows[0][0] as number) <= 0) {
      throw new Error('只能选择非空题库或题单。');
    }
    await this.db.exec('UPDATE banks SET active = CASE WHEN id = ? THEN 1 ELSE 0 END WHERE active = 1 OR id = ?',
      [id, id]);
    const study = await this.load();
    if (study === null) {
      throw new Error('题库加载失败。');
    }
    return study;
  }

  async remove(id: string): Promise<Study | null> {
    await this.db.runInTransaction(async (tx: SqlExecutor): Promise<void> => {
      await tx.exec('DELETE FROM bank_questions WHERE bank = ?', [id]);
      await tx.exec('DELETE FROM banks WHERE id = ?', [id]);
      await this.cleanupUnreferenced(tx);
      await this.activateFallback(tx);
    });
    return this.load();
  }

  async rename(id: string, name: string): Promise<void> {
    await this.db.exec('UPDATE banks SET name = ? WHERE id = ?', [name.trim(), id]);
  }

  async saveProgress(study: Study): Promise<void> {
    await this.db.exec('UPDATE banks SET current_question = ?, answer = ? WHERE id = ?',
      [study.current.id, study.answer, study.bank.id]);
  }

  async load(): Promise<Study | null> {
    const rows = await this.db.query('SELECT id, current_question, answer FROM banks WHERE active = 1 LIMIT 1');
    if (rows.length === 0) {
      return null;
    }
    const row = rows[0];
    const bankId = valueAsString(row, 0);
    const banks = await this.banks();
    let bank: Bank | null = null;
    for (let i = 0; i < banks.length; i++) {
      if (banks[i].id === bankId) {
        bank = banks[i];
        break;
      }
    }
    if (bank === null) {
      throw new Error('当前题库不存在。');
    }
    const items = await this.readItems(bankId);
    if (items.length === 0) {
      return null;
    }
    const currentQuestion = row[1] === null ? '' : valueAsString(row, 1);
    let position = -1;
    for (let i = 0; i < items.length; i++) {
      if (items[i].id === currentQuestion) {
        position = i;
        break;
      }
    }
    if (position < 0) {
      throw new Error('当前题目不存在。');
    }
    const answer = row[2] === null ? null : (row[2] as number);
    return new Study(banks, bank, items, position, answer);
  }

  async search(query: string, after: number = 0): Promise<SearchHit[]> {
    const keyword = query.trim();
    if (keyword.length === 0) {
      return [];
    }
    const typeMatch = '单选题'.indexOf(keyword) !== -1;
    const rows = await this.db.query(SEARCH_SQL, [after]);
    const ids: string[] = [];
    const rowIds: number[] = [];
    const sources: string[] = [];
    const questions: Question[] = [];
    let currentId = '';
    let currentRowId = 0;
    let currentSource = '';
    let type = 0;
    let stem = '';
    let analysis = '';
    let topic = '';
    let options: Option[] = [];
    for (let i = 0; i < rows.length; i++) {
      const row = rows[i];
      const id = valueAsString(row, 1);
      if (id !== currentId) {
        if (currentId.length > 0 && currentSource.length > 0) {
          ids.push(currentId);
          rowIds.push(currentRowId);
          sources.push(currentSource);
          questions.push(new Question(type, stem, options, analysis, topic));
        }
        currentId = id;
        currentRowId = row[0] as number;
        type = row[2] as number;
        stem = valueAsString(row, 3);
        analysis = valueAsString(row, 4);
        topic = valueAsString(row, 5);
        currentSource = row[6] === null ? '' : valueAsString(row, 6);
        options = [];
      }
      options.push(new Option(valueAsString(row, 7), (row[8] as number) === 1));
    }
    if (currentId.length > 0 && currentSource.length > 0) {
      ids.push(currentId);
      rowIds.push(currentRowId);
      sources.push(currentSource);
      questions.push(new Question(type, stem, options, analysis, topic));
    }

    const hits: SearchHit[] = [];
    for (let i = 0; i < questions.length && hits.length < SEARCH_PAGE_SIZE; i++) {
      const question = questions[i];
      if (!typeMatch && !questionMatches(question, keyword)) {
        continue;
      }
      const detail = questionSearchDetail(question, keyword);
      hits.push(new SearchHit(sources[i], ids[i], questionHeading(question), question.stem, detail, rowIds[i]));
    }
    return hits;
  }

  async exportBank(id: string): Promise<string> {
    const items = await this.readItems(id);
    const questions: Question[] = [];
    for (let i = 0; i < items.length; i++) {
      questions.push(items[i].question);
    }
    return QuestionFile.write(questions);
  }

  async close(): Promise<void> {
    await this.db.close();
  }

  private nextName(existing: Bank[]): string {
    const names = new Set<string>();
    for (let i = 0; i < existing.length; i++) {
      names.add(existing[i].name);
    }
    let index = 1;
    while (true) {
      const candidate = index === 1 ? '未命名题库' : '未命名题库 ' + index.toString();
      if (!names.has(candidate)) {
        return candidate;
      }
      index += 1;
    }
  }

  private minId(ids: string[]): string {
    let min = ids[0];
    for (let i = 1; i < ids.length; i++) {
      if (ids[i] < min) {
        min = ids[i];
      }
    }
    return min;
  }

  private async insertQuestions(tx: SqlExecutor, items: Item[]): Promise<void> {
    for (let i = 0; i < items.length; i++) {
      const item = items[i];
      const question = item.question;
      await tx.exec('INSERT INTO questions(id, type, stem, analysis, topic) VALUES (?, ?, ?, ?, ?)',
        [item.id, question.type, question.stem, question.analysis, question.topic]);
      for (let j = 0; j < question.options.length; j++) {
        const option = question.options[j];
        await tx.exec('INSERT INTO options(question, choice, text, correct) VALUES (?, ?, ?, ?)',
          [item.id, j, option.text, option.correct ? 1 : 0]);
      }
    }
  }

  private async insertBank(tx: SqlExecutor, bank: Bank, ids: string[]): Promise<void> {
    const current: string | null = ids.length > 0 ? this.minId(ids) : null;
    await tx.exec(
      'INSERT INTO banks(id, name, is_list, active, size, current_question) VALUES (?, ?, ?, ?, ?, ?)',
      [bank.id, bank.name, bank.isList ? 1 : 0, bank.isList ? 0 : 1, ids.length, current]);
    for (let i = 0; i < ids.length; i++) {
      await tx.exec('INSERT INTO bank_questions(bank, question) VALUES (?, ?)', [bank.id, ids[i]]);
    }
  }

  private async cleanupUnreferenced(tx: SqlExecutor): Promise<void> {
    await tx.exec(CLEANUP_OPTIONS_SQL);
    await tx.exec(CLEANUP_QUESTIONS_SQL);
  }

  private async activateFallback(tx: SqlExecutor): Promise<void> {
    await tx.exec(FALLBACK_SQL);
  }

  private async readItems(bankId: string): Promise<Item[]> {
    const memberships = new Map<string, Set<string>>();
    const linkRows = await this.db.query(MEMBERSHIPS_SQL, [bankId]);
    for (let i = 0; i < linkRows.length; i++) {
      const questionId = valueAsString(linkRows[i], 0);
      const listId = valueAsString(linkRows[i], 1);
      let lists = memberships.get(questionId);
      if (lists === undefined) {
        lists = new Set<string>();
        memberships.set(questionId, lists);
      }
      lists.add(listId);
    }

    const rows = await this.db.query(ITEMS_SQL, [bankId]);
    const items: Item[] = [];
    let currentId = '';
    let type = 0;
    let stem = '';
    let analysis = '';
    let topic = '';
    let options: Option[] = [];
    const pushItem = (): void => {
      if (currentId.length === 0) {
        return;
      }
      const lists = memberships.get(currentId);
      const listIds: Set<string> = lists === undefined ? new Set<string>() : lists;
      items.push(new Item(new Question(type, stem, options, analysis, topic), currentId, listIds));
    };
    for (let i = 0; i < rows.length; i++) {
      const row = rows[i];
      const id = valueAsString(row, 0);
      if (id !== currentId) {
        pushItem();
        currentId = id;
        type = row[1] as number;
        stem = valueAsString(row, 2);
        analysis = valueAsString(row, 3);
        topic = valueAsString(row, 4);
        options = [];
      }
      options.push(new Option(valueAsString(row, 5), (row[6] as number) === 1));
    }
    pushItem();
    return items;
  }
}
