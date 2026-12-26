import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

import modelPkg from '../.test-build/out/state/StudyModel.js';
import libPkg from '../.test-build/out/data/Library.js';
import qfPkg from '../.test-build/out/model/QuestionFile.js';
import modelsPkg from '../.test-build/out/model/Models.js';
import { NodeSqlDatabase } from './support/NodeSqlDatabase.mjs';
import { plainQuestion, plainStudy } from './support/plain.mjs';

const { StudyModel, AppState } = modelPkg;
const { Library } = libPkg;
const { QuestionFile } = qfPkg;
const { SINGLE_CHOICE, Option, Question } = modelsPkg;

const tempDirs = [];
after(() => {
  for (const dir of tempDirs) {
    rmSync(dir, { recursive: true, force: true });
  }
});

function tempDbPath(name) {
  const dir = mkdtempSync(join(tmpdir(), 'qna-store-'));
  tempDirs.push(dir);
  return join(dir, name);
}

function createModel(path) {
  return new StudyModel(async () => new Library(new NodeSqlDatabase(path)));
}

function observe(model) {
  const states = [];
  const messages = [];
  const stopStates = model.subscribe((state) => states.push(state));
  const stopMessages = model.subscribeMessages((message) => messages.push(message));
  return { states, messages, stopStates, stopMessages };
}

const sample = readFileSync(resolve('test/fixtures/computer-organization.json'), 'utf8');
const sampleQuestions = QuestionFile.read(sample);

function question(stem, correctIndex = 0) {
  return new Question(
    SINGLE_CHOICE,
    stem,
    [new Option('甲'), new Option('乙'), new Option('丙')].map((option, index) => new Option(option.text, index === correctIndex))
  );
}

async function readActiveBank(path) {
  const database = new NodeSqlDatabase(path);
  try {
    const rows = await database.query('SELECT id FROM banks WHERE active = 1');
    return rows.length > 0 ? rows[0][0] : null;
  } finally {
    await database.close();
  }
}

test('初始加载：空库快照、订阅即时回调、重复加载幂等、取消订阅生效', async () => {
  const path = tempDbPath('initial.db');
  const model = createModel(path);
  const events = observe(model);
  assert.equal(events.states.length, 1);
  assert.ok(events.states[0] instanceof AppState);
  assert.equal(events.states[0].loaded, false);
  assert.equal(model.loaded, false);
  assert.equal(model.study, null);
  assert.equal(model.loadError, null);
  assert.deepEqual(model.banks, []);
  await model.start();
  assert.equal(model.loaded, true);
  assert.equal(model.loadError, null);
  assert.equal(model.study, null);
  assert.deepEqual(model.banks, []);
  assert.equal(events.messages.length, 0);
  const last = events.states[events.states.length - 1];
  assert.equal(last.loaded, true);
  assert.equal(last.study, null);

  // 空库直接创建空题单（平板侧栏收藏组 +）：不产生 active/study，但目录立即可见。
  await model.createList('空题单', []);
  assert.equal(model.study, null);
  assert.equal(model.banks.length, 1);
  assert.equal(model.banks[0].name, '空题单');
  assert.equal(model.banks[0].isList, true);
  assert.equal(model.banks[0].size, 0);
  assert.equal(events.messages.length, 0);
  // 选择空题单被拒绝：toast 提示，状态与 active 不变。
  const beforeSelect = model.snapshot;
  await model.select(model.banks[0].id);
  assert.equal(events.messages.pop(), '无法打开这个题库。');
  assert.equal(model.snapshot, beforeSelect);
  assert.equal(model.study, null);

  const countAfterStart = events.states.length;
  events.stopStates();
  events.stopMessages();
  await model.start();
  assert.equal(events.states.length, countAfterStart, '取消订阅后不应再收到快照');
  assert.equal(model.banks.length, 1);
  assert.equal(model.banks[0].name, '空题单');
  await model.close();
});

