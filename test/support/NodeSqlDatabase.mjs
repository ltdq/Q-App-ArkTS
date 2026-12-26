import { DatabaseSync } from 'node:sqlite';

// SqlDatabase 的 Node 实现（真实 SQLite，经 node:sqlite）。事务固定在同一连接上执行。
export class NodeSqlDatabase {
  constructor(path) {
    this.db = new DatabaseSync(path);
  }

  async exec(sql, args = []) {
    this.db.prepare(sql).run(...args);
  }

  async query(sql, args = []) {
    const rows = this.db.prepare(sql).all(...args);
    return rows.map((row) => Object.values(row));
  }

  async runInTransaction(work) {
    this.db.exec('BEGIN IMMEDIATE');
    try {
      await work(this);
      this.db.exec('COMMIT');
    } catch (error) {
      try {
        this.db.exec('ROLLBACK');
      } catch (rollbackError) {
      }
      throw error;
    }
  }

  async close() {
    this.db.close();
  }
}

export function countRows(database, table) {
  return database.query('SELECT COUNT(*) FROM ' + table).then((rows) => rows[0][0]);
}
