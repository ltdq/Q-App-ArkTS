import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

import uuidPkg from '../.test-build/out/model/Uuid.js';
import modelsPkg from '../.test-build/out/model/Models.js';
import qfPkg from '../.test-build/out/model/QuestionFile.js';
import errorsPkg from '../.test-build/out/model/Errors.js';

const {
  uuidV7,
  uuidToBytes,
  uuidFromBytes,
  uuidCompare
} = uuidPkg;
const {
  SINGLE_CHOICE,
  Option,
  Question,
  Bank,
  Item,
  Study,
  SearchHit,
  isBlankText,
  questionHeading,
  questionMatches,
  questionMatchDetail,
  questionSearchDetail,
  excerpt
} = modelsPkg;
const { QuestionFile } = qfPkg;
const { UserFacingError } = errorsPkg;

const FORMAT_ERROR = 'JSON 格式或字段有误。请按题库示例检查文件。';

function expectReadError(source, message) {
  assert.throws(
    () => QuestionFile.read(source),
    (error) => {
      assert.ok(error instanceof UserFacingError, '应为 UserFacingError');
      assert.equal(error.message, message);
      return true;
    }
  );
}

function validJson(overrides = {}) {
  const question = {
    type: 1,
    stem: '题干',
    options: [{ text: '甲' }, { text: '乙', correct: true }],
    analysis: '解析',
    topic: '知识点',
    ...overrides
  };
  return JSON.stringify([question]);
}

test('UUID v7：版本/变体正确、16 字节往返、单调递增且不重复', () => {
  const ids = [];
  for (let i = 0; i < 4000; i++) {
    ids.push(uuidV7());
  }
  const pattern = /^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;
  const seen = new Set();
  let previous = '';
  for (const id of ids) {
    assert.match(id, pattern);
    assert.ok(!seen.has(id), 'UUID 不应重复');
    seen.add(id);
    assert.ok(previous < id, 'UUID 字符串应严格递增: ' + previous + ' -> ' + id);
    previous = id;
    const bytes = uuidToBytes(id);
    assert.equal(bytes.length, 16);
    assert.equal(bytes[6] >> 4, 7);
    assert.equal(bytes[8] >> 6, 2);
    assert.equal(uuidFromBytes(bytes), id);
    assert.equal(uuidCompare(id, id), 0);
  }
  assert.equal(uuidCompare(ids[0], ids[1]), -1);
  assert.equal(uuidCompare(ids[1], ids[0]), 1);
  // 同一毫秒内批量生成（循环紧邻）仍然单调。
  const burst = [];
  for (let i = 0; i < 200; i++) {
    burst.push(uuidV7());
  }
  assert.deepEqual(burst, [...burst].sort());
  assert.equal(new Set(burst).size, burst.length);
  assert.throws(() => uuidToBytes('not-a-uuid'));
  assert.throws(() => uuidFromBytes(new Uint8Array(15)));
});

test('严格 JSON 校验：语法/字段结构错误使用统一文案', () => {
  const malformed = [
    '',
    '   ',
    '[',
    '[{]',
    '[{"type":1,"stem":"题干","options":[{"text":"甲"},{"text":"乙","correct":true}]},]',
    '[{"type":1,"stem":"题干","options":[{"text":"甲"},{"text":"乙","correct":true}]}] trailing',
    '{type:1}',
    "[{'type':1}]",
    '{"type":1}',
    'null',
    '1',
    '"text"',
    '[{"type":01,"stem":"题干","options":[{"text":"甲"},{"text":"乙","correct":true}]}]',
    '[{"type":1,"stem":"题干","options":[{"text":"甲"},{"text":"乙","correct":true}]}] // comment',
    '[{"type":1,"stem":"bad\\x","options":[{"text":"甲"},{"text":"乙","correct":true}]}]',
    '[{"type":1,"stem":"line\nbreak","options":[{"text":"甲"},{"text":"乙","correct":true}]}]'
  ];
  for (const source of malformed) {
    expectReadError(source, FORMAT_ERROR);
  }
});