test('加载失败展示错误并可重试；重试前先清空错误进入加载态', async () => {
  const path = tempDbPath('retry.db');
  let attempts = 0;
  const model = new StudyModel(async () => {
    attempts += 1;
    if (attempts === 1) {
      throw new Error('disk unavailable');
    }
    return new Library(new NodeSqlDatabase(path));
  });
  const events = observe(model);
  await model.start();
  assert.equal(attempts, 1);
  assert.equal(model.loaded, false);
  assert.equal(model.loadError, '无法打开题库，请检查设备存储空间。');
  assert.equal(events.messages.length, 0);
  assert.equal(events.states[events.states.length - 1].loadError, '无法打开题库，请检查设备存储空间。');
  const beforeRetry = events.states.length;
  await model.retry();
  assert.equal(attempts, 2);
  assert.equal(model.loaded, true);
  assert.equal(model.loadError, null);
  const retryStates = events.states.slice(beforeRetry);
  assert.ok(retryStates.length >= 2);
  assert.equal(retryStates[0].loaded, false);
  assert.equal(retryStates[0].loadError, null);
  assert.equal(retryStates[retryStates.length - 1].loaded, true);
  // 重试成功后的操作可用
  await model.importBank('新库', async () => QuestionFile.write([question('题干')]));
  assert.equal(model.study.bank.name, '新库');
  await model.close();
});

test('导入：文件读取失败与校验错误走 toast，成功后命名/自动命名/激活/文案正确', async () => {
  const path = tempDbPath('import.db');
  const model = createModel(path);
  const events = observe(model);
  await model.start();
  const questions = sampleQuestions.slice(0, 2);
  const text = QuestionFile.write(questions);

  await model.importBank('x', async () => {
    throw new Error('io');
  });
  assert.equal(events.messages.pop(), '导入失败，请检查文件是否可读。');
  assert.equal(model.study, null);

  await model.importBank(null, async () => '[');
  assert.equal(events.messages.pop(), 'JSON 格式或字段有误。请按题库示例检查文件。');
  assert.equal(model.study, null);

  await model.importBank(null, async () => '[]');
  assert.equal(events.messages.pop(), '题库中没有题目。');

  await model.importBank(null, async () => JSON.stringify([{ type: 2, stem: 'x', options: [{ text: 'a', correct: true }, { text: 'b' }] }]));
  assert.equal(events.messages.pop(), '数组第 1 项的题型不支持，目前仅支持单选题。');
  assert.equal(model.study, null);
  assert.deepEqual(model.banks, []);

  // 状态先更新，再发 toast；名称 trim 后保存。
  let studyWhenMessageArrived = null;
  const stop = model.subscribeMessages(() => {
    studyWhenMessageArrived = model.study;
  });
  await model.importBank('  自定义题库  ', async () => text);
  stop();
  assert.equal(events.messages.pop(), '已将 2 道题导入「自定义题库」');
  assert.ok(studyWhenMessageArrived !== null);
  assert.equal(studyWhenMessageArrived.bank.name, '自定义题库');
  assert.equal(model.study.bank.name, '自定义题库');
  assert.equal(model.study.bank.size, 2);
  assert.equal(model.study.position, 0);
  assert.equal(model.study.answer, null);
  assert.deepEqual(model.study.items.map((i) => plainQuestion(i.question)), questions.map(plainQuestion));
  assert.equal(model.banks.length, 1);
  assert.equal(events.states[events.states.length - 1].study.bank.id, model.study.bank.id);
  const firstBankId = model.study.bank.id;

  // 空名称 → 自动命名，新题库总被激活，旧 active 关闭。
  await model.importBank('   ', async () => text);
  assert.equal(events.messages.pop(), '已将 2 道题导入「未命名题库」');
  assert.notEqual(model.study.bank.id, firstBankId);
  assert.equal(model.study.bank.name, '未命名题库');
  assert.equal(model.banks.length, 2);

  await model.importBank('', async () => text);
  assert.equal(events.messages.pop(), '已将 2 道题导入「未命名题库 2」');
  assert.equal(model.banks.length, 3);

  await model.importBank(null, async () => text);
  assert.equal(events.messages.pop(), '已将 2 道题导入「未命名题库 3」');
  assert.equal(model.banks.length, 4);

  // 显式重名允许（参考实现不校验重名）。
  await model.importBank('未命名题库', async () => text);
  assert.equal(events.messages.pop(), '已将 2 道题导入「未命名题库」');
  assert.equal(model.banks.filter((bank) => bank.name === '未命名题库').length, 2);
  assert.equal(model.study.bank.name, '未命名题库');

  await model.close();
});

