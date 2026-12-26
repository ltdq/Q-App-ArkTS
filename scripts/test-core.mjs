#!/usr/bin/env node
// 纯核心自测：把与 @kit 无关的 .ets 源码复制为 .ts，用 SDK 自带 tsc 编译后，用 Node 的
// node:sqlite 作为 SqlDatabase 实现，直接执行真实的 Library / StudyModel 代码。
// 用法：source /home/cy/OHOS/env.sh && node scripts/test-core.mjs
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const buildDir = join(root, '.test-build');
const srcDir = join(buildDir, 'src');
const outDir = join(buildDir, 'out');
const sources = [
  'model/Errors.ets',
  'model/Uuid.ets',
  'model/Models.ets',
  'model/Json.ets',
  'model/QuestionFile.ets',
  'data/Database.ets',
  'data/Library.ets',
  'state/StudyModel.ets'
];

const tscCandidates = [
  process.env.QNA_TSC,
  '/home/cy/OHOS/harmonyos/command-line-tools/ohpm/node_modules/typescript/bin/tsc',
  '/home/cy/OHOS/harmonyos/command-line-tools/hvigor/hvigor-ohos-plugin/node_modules/typescript/bin/tsc'
].filter(Boolean);
const tsc = tscCandidates.find((candidate) => existsSync(candidate));
if (!tsc) {
  console.error('找不到 tsc。请 source /home/cy/OHOS/env.sh 或设置 QNA_TSC 指向 TypeScript 的 tsc。');
  process.exit(1);
}

rmSync(buildDir, { recursive: true, force: true });
for (const rel of sources) {
  const from = join(root, 'entry/src/main/ets', rel);
  const to = join(srcDir, rel.replace(/\.ets$/, '.ts'));
  mkdirSync(dirname(to), { recursive: true });
  writeFileSync(to, readFileSync(from, 'utf8'));
}
writeFileSync(join(buildDir, 'tsconfig.json'), JSON.stringify({
  compilerOptions: {
    strict: true,
    target: 'ES2021',
    lib: ['ES2021'],
    module: 'CommonJS',
    moduleResolution: 'Node',
    rootDir: srcDir,
    outDir: outDir,
    skipLibCheck: true,
    noEmitOnError: true
  },
  include: [join(srcDir, '**/*.ts')]
}, null, 2));

const compile = spawnSync(process.execPath, [tsc, '-p', join(buildDir, 'tsconfig.json')], {
  cwd: root,
  stdio: 'inherit'
});
if (compile.status !== 0) {
  console.error('TypeScript 编译失败，停止测试。');
  process.exit(compile.status ?? 1);
}

const run = spawnSync(process.execPath, ['--test', '--test-reporter=spec', 'test/model.test.mjs', 'test/library.test.mjs', 'test/store.test.mjs'], {
  cwd: root,
  stdio: 'inherit',
  env: { ...process.env, NODE_NO_WARNINGS: '1' }
});
process.exit(run.status ?? 1);
