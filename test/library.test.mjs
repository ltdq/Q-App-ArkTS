import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

import libPkg from '../.test-build/out/data/Library.js';
import qfPkg from '../.test-build/out/model/QuestionFile.js';
import modelsPkg from '../.test-build/out/model/Models.js';
import uuidPkg from '../.test-build/out/model/Uuid.js';
import errorsPkg from '../.test-build/out/model/Errors.js';
import { NodeSqlDatabase, countRows } from './support/NodeSqlDatabase.mjs';
import {
  plainBank,
  plainItem,
  plainQuestion,
  plainStudy
} from './support/plain.mjs';

const { Library } = libPkg;
const { QuestionFile } = qfPkg;
const {
  SINGLE_CHOICE,
  SEARCH_PAGE_SIZE,
  Option,
  Question
} = modelsPkg;
const { uuidToBytes } = uuidPkg;
const { UserFacingError } = errorsPkg;

const tempDirs = [];
after(() => {
  for (const dir of tempDirs) {
    rmSync(dir, { recursive: true, force: true });
  }
});

function tempDbPath(name) {
  const dir = mkdtempSync(join(tmpdir(), 'qna-library-'));
  tempDirs.push(dir);
  return join(dir, name);
}

function open(path) {
  return new Library(new NodeSqlDatabase(path));
}

const sample = readFileSync(resolve('test/fixtures/computer-organization.json'), 'utf8');

async function assertRowCounts(path, expected) {
  const database = new NodeSqlDatabase(path);
  try {
    assert.equal(await countRows(database, 'banks'), expected.banks, 'banks 行数');
    assert.equal(await countRows(database, 'questions'), expected.questions, 'questions 行数');
    assert.equal(await countRows(database, 'options'), expected.options, 'options 行数');
    assert.equal(await countRows(database, 'bank_questions'), expected.links, 'bank_questions 行数');
    assert.deepEqual(await database.query('PRAGMA foreign_key_check'), []);
  } finally {
    await database.close();
  }
}

test('样例 173 题完整导入并经过 SQLite 往返', async () => {
  const questions = QuestionFile.read(sample);
  assert.equal(questions.length, 173);
  const library = open(':memory:');
  try {
    assert.equal(await library.initialize(), null);
    const study = await library.importBank(sample);
    assert.equal(study.banks.length, 1);
    assert.equal(study.bank.name, '未命名题库');
    assert.equal(study.bank.isList, false);
    assert.equal(study.position, 0);
    assert.equal(study.answer, null);
    assert.deepEqual(study.items.map((i) => plainQuestion(i.question)), questions.map(plainQuestion));
    const exported = await library.exportBank(study.bank.id);
    assert.deepEqual(QuestionFile.read(exported).map(plainQuestion), questions.map(plainQuestion));
  } finally {
    await library.close();
  }
});

test('新库在重开后仍为空', async () => {
  const path = tempDbPath('empty.db');
  for (let i = 0; i < 2; i++) {
    const library = open(path);
    try {
      assert.equal(await library.initialize(), null);
      assert.deepEqual(await library.banks(), []);
    } finally {
      await library.close();
    }
  }
  await assertRowCounts(path, { banks: 0, questions: 0, options: 0, links: 0 });
});

test('导入的题库彼此独立，重命名与选择可跨重启恢复', async () => {
  const path = tempDbPath('library.db');
  const questions = QuestionFile.read(sample);
  const subset = [questions[172], questions[0]];
  const source = QuestionFile.write(subset);
  let selected;
  {
    const library = open(path);
    try {
      await library.initialize();
      const original = await library.importBank(sample);
      const first = await library.importBank(source);
      assert.equal(first.bank.name, '未命名题库 2');
      assert.deepEqual(first.items.map((i) => plainQuestion(i.question)), subset.map(plainQuestion));
      assert.equal(await library.exportBank(first.bank.id), source);
      const second = await library.importBank(await library.exportBank(first.bank.id));
      assert.equal(second.bank.name, '未命名题库 3');
      assert.equal(second.banks.length, 3);
      await library.rename(first.bank.id, 'Q&A · 复习');
      const originalSelected = await library.select(original.bank.id);
      assert.deepEqual(
        originalSelected.items.map((i) => plainQuestion(i.question)),
        questions.map(plainQuestion)
      );
      selected = await library.select(first.bank.id);
    } finally {
      await library.close();
    }
  }
  {
    const library = open(path);
    try {
      const restored = await library.initialize();
      assert.equal(restored.bank.name, 'Q&A · 复习');
      assert.deepEqual(plainBank(restored.bank), plainBank(selected.bank));
      assert.deepEqual(restored.banks.map(plainBank), selected.banks.map(plainBank));
      assert.deepEqual(restored.items.map((i) => plainQuestion(i.question)), subset.map(plainQuestion));
      assert.equal(await library.exportBank(restored.bank.id), source);
    } finally {
      await library.close();
    }
  }
});

