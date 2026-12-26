// 存储层与具体 SQLite 驱动之间的最小接口。应用使用 RdbDatabase（@kit.ArkData）；
// 纯逻辑测试用 Node 的 node:sqlite 实现同一接口，从而直接执行 Library 的真实 SQL。
export type SqlValue = string | number | null;
export type SqlRow = SqlValue[];

export interface SqlExecutor {
  exec(sql: string, args?: SqlValue[]): Promise<void>;
  query(sql: string, args?: SqlValue[]): Promise<SqlRow[]>;
}

export interface SqlDatabase extends SqlExecutor {
  runInTransaction(work: (tx: SqlExecutor) => Promise<void>): Promise<void>;
  close(): Promise<void>;
}