test('作答/翻题/查看与收起讲解即时持久化，重启恢复，操作串行执行', async () => {
  const path = tempDbPath('progress.db');
  const questions = sampleQuestions.slice(0, 3);
  let firstBankId;
  {
    const model = createModel(path);
    const events = observe(model);
    await model.start();
    await model.importBank('持久化', async () => QuestionFile.write(questions));
    assert.equal(events.messages.pop(), '已将 3 道题导入「持久化」');
    firstBankId = model.study.bank.id;
    assert.equal(model.study.position, 0);
    assert.equal(model.study.answer, null);
    await model.respond(1);
    assert.equal(model.study.answer, 1);
    await model.respond(-1);
    assert.equal(model.study.answer, -1);
    // 收起讲解：focus 当前下标清空答案（保留位置）
    await model.focus(model.study.position);
    assert.equal(model.study.answer, null);
    assert.equal(model.study.position, 0);
    // 翻题清空作答
    await model.focus(1);
    assert.equal(model.study.position, 1);
    assert.equal(model.study.answer, null);
    await model.respond(0);
    await model.focus(0);
    assert.equal(model.study.position, 0);
    assert.equal(model.study.answer, null);
    // 按 id 定位
    await model.focusById(model.study.items[1].id);
    assert.equal(model.study.position, 1);
    await model.respond(2);
    assert.equal(model.study.answer, 2);
    // 并发调用按提交顺序串行执行
    await Promise.all([model.focus(0), model.respond(0), model.focus(2), model.respond(1)]);
    assert.equal(model.study.position, 2);
    assert.equal(model.study.answer, 1);
    assert.equal(events.messages.length, 0);
    await model.close();
  }
  {
    const model = createModel(path);
    await model.start();
    assert.equal(model.loaded, true);
    assert.equal(model.study.bank.id, firstBankId);
    assert.equal(model.study.bank.name, '持久化');
    assert.equal(model.study.position, 2);
    assert.equal(model.study.answer, 1);
    assert.equal(model.study.items.length, 3);
    await model.close();
  }
});

test('运行期失败转为 toast 且不改动状态；空库进度操作失败同样提示', async () => {
  const path = tempDbPath('errors.db');
  const model = createModel(path);
  const events = observe(model);
  await model.start();
  // 空库时保存进度失败
  await model.respond(0);
  assert.equal(events.messages.pop(), '未能保存学习进度。');
  await model.close();

  const model2 = createModel(path);
  const events2 = observe(model2);
  await model2.start();
  const text = QuestionFile.write([question('题一'), question('题二')]);
  await model2.importBank('题库', async () => text);
  const studyBefore = model2.study;
  const snapshotBefore = model2.snapshot;

  await model2.select('missing-bank');
  assert.equal(events2.messages.pop(), '无法打开这个题库。');
  assert.equal(model2.study, studyBefore);
  assert.equal(model2.snapshot, snapshotBefore);

  // 重复题 id 触发唯一约束，事务回滚 → “未能创建题单。”
  const currentId = model2.study.current.id;
  await model2.createList('坏题单', [currentId, currentId]);
  assert.equal(events2.messages.pop(), '未能创建题单。');
  assert.equal(model2.study, studyBefore);
  assert.equal(model2.banks.length, 1);

  // 位置越界属于内部非法参数 → fallback
  await model2.focus(99);
  assert.equal(events2.messages.pop(), '未能保存学习进度。');
  assert.equal(model2.study, studyBefore);

  await model2.openQuestion('missing-bank', currentId);
  assert.equal(events2.messages.pop(), '无法打开这道题。');
  assert.equal(model2.snapshot, snapshotBefore);

  await model2.openQuestion(model2.study.bank.id, 'missing-question');
  assert.equal(events2.messages.pop(), '无法打开这道题。');
  assert.equal(model2.snapshot, snapshotBefore);

  // 导出写入失败 fallback
  await model2.exportBank(model2.study.bank.id, async () => {
    throw new Error('denied');
  });
  assert.equal(events2.messages.pop(), '导出失败，请检查文件写入权限。');
  assert.equal(model2.snapshot, snapshotBefore);

  await model2.close();
});