test('重复题目与题库获得独立 v7 ID，导出不含 id，重启后收藏关系保留', async () => {
  const path = tempDbPath('duplicates.db');
  const question = QuestionFile.read(sample)[0];
  const source = QuestionFile.write([question, question]);
  const original = {};
  let copy;
  {
    const library = open(path);
    try {
      await library.initialize();
      const second = (await library.importBank(source)).focus(1);
      await library.saveProgress(second);
      const list = await library.createList('重复', [second.current.id]);
      const updated = await library.load();
      assert.deepEqual(plainBank(updated.bank), plainBank(second.bank));
      assert.equal(updated.current.id, second.current.id);
      assert.deepEqual(Array.from(updated.current.listIds), [list.id]);
      const created = await library.importBank(source, '重复题');
      const ids = [
        ...second.items.map((i) => i.id),
        ...created.items.map((i) => i.id),
        ...created.banks.map((b) => b.id)
      ];
      assert.equal(new Set(ids).size, 7);
      for (const id of ids) {
        assert.equal(uuidToBytes(id)[6] >> 4, 7);
      }
      for (const key of ['banks', 'bank', 'items', 'position', 'answer']) {
        original[key] = updated[key];
      }
      original.banks = created.banks;
      copy = created;
    } finally {
      await library.close();
    }
  }
  {
    const library = open(path);
    try {
      const initialized = await library.initialize();
      assert.deepEqual(plainStudy(initialized), plainStudy(copy));
      const restored = await library.select(original.bank.id);
      assert.deepEqual(plainStudy(restored), plainStudy(original));
      assert.deepEqual(restored.items.map((i) => i.saved), [false, true]);
      const exported = await library.exportBank(original.bank.id);
      assert.ok(!exported.includes('"id"'));
      assert.equal(exported, source);
    } finally {
      await library.close();
    }
  }
});

test('题单共享题目 ID 但各自保留进度，移除后行数与级联清理正确', async () => {
  const path = tempDbPath('list.db');
  const questions = QuestionFile.read(sample);
  const source = [questions[90], questions[0], questions[17]];
  const sourceText = QuestionFile.write(source);
  const expected = [source[0], source[2]];
  let original;
  let created;
  {
    const library = open(path);
    try {
      await library.initialize();
      const initial = await library.importBank(sourceText, '原题库');
      await library.saveProgress(initial.focus(2).respond(1));
      const bank = await library.createList('重点回顾', [initial.items[2].id, initial.current.id]);
      const saved = await library.load();
      assert.deepEqual(plainBank(saved.bank), plainBank(initial.bank));
      assert.equal(saved.bank.isList, false);
      assert.equal(saved.answer, 1);
      assert.equal(saved.position, 2);
      const list = await library.select(bank.id);
      assert.equal(list.bank.name, '重点回顾');
      assert.equal(list.bank.isList, true);
      assert.equal(list.bank.size, 2);
      assert.deepEqual(
        list.items.map(plainItem),
        saved.items.filter((item) => item.saved).map(plainItem)
      );
      assert.equal(list.position, 0);
      assert.equal(list.answer, null);
      const reading = list.focus(1).respond(2);
      await library.saveProgress(reading);
      assert.equal(await library.exportBank(saved.bank.id), sourceText);
      original = saved;
      created = reading;
    } finally {
      await library.close();
    }
  }
  await assertRowCounts(path, { banks: 2, questions: 3, options: 12, links: 5 });
  {
    const library = open(path);
    try {
      assert.deepEqual(plainStudy(await library.initialize()), plainStudy(created));
      const restoredOriginal = await library.select(original.bank.id);
      assert.deepEqual(plainStudy(restoredOriginal), plainStudy(original));
      const retained = await library.remove(original.bank.id);
      assert.deepEqual(
        plainStudy(retained),
        plainStudy({ ...created, banks: [created.bank] })
      );
      assert.deepEqual(
        QuestionFile.read(await library.exportBank(created.bank.id)).map(plainQuestion),
        expected.map(plainQuestion)
      );
    } finally {
      await library.close();
    }
  }
  await assertRowCounts(path, { banks: 1, questions: 2, options: 8, links: 2 });
  {
    const library = open(path);
    try {
      assert.deepEqual(
        plainStudy(await library.initialize()),
        plainStudy({ ...created, banks: [created.bank] })
      );
      assert.equal(await library.remove(created.bank.id), null);
      assert.deepEqual(await library.banks(), []);
    } finally {
      await library.close();
    }
  }
  await assertRowCounts(path, { banks: 0, questions: 0, options: 0, links: 0 });
});