test('严格 JSON 校验：字段缺失、类型错误、未知字段与 id 均拒绝', () => {
  const base = { type: 1, stem: '题干', options: [{ text: '甲' }, { text: '乙', correct: true }] };
  const sources = [
    JSON.stringify([{ stem: base.stem, options: base.options }]),
    JSON.stringify([{ type: '1', stem: base.stem, options: base.options }]),
    JSON.stringify([{ type: '单选题', stem: base.stem, options: base.options }]),
    '[{"type":1.0,"stem":"题干","options":[{"text":"甲"},{"text":"乙","correct":true}]}]',
    JSON.stringify([{ type: 1, options: base.options }]),
    JSON.stringify([{ type: 1, stem: 3, options: base.options }]),
    JSON.stringify([{ type: 1, stem: base.stem }]),
    JSON.stringify([{ type: 1, stem: base.stem, options: 'x' }]),
    JSON.stringify([{ type: 1, stem: base.stem, options: [{ text: '甲' }, '乙'] }]),
    JSON.stringify([{ type: 1, stem: base.stem, options: [{ text: '甲' }, { correct: true }] }]),
    JSON.stringify([{ type: 1, stem: base.stem, options: [{ text: '甲' }, { text: '乙', correct: 1 }] }]),
    JSON.stringify([{ type: 1, stem: base.stem, options: [{ text: '甲' }, { text: '乙', correct: true, extra: 1 }] }]),
    JSON.stringify([{ type: 1, stem: base.stem, options: base.options, analysis: 5 }]),
    JSON.stringify([{ type: 1, stem: base.stem, options: base.options, analysis: null }]),
    JSON.stringify([{ type: 1, stem: base.stem, options: base.options, topic: [] }]),
    JSON.stringify([{ id: 1, ...base }]),
    JSON.stringify([{ ...base, extra: 'x' }]),
    JSON.stringify([null]),
    JSON.stringify([[]])
  ];
  for (const source of sources) {
    expectReadError(source, FORMAT_ERROR);
  }
  // 结构错误优先于语义校验（先整表解码再逐项校验，与 kotlinx.serialization 一致）。
  expectReadError(
    '[{"type":0,"stem":"","options":[]},{"type":1,"stem":"题干"}]',
    FORMAT_ERROR
  );
});

test('JSON 校验：语义错误按项号与顺序给出对应文案', () => {
  expectReadError('[]', '题库中没有题目。');
  expectReadError(validJson({ type: 0 }), '数组第 1 项的题型不支持，目前仅支持单选题。');
  expectReadError(validJson({ type: 2 }), '数组第 1 项的题型不支持，目前仅支持单选题。');
  expectReadError(validJson({ type: 1, stem: '' }), '数组第 1 项缺少题干。');
  expectReadError(validJson({ type: 1, stem: ' \t\n' }), '数组第 1 项缺少题干。');
  expectReadError(validJson({ type: 1, stem: '\u3000' }), '数组第 1 项缺少题干。');
  expectReadError(
    validJson({ type: 1, options: [{ text: '甲', correct: true }] }),
    '数组第 1 项需要 2 至 26 个非空选项。'
  );
  const many = Array.from({ length: 27 }, (_, i) => ({ text: '选项' + i, correct: i === 0 }));
  expectReadError(
    validJson({ type: 1, options: many }),
    '数组第 1 项需要 2 至 26 个非空选项。'
  );
  expectReadError(
    validJson({ type: 1, options: [{ text: '甲', correct: true }, { text: ' ' }] }),
    '数组第 1 项需要 2 至 26 个非空选项。'
  );
  expectReadError(
    validJson({ type: 1, options: [{ text: '甲' }, { text: '乙' }] }),
    '数组第 1 项必须有且只有一个正确选项。'
  );
  expectReadError(
    validJson({ type: 1, options: [{ text: '甲', correct: true }, { text: '乙', correct: true }] }),
    '数组第 1 项必须有且只有一个正确选项。'
  );
  // 第 2 项 + 校验顺序：type → stem → options → correct。
  const two = [
    { type: 1, stem: '题干一', options: [{ text: '甲' }, { text: '乙', correct: true }] },
    { type: 3, stem: '', options: [{ text: '甲' }, { text: '乙', correct: true }] }
  ];
  expectReadError(JSON.stringify(two), '数组第 2 项的题型不支持，目前仅支持单选题。');
  two[1] = { type: 1, stem: '', options: [{ text: '甲' }, { text: '乙', correct: true }] };
  expectReadError(JSON.stringify(two), '数组第 2 项缺少题干。');
  two[1] = { type: 1, stem: '题干二', options: [{ text: '甲' }, { text: '乙', correct: true }] };
  assert.equal(QuestionFile.read(JSON.stringify(two)).length, 2);
});

test('严格解析：允许 2–26 个选项、省略 analysis/topic/correct，且默认值正确', () => {
  const minimal = '[{"type":1,"stem":"题干","options":[{"text":"甲","correct":true},{"text":"乙"}]}]';
  const parsed = QuestionFile.read(minimal);
  assert.equal(parsed.length, 1);
  assert.equal(parsed[0].analysis, '');
  assert.equal(parsed[0].topic, '');
  assert.equal(parsed[0].options[1].correct, false);
  assert.equal(parsed[0].options[0].correct, true);
  const parsedDefault = QuestionFile.read('[{"type":1,"stem":"题干","options":[{"text":"甲"},{"text":"乙","correct":true}]}]');
  assert.equal(parsedDefault[0].options[0].correct, false);
  for (let count = 2; count <= 26; count++) {
    const options = Array.from({ length: count }, (_, i) => ({ text: '选项' + i, correct: i === count - 1 }));
    const questions = QuestionFile.read(validJson({ type: 1, options }));
    assert.equal(questions[0].options.length, count);
  }
});