test('导出：成功 toast、可导出非当前题库且不切换进度、空题单导出 []', async () => {
  const path = tempDbPath('export.db');
  const model = createModel(path);
  const events = observe(model);
  await model.start();
  const questions = sampleQuestions.slice(0, 3);
  await model.importBank('甲', async () => QuestionFile.write(questions));
  const bankA = model.banks.find((bank) => bank.name === '甲');
  await model.importBank('乙', async () => QuestionFile.write([question('乙题')]));
  const activeStudy = model.study;
  const activeBankId = activeStudy.bank.id;
  let exported = '';
  await model.exportBank(bankA.id, async (json) => {
    exported = json;
  });
  assert.equal(events.messages.pop(), '题库已导出');
  assert.equal(exported, QuestionFile.write(questions));
  assert.equal(model.study, activeStudy);
  assert.equal(model.study.bank.id, activeBankId);

  await model.createList('空题单', []);
  const empty = model.banks.find((bank) => bank.name === '空题单');
  let emptyExport = '';
  await model.exportBank(empty.id, async (json) => {
    emptyExport = json;
  });
  assert.equal(events.messages.pop(), '题库已导出');
  assert.equal(emptyExport, '[]');
  assert.equal(model.study.bank.id, activeBankId);
  await model.close();
});