test('不同批次的相同题目可进入同一混合题单，移除后引用保持正确', async () => {
  const path = tempDbPath('favorites.db');
  const first = QuestionFile.read(sample).slice(0, 2);
  const second = [first[1], first[0]];
  let created;
  {
    const library = open(path);
    try {
      await library.initialize();
      const a = await library.importBank(QuestionFile.write(first), '原题库');
      const b = await library.importBank(QuestionFile.write(second));
      const ids = [a.items[1].id, b.items[0].id, b.items[1].id];
      created = await library.createList('混合题单', ids);
    } finally {
      await library.close();
    }
  }
  {
    const library = open(path);
    try {
      const active = await library.initialize();
      assert.ok(active.items.every((item) => item.listIds.has(created.id)));
      const exported = await library.exportBank(created.id);
      const copy = [first[1], second[0], second[1]];
      assert.deepEqual(QuestionFile.read(exported).map(plainQuestion), copy.map(plainQuestion));
      const imported = await library.importBank(exported);
      assert.deepEqual(imported.items.map((i) => plainQuestion(i.question)), copy.map(plainQuestion));
      assert.ok(imported.items.every((item) => !item.saved));
      assert.equal(await library.exportBank(active.bank.id), QuestionFile.write(second));
      await library.remove(active.bank.id);
      assert.deepEqual(
        QuestionFile.read(await library.exportBank(created.id)).map(plainQuestion),
        copy.map(plainQuestion)
      );
      await library.remove(created.id);
      const last = await library.select(active.banks[0].id);
      assert.ok(last.items.every((item) => !item.saved));
    } finally {
      await library.close();
    }
  }
});

test('成员切换传播到所有视图并跨重启保留；移除空题单不改其他进度', async () => {
  const path = tempDbPath('multiple.db');
  const source = QuestionFile.write(QuestionFile.read(sample).slice(0, 3));
  let persisted;
  {
    const library = open(path);
    try {
      await library.initialize();
      const study = await library.importBank(source);
      await library.saveProgress(study.respond(2));
      const a = await library.createList('甲', [study.current.id]);
      const b = await library.createList('乙', []);
      const initial = await library.select(a.id);
      assert.equal(initial.current.listIds.size, 1);
      const both = await library.toggleList(b.id, initial.current);
      assert.deepEqual(Array.from(both.current.listIds).sort(), [a.id, b.id].sort());
      assert.deepEqual(plainItem(both.current), plainItem((await library.select(b.id)).current));
      const original = await library.select(study.bank.id);
      assert.deepEqual(plainItem(original.current), plainItem(both.current));
      assert.equal(original.answer, 2);
      const onlyB = await library.toggleList(a.id, original.current);
      assert.deepEqual(Array.from(onlyB.current.listIds), [b.id]);
      assert.equal(onlyB.banks.find((bank) => bank.id === a.id).size, 0);
      assert.deepEqual(plainItem(onlyB.current), plainItem((await library.select(b.id)).current));
      persisted = await library.select(study.bank.id);
    } finally {
      await library.close();
    }
  }
  {
    const library = open(path);
    try {
      assert.deepEqual(plainStudy(await library.initialize()), plainStudy(persisted));
      const removedId = Array.from(persisted.current.listIds)[0];
      const cleared = await library.remove(removedId);
      assert.equal(cleared.current.saved, false);
      assert.equal(cleared.answer, 2);
      assert.equal(cleared.position, 0);
    } finally {
      await library.close();
    }
  }
});