test('JSON 读写：保留换行/引号/反斜杠/Unicode，导出省略默认字段且不写 id', () => {
  const question = new Question(
    SINGLE_CHOICE,
    '第一行\n第二行 "引号" \\反斜杠\t制表符',
    [new Option('选项 "A"', true), new Option('选项\nB'), new Option('emoji 😀')],
    '解析\n**加粗** `code` $x^2$',
    '知识点'
  );
  const json = QuestionFile.write([question]);
  assert.ok(json.includes('"type": 1'));
  assert.ok(!json.includes('"id"'));
  assert.ok(json.includes('"correct": true'));
  assert.ok(!json.includes('"correct": false'));
  assert.ok(json.endsWith(']'));
  assert.equal(QuestionFile.write([]), '[]');
  const back = QuestionFile.read(json);
  assert.deepEqual(back.map((q) => ({
    type: q.type,
    stem: q.stem,
    options: q.options.map((o) => ({ text: o.text, correct: o.correct })),
    analysis: q.analysis,
    topic: q.topic
  })), [{
    type: 1,
    stem: question.stem,
    options: question.options.map((o) => ({ text: o.text, correct: o.correct })),
    analysis: question.analysis,
    topic: question.topic
  }]);
  // 默认字段省略
  const bare = new Question(1, '题干', [new Option('甲', true), new Option('乙')]);
  const bareJson = QuestionFile.write([bare]);
  assert.ok(!bareJson.includes('"analysis"'));
  assert.ok(!bareJson.includes('"topic"'));
  assert.ok(!bareJson.includes('"correct": false'));
  assert.deepEqual(QuestionFile.read(bareJson)[0].options.map((o) => o.correct), [true, false]);
  // 导出结果再导出应稳定（幂等）。
  assert.equal(QuestionFile.write(QuestionFile.read(json)), json);
  // 非空 topic 保留原始空白
  const spaced = new Question(1, '题干', [new Option('甲', true), new Option('乙')], '', ' 知识 点 ');
  const spacedBack = QuestionFile.read(QuestionFile.write([spaced]));
  assert.equal(spacedBack[0].topic, ' 知识 点 ');
});

test('样例题库：173 题、4 选项，JSON 往返与已知答案', () => {
  const source = readFileSync(resolve('test/fixtures/computer-organization.json'), 'utf8');
  const questions = QuestionFile.read(source);
  assert.equal(questions.length, 173);
  for (const question of questions) {
    assert.equal(question.type, 1);
    assert.equal(question.options.length, 4);
    assert.ok(question.analysis.trim().length > 0);
    assert.equal(question.options.filter((o) => o.correct).length, 1);
    for (const field of [question.stem, question.analysis, question.topic, ...question.options.map((o) => o.text)]) {
      assert.ok(!/[\u0000-\u0008\u000b\u000c\u000e-\u001f]/.test(field), '字段不应含非法控制字符');
    }
  }
  const exported = QuestionFile.write(questions);
  assert.ok(!exported.includes('"id"'));
  const reread = QuestionFile.read(exported);
  assert.equal(reread.length, 173);
  assert.equal(QuestionFile.write(reread), exported);
  const answer = (fragment) => {
    const question = questions.find((q) => q.stem.includes(fragment));
    assert.ok(question, '找不到题干：' + fragment);
    return question.options.find((o) => o.correct).text;
  };
  assert.equal(answer('共有几次命中 Cache'), '1 次');
  assert.equal(answer('硬件只自动保存断点和处理器状态'), '只有处于中断允许状态，CPU 才能响应这类请求');
  assert.equal(answer('该芯片至少需要多少个引脚'), '23 个');
});