test('题单/收藏/重命名/移除/跨题库打开题目的完整状态流转', async () => {
  const path = tempDbPath('flows.db');
  const questions = sampleQuestions.slice(0, 3);
  const model = createModel(path);
  const events = observe(model);
  await model.start();
  await model.importBank('原题库', async () => QuestionFile.write(questions));
  assert.equal(events.messages.pop(), '已将 3 道题导入「原题库」');
  const originalId = model.study.bank.id;
  const q2 = model.study.items[1].id;
  await model.focus(1);
  await model.respond(1);

  // 从学习页创建题单：不切换 active/study，当前题立即 saved
  await model.createList('  重点  ', [model.study.current.id]);
  assert.equal(model.study.bank.id, originalId);
  assert.equal(model.study.position, 1);
  assert.equal(model.study.answer, 1);
  const created = model.banks.find((bank) => bank.name === '重点');
  assert.ok(created);
  assert.equal(created.isList, true);
  assert.equal(created.size, 1);
  const createdId = created.id;
  assert.equal(model.study.current.saved, true);
  assert.ok(model.study.current.listIds.has(createdId));
  assert.equal(model.study.banks.length, 2);
  assert.equal(events.messages.length, 0);

  // 空题单不切换
  await model.createList('空题单', []);
  const empty = model.banks.find((bank) => bank.name === '空题单');
  assert.equal(empty.size, 0);
  assert.equal(model.study.bank.id, originalId);

  // 书签菜单勾选/取消题单
  await model.toggleList(empty.id);
  assert.equal(model.study.current.saved, true);
  assert.ok(model.study.current.listIds.has(empty.id));
  assert.equal(model.banks.find((bank) => bank.id === empty.id).size, 1);
  await model.toggleList(empty.id);
  assert.equal(model.study.current.listIds.has(empty.id), false);
  assert.equal(model.banks.find((bank) => bank.id === empty.id).size, 0);
  assert.equal(model.study.current.saved, true);
  assert.ok(model.study.current.listIds.has(createdId));

  // 切换题单：各自保留进度
  await model.select(createdId);
  assert.equal(model.study.bank.id, createdId);
  assert.equal(model.study.position, 0);
  assert.equal(model.study.answer, null);
  await model.respond(-1);
  await model.select(originalId);
  assert.equal(model.study.position, 1);
  assert.equal(model.study.answer, 1);
  await model.select(createdId);
  assert.equal(model.study.answer, -1);

  // 导入第二题库，active 切换；跨题库打开题目
  const extra = question('额外题目');
  await model.importBank('第二题库', async () => QuestionFile.write([extra]));
  assert.equal(events.messages.pop(), '已将 1 道题导入「第二题库」');
  assert.equal(model.study.bank.name, '第二题库');
  const secondBankId = model.study.bank.id;
  assert.equal(await readActiveBank(path), secondBankId);

  // 已移除/不存在题目：提示失败，不崩溃，状态与 active 都不变
  const beforeStale = model.snapshot;
  await model.openQuestion(originalId, 'missing-question');
  assert.equal(events.messages.pop(), '无法打开这道题。');
  assert.equal(model.snapshot, beforeStale);
  assert.equal(await readActiveBank(path), secondBankId, '失败的跨库打开应恢复原 active');
  await model.openQuestion('missing-bank', 'missing-question');
  assert.equal(events.messages.pop(), '无法打开这道题。');
  assert.equal(model.snapshot, beforeStale);
  await model.openQuestion(originalId, 'another-missing');
  assert.equal(events.messages.pop(), '无法打开这道题。');
  assert.equal(model.snapshot, beforeStale);
  assert.equal(await readActiveBank(path), secondBankId);

  // 跨库打开目标题库当前题：保留该题库自身作答（focus 当前题返回自身）
  await model.openQuestion(originalId, q2);
  assert.equal(model.study.bank.id, originalId);
  assert.equal(model.study.current.id, q2);
  assert.equal(model.study.answer, 1);
  assert.equal(await readActiveBank(path), originalId);
  // 打开同题库另一题：清空作答并持久化
  const q1 = model.study.items[0].id;
  await model.openQuestion(originalId, q1);
  assert.equal(model.study.current.id, q1);
  assert.equal(model.study.answer, null);
  assert.equal(model.study.position, 0);

  // 重命名：trim、保持 active 与进度、立即反映在列表
  await model.rename(originalId, '  新名字  ');
  assert.equal(model.study.bank.name, '新名字');
  assert.equal(model.study.bank.id, originalId);
  assert.equal(model.study.position, 0);
  assert.equal(model.study.answer, null);
  assert.equal(model.banks.find((bank) => bank.id === originalId).name, '新名字');
  assert.equal(events.messages.length, 0);

  // 移除 active 题库：由最小 id 的非空题库接替（重点是当前最小 id 的非空项）
  await model.remove(originalId);
  assert.equal(model.study.bank.id, createdId);
  assert.equal(model.study.position, 0);
  assert.equal(model.study.answer, -1);
  assert.equal(model.study.items.length, 1);
  assert.deepEqual(model.banks.map((bank) => bank.id).includes(originalId), false);
  // 移除非当前题库：active 不变
  await model.remove(secondBankId);
  assert.equal(model.study.bank.id, createdId);
  // 移除空题单：active 不变
  await model.remove(empty.id);
  assert.equal(model.study.bank.id, createdId);
  // 移除当前题库且无其他非空项（空题单也已移除）：无 active
  await model.remove(createdId);
  assert.equal(model.study, null);
  assert.deepEqual(model.banks, []);
  assert.equal(await readActiveBank(path), null);
  await model.close();

  // 重启后仍为空库（仅剩的题目已随引用清理）
  const reopened = createModel(path);
  await reopened.start();
  assert.equal(reopened.study, null);
  assert.deepEqual(reopened.banks, []);
  await reopened.close();
});