test('移除当前题优先顺延再回退，空题单可复用且不残留题目', async () => {
  const path = tempDbPath('last.db');
  const sourceText = QuestionFile.write(QuestionFile.read(sample).slice(0, 3));
  let list;
  {
    const library = open(path);
    try {
      await library.initialize();
      const study = await library.importBank(sourceText);
      const created = await library.createList('易错', study.items.map((item) => item.id));
      const middle = (await library.select(created.id)).focus(1).respond(1);
      await library.saveProgress(middle);
      const last = await library.toggleList(created.id, middle.current);
      assert.equal(last.current.id, study.items[2].id);
      assert.equal(last.answer, null);
      const first = await library.toggleList(created.id, last.current);
      assert.equal(first.current.id, study.items[0].id);
      const back = await library.toggleList(created.id, first.current);
      assert.deepEqual(plainBank(back.bank), plainBank(study.bank));
      assert.deepEqual(back.items.map(plainItem), study.items.map(plainItem));
      assert.equal(back.bank.isList, false);
      assert.equal(await library.remove(study.bank.id), null);
      list = { ...created, size: 0 };
    } finally {
      await library.close();
    }
  }
  await assertRowCounts(path, { banks: 1, questions: 0, options: 0, links: 0 });
  {
    const library = open(path);
    try {
      assert.equal(await library.initialize(), null);
      assert.deepEqual((await library.banks()).map(plainBank), [plainBank(list)]);
      const imported = await library.importBank(sourceText);
      const renewed = await library.toggleList(list.id, imported.current);
      assert.deepEqual(plainItem(renewed.current), plainItem((await library.select(list.id)).current));
      const alone = await library.remove(imported.bank.id);
      assert.equal(await library.toggleList(list.id, alone.current), null);
      assert.deepEqual(await library.search('单选'), []);
      assert.deepEqual((await library.banks()).map(plainBank), [plainBank(list)]);
    } finally {
      await library.close();
    }
  }
  await assertRowCounts(path, { banks: 1, questions: 0, options: 0, links: 0 });
});

test('编辑其他题单不会丢失该题单自己的当前题与作答', async () => {
  const library = open(':memory:');
  try {
    await library.initialize();
    const study = await library.importBank(QuestionFile.write(QuestionFile.read(sample).slice(0, 3)));
    const list = await library.createList('复习', study.items.slice(1).map((item) => item.id));
    const answered = (await library.select(list.id)).respond(1);
    await library.saveProgress(answered);
    const original = await library.select(study.bank.id);
    await library.toggleList(list.id, original.current);
    const inserted = await library.select(list.id);
    assert.equal(inserted.position, 1);
    assert.equal(inserted.answer, 1);
    assert.equal(inserted.current.id, answered.current.id);
    await library.toggleList(list.id, (await library.select(study.bank.id)).current);
    assert.deepEqual(plainStudy(await library.select(list.id)), plainStudy(answered));
  } finally {
    await library.close();
  }
});