test('heading/matches/matchDetail/excerpt 与参考语义一致', () => {
  const base = new Question(
    1,
    '题干',
    [new Option('甲'), new Option('乙', true)],
    '**解析**',
    ''
  );
  assert.equal(questionHeading(base), '单选题');
  assert.equal(questionHeading(new Question(1, '题干', base.options, '', ' 知识点 ')), ' 知识点 ');
  assert.equal(questionHeading(new Question(1, '题干', base.options, '', '\u3000')), '单选题');
  assert.equal(isBlankText('\t\n'), true);
  assert.equal(isBlankText(' a '), false);

  const ip = new Question(1, 'IPv4 地址有 32 位吗？', [new Option('甲'), new Option('乙', true)], '**解析**', 'IP 地址');
  assert.equal(questionMatches(ip, '32'), true);
  assert.equal(questionMatches(ip, 'ip 地址'), true);
  assert.equal(questionMatches(ip, 'ipv4'), true);
  assert.equal(questionMatches(ip, '1'), false);
  assert.equal(questionMatches(ip, '单选题'), true);
  assert.equal(questionMatches(ip, '单'), true);
  assert.equal(questionMatches(ip, '不存在'), false);
  assert.equal(questionMatches(ip, '乙'), true);
  assert.equal(questionMatches(ip, '解析'), true);

  const knowledge = new Question(
    1,
    '题干',
    [new Option('甲'), new Option('乙', true)],
    '分析'.repeat(40) + 'CPU 时钟',
    '知识点'
  );
  for (const query of ['知识', '题干', '乙', 'cpu', '单选题']) {
    assert.equal(questionMatches(knowledge, query), true, '应匹配 ' + query);
  }
  assert.ok(questionMatchDetail(knowledge, 'cpu').includes('CPU 时钟'));
  assert.ok(questionMatchDetail(knowledge, 'cpu').startsWith('解析 · '));
  assert.ok(questionMatchDetail(knowledge, '乙').startsWith('选项 · '));
  assert.equal(questionMatchDetail(knowledge, '知识'), '');
  assert.equal(questionMatchDetail(knowledge, '题干'), '');
  assert.equal(questionMatchDetail(knowledge, ''), '');
  assert.equal(questionMatchDetail(knowledge, '不存在'), '');
  assert.equal(questionMatchDetail(knowledge, '单选题'), '单选题');
  assert.equal(questionSearchDetail(knowledge, '单选题'), '单选题');
  assert.equal(questionSearchDetail(knowledge, '单'), '单选题');
  assert.equal(questionSearchDetail(base, '单选题'), '');
  assert.equal(questionSearchDetail(base, '单'), '');
  // 参考实现的两处 detail 分支在“topic 本身含 单选题”时不同，应分别保留。
  const tricky = new Question(1, '题干', base.options, '解析', '单选题专练');
  assert.equal(questionSearchDetail(tricky, '单选题'), '单选题');
  assert.equal(questionMatchDetail(tricky, '单选题'), '');
});

test('excerpt：前 12 后 64 码元、换行替换空格、首尾省略号', () => {
  const text = '0123456789ABCDEF' + 'x' + 'MATCH' + 'y'.repeat(80);
  const result = excerpt(text, 'match');
  // 命中位置 17，起点 5，终点 69
  assert.equal(result, '…' + text.slice(5, 69) + '…');
  const withNewline = 'a'.repeat(20) + '\n' + 'needle' + '\n' + 'b'.repeat(80);
  const excerpted = excerpt(withNewline, 'needle');
  assert.ok(!excerpted.includes('\n'));
  assert.ok(excerpted.includes('needle'));
  assert.ok(excerpted.startsWith('…'));
  assert.ok(excerpted.endsWith('…'));
  const short = excerpt('short needle', 'needle');
  assert.equal(short, 'short needle');
  assert.equal(excerpt('x'.repeat(100), 'x').length, 65);
  // 大小写不敏感查找位置
  assert.ok(excerpt('前缀'.repeat(10) + 'Cache Line' + '后缀'.repeat(30), 'cache').includes('Cache Line'));
});

test('模型基础：Item.saved、Study.focus/respond/focusById', () => {
  const options = [new Option('甲'), new Option('乙', true)];
  const items = [new Item(new Question(1, '题一', options)), new Item(new Question(1, '题二', options))];
  assert.equal(items[0].saved, false);
  const saved = new Item(new Question(1, '题三', options), undefined, new Set(['list']));
  assert.equal(saved.saved, true);
  assert.ok(saved.id.length === 36);
  const bank = new Bank(uuidV7(), '题库', items.length);
  const study = new Study([bank], bank, items, 0);
  assert.equal(study.current.id, items[0].id);
  const answered = study.respond(1);
  assert.equal(answered.answer, 1);
  assert.equal(study.answer, null);
  const moved = answered.focus(1);
  assert.equal(moved.position, 1);
  assert.equal(moved.answer, null);
  assert.equal(answered.focusById(items[0].id), answered);
  const jumped = answered.focusById(items[1].id);
  assert.equal(jumped.position, 1);
  assert.equal(jumped.answer, null);
  assert.throws(() => answered.focusById('missing'));
  assert.throws(() => study.focus(2));
  assert.throws(() => study.focus(-1));
  const hit = new SearchHit(bank.id, items[0].id, '单选题', '题一', '', 7);
  assert.equal(hit.cursor, 7);
});