test('题单移除当前题：顺延/回退与 active fallback 在状态层同步', async () => {
  const path = tempDbPath('list-flow.db');
  const model = createModel(path);
  const events = observe(model);
  await model.start();
  const questions = sampleQuestions.slice(0, 3);
  await model.importBank('原题库', async () => QuestionFile.write(questions));
  assert.equal(events.messages.pop(), '已将 3 道题导入「原题库」');
  const originalId = model.study.bank.id;
  const ids = model.study.items.map((item) => item.id);
  await model.createList('题单', ids);
  const list = model.banks.find((bank) => bank.name === '题单');
  await model.select(list.id);
  await model.focus(1);
  await model.respond(1);
  // 移除当前第 2 题（下标 1）：顺延到下标 2，清空作答
  const removed = model.study.current;
  await model.toggleList(list.id);
  assert.equal(model.study.bank.id, list.id);
  assert.equal(model.study.current.id, ids[2]);
  assert.equal(model.study.answer, null);
  assert.equal(model.study.bank.size, 2);
  assert.equal(model.banks.find((bank) => bank.id === list.id).size, 2);
  const dbCheck = new NodeSqlDatabase(path);
  const stillLinked = await dbCheck.query(
    'SELECT COUNT(*) FROM bank_questions WHERE bank = ? AND question = ?',
    [originalId, removed.id]
  );
  await dbCheck.close();
  assert.equal(stillLinked[0][0], 1, '原题仍在原题库中');
  assert.equal(model.study.current.listIds.has(list.id), true);
  // 移除当前末题：回退到最大剩余 UUID（ids[0]）
  await model.toggleList(list.id);
  assert.equal(model.study.current.id, ids[0]);
  assert.equal(model.study.answer, null);
  assert.equal(model.study.bank.size, 1);
  // 移除最后一题：题单变空并失去 active，回退到最小非空题库（原题库）
  await model.toggleList(list.id);
  assert.equal(model.study.bank.id, originalId);
  assert.equal(model.study.bank.isList, false);
  assert.equal(model.study.items.length, 3);
  assert.equal(model.banks.find((bank) => bank.id === list.id).size, 0);
  await model.remove(list.id);
  assert.equal(model.study.bank.id, originalId);
  assert.equal(model.banks.length, 1);
  assert.equal(events.messages.length, 0);
  await model.close();
});

test('搜索接口：每页 64、分页游标、空白返回空、未加载时 reject', async () => {
  const path = tempDbPath('search.db');
  const model = createModel(path);
  await assert.rejects(() => model.search('x', 0));
  await model.start();
  const options = [new Option('甲', true), new Option('乙')];
  const questions = Array.from({ length: 80 }, (_, index) => new Question(SINGLE_CHOICE, '匹配样本 ' + index, options));
  await model.importBank('搜索', async () => QuestionFile.write(questions));
  const first = await model.search('匹配样本', 0);
  assert.equal(first.length, 64);
  const second = await model.search('匹配样本', first[first.length - 1].cursor);
  assert.equal(second.length, 16);
  assert.equal(second[15].stem, '匹配样本 79');
  const third = await model.search('匹配样本', second[second.length - 1].cursor);
  assert.deepEqual(third, []);
  assert.deepEqual(await model.search('   ', 0), []);
  const all = await model.search('单选题', 0);
  assert.equal(all.length, 64);
  // 搜索不改变学习状态
  assert.equal(model.study.bank.name, '搜索');
  assert.equal(model.study.position, 0);
  await model.close();
});

test('打开题目的持久化与重启恢复跨题库 active', async () => {
  const path = tempDbPath('open.db');
  const model = createModel(path);
  await model.start();
  await model.importBank('甲', async () => QuestionFile.write([question('甲一'), question('甲二')]));
  const bankA = model.study.bank.id;
  const targetId = model.study.items[1].id;
  await model.importBank('乙', async () => QuestionFile.write([question('乙一')]));
  assert.equal(model.study.bank.name, '乙');
  await model.openQuestion(bankA, targetId);
  assert.equal(model.study.bank.id, bankA);
  assert.equal(model.study.current.id, targetId);
  await model.respond(1);
  await model.close();
  const reopened = createModel(path);
  await reopened.start();
  assert.equal(reopened.study.bank.id, bankA);
  assert.equal(reopened.study.current.id, targetId);
  assert.equal(reopened.study.answer, 1);
  await reopened.close();
});

test('状态快照不可变：旧快照不随新操作变化，导入后 restored', async () => {
  const path = tempDbPath('immutable.db');
  const model = createModel(path);
  const events = observe(model);
  await model.start();
  await model.importBank('库', async () => QuestionFile.write([question('一'), question('二')]));
  const snapshot = model.snapshot;
  const oldStudy = snapshot.study;
  const before = plainStudy(oldStudy);
  await model.focus(1);
  await model.respond(1);
  assert.deepEqual(plainStudy(oldStudy), before, '旧快照/旧 Study 对象不应被修改');
  assert.equal(snapshot.study, oldStudy);
  assert.notEqual(model.snapshot, snapshot);
  assert.equal(model.study.position, 1);
  assert.equal(model.study.answer, 1);
  assert.equal(events.states[events.states.length - 1], model.snapshot);
  await model.close();
});