test('移除题库级联清理、空库保持到下次导入，并选择最小非空项接替', async () => {
  const path = tempDbPath('library.db');
  const questions = QuestionFile.read(sample).slice(0, 3);
  const sourceText = QuestionFile.write(questions);
  {
    const library = open(path);
    try {
      await library.initialize();
      const original = await library.importBank(sourceText);
      const inactive = await library.importBank(QuestionFile.write(questions.slice(0, 1)));
      const active = await library.importBank(QuestionFile.write(questions.slice(-2)));
      const retained = await library.remove(inactive.bank.id);
      assert.deepEqual(retained.banks.map(plainBank), [plainBank(original.bank), plainBank(active.bank)]);
      assert.deepEqual(plainBank(retained.bank), plainBank(active.bank));
      assert.deepEqual(retained.items.map(plainItem), active.items.map(plainItem));
      const afterActiveRemoved = await library.remove(active.bank.id);
      assert.deepEqual(plainStudy(afterActiveRemoved), plainStudy(original));
      assert.equal(await library.remove(original.bank.id), null);
    } finally {
      await library.close();
    }
  }
  await assertRowCounts(path, { banks: 0, questions: 0, options: 0, links: 0 });
  {
    const library = open(path);
    try {
      assert.equal(await library.initialize(), null);
      const imported = await library.importBank(sourceText);
      assert.deepEqual(imported.banks.map(plainBank), [plainBank(imported.bank)]);
      assert.deepEqual(imported.items.map((i) => plainQuestion(i.question)), questions.map(plainQuestion));
      assert.equal(await library.exportBank(imported.bank.id), sourceText);
    } finally {
      await library.close();
    }
  }
});

test('非法导入不改变现有数据与选择', async () => {
  const path = tempDbPath('invalid.db');
  const questions = QuestionFile.read(sample);
  const unknownType = QuestionFile.write([{ ...questions[0], type: 99 }]);
  let original;
  {
    const library = open(path);
    try {
      await library.initialize();
      original = await library.importBank(sample);
      for (const [source, message] of [
        ['[', 'JSON 格式或字段有误。请按题库示例检查文件。'],
        ['[]', '题库中没有题目。'],
        [unknownType, '数组第 1 项的题型不支持，目前仅支持单选题。'],
        ['[{"type":1,"stem":"","options":[{"text":"a"},{"text":"b","correct":true}]}]', '数组第 1 项缺少题干。']
      ]) {
        await assert.rejects(
          () => library.importBank(source),
          (error) => {
            assert.ok(error instanceof UserFacingError);
            assert.equal(error.message, message);
            return true;
          }
        );
      }
    } finally {
      await library.close();
    }
  }
  {
    const library = open(path);
    try {
      const restored = await library.initialize();
      assert.deepEqual(restored.banks.map(plainBank), original.banks.map(plainBank));
      assert.deepEqual(plainBank(restored.bank), plainBank(original.bank));
      assert.deepEqual(
        QuestionFile.read(await library.exportBank(restored.bank.id)).map(plainQuestion),
        questions.map(plainQuestion)
      );
    } finally {
      await library.close();
    }
  }
});

test('搜索：每页 64、去重、按创建顺序、语法字符按文本', async () => {
  const library = open(':memory:');
  try {
    await library.initialize();
    const options = [new Option('a"b', true), new Option('x_y')];
    const questions = Array.from(
      { length: 145 },
      (_, index) => new Question(SINGLE_CHOICE, '中文测试第 ' + index + ' 项', options, '第一段，第二段')
    );
    const source = await library.importBank(QuestionFile.write(questions));
    const ids = source.items.map((item) => item.id);
    await library.createList('题单', [...ids].reverse());
    for (const term of ['单选题', '中文测试', '中文', 'a"b', 'x_y', '第一段，第二段']) {
      const hits = [];
      let after = 0;
      let pages = 0;
      while (true) {
        const page = await library.search(term, after);
        pages += 1;
        if (page.length === 0) {
          break;
        }
        assert.ok(page.length <= SEARCH_PAGE_SIZE);
        hits.push(...page);
        after = page[page.length - 1].cursor;
      }
      assert.equal(pages, 4, '145 题应分成 64+64+17+结束页: ' + term);
      assert.deepEqual(hits.map((hit) => hit.id), ids, 'term=' + term);
      for (const hit of hits) {
        assert.equal(hit.bankId, source.bank.id, '来源应是优先进口的非题单题库');
        assert.equal(hit.heading, '单选题');
        if (term === '单选题') {
          assert.equal(hit.detail, '');
        }
      }
    }
    assert.deepEqual(await library.search('中文测试无此项'), []);
    assert.deepEqual(await library.search('   '), []);
    const analysisHits = await library.search('第一段');
    assert.ok(analysisHits.length > 0);
    assert.ok(analysisHits[0].detail.startsWith('解析 · '));
    const optionHits = await library.search('a"b');
    assert.ok(optionHits[0].detail.startsWith('选项 · '));
  } finally {
    await library.close();
  }
});

test('搜索：来源优先非题单并在移除后由剩余引用接替', async () => {
  const library = open(':memory:');
  try {
    await library.initialize();
    const list = await library.createList('旧题单', []);
    const question = new Question(SINGLE_CHOICE, '新题目', [new Option('甲', true), new Option('乙')]);
    const source = await library.importBank(QuestionFile.write([question]));
    await library.toggleList(list.id, source.current);
    assert.equal((await library.search('新题目'))[0].bankId, source.bank.id);
    await library.remove(source.bank.id);
    assert.equal((await library.search('新题目'))[0].bankId, list.id);
  } finally {
    await library.close();
  }
});

test('搜索：逐字段匹配、无来源/数字/UUID 不命中、详情摘要与引用清理解除', async () => {
  const library = open(':memory:');
  try {
    await library.initialize();
    const question = new Question(
      SINGLE_CHOICE,
      '如何记录执行结果？',
      [new Option('Cache_Line', true), new Option('Cache%')],
      '进行比较。'.repeat(24) + '此处可以使用写回法。',
      '存储层次'
    );
    const bank = await library.importBank(QuestionFile.write([question]), '体系结构');
    const id = bank.current.id;
    const list = await library.createList('重点', [id]);
    const other = new Question(
      SINGLE_CHOICE,
      '圆的面积',
      [new Option('甲'), new Option('乙', true)],
      '',
      '几何'
    );
    const second = await library.importBank(QuestionFile.write([other]), '数学');
    for (const query of ['执行结果', 'cache', 'LINE', '_', '%', '写回法', '存储层次']) {
      const hits = await library.search(query);
      assert.equal(hits.length, 1, 'query=' + query);
      assert.equal(hits[0].id, id);
      assert.equal(hits[0].bankId, bank.bank.id);
    }
    assert.equal((await library.search('执行结果'))[0].detail, '');
    assert.equal((await library.search('存储层次'))[0].detail, '');
    assert.equal((await library.search('存储层次'))[0].heading, '存储层次');
    assert.ok((await library.search('写回法'))[0].detail.includes('写回法'));
    assert.ok((await library.search('写回法'))[0].detail.startsWith('解析 · '));
    assert.ok((await library.search('cache'))[0].detail.includes('Cache_Line'));
    assert.ok((await library.search('cache'))[0].detail.startsWith('选项 · '));
    const typeHits = await library.search('单选');
    assert.deepEqual(typeHits.map((hit) => hit.id), [id, second.current.id]);
    assert.equal(typeHits[0].detail, '单选题');
    assert.equal(typeHits[1].detail, '单选题');
    assert.equal((await library.search('单选题')).length, 2);
    for (const query of [id, '1', '2', ' ', '无关']) {
      assert.deepEqual(await library.search(query), [], 'query=' + query);
    }
    const removedBank = await library.remove(bank.bank.id);
    assert.equal(removedBank.bank.name, '数学');
    assert.equal((await library.search('写回法'))[0].bankId, list.id);
    await library.remove(list.id);
    assert.deepEqual(await library.search('写回法'), []);
  } finally {
    await library.close();
  }
});

test('选择空题单失败且不改变 active 状态', async () => {
  const library = open(':memory:');
  try {
    await library.initialize();
    const emptyList = await library.createList('空题单', []);
    await assert.rejects(() => library.select(emptyList.id));
    assert.equal(await library.load(), null);
    const bank = await library.importBank(QuestionFile.write([
      new Question(SINGLE_CHOICE, '题目', [new Option('甲', true), new Option('乙')])
    ]));
    await assert.rejects(() => library.select(emptyList.id));
    assert.equal((await library.load()).bank.id, bank.bank.id);
    await assert.rejects(() => library.select('missing-id'));
    assert.equal((await library.load()).bank.id, bank.bank.id);
  } finally {
    await library.close();
  }
});
