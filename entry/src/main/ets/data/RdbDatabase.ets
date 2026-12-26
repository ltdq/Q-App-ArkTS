import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { SqlDatabase, SqlExecutor, SqlRow, SqlValue } from './Database';

function toBindArgs(args: SqlValue[]): Array<relationalStore.ValueType> {
  const bindArgs: Array<relationalStore.ValueType> = [];
  for (let i = 0; i < args.length; i++) {
    bindArgs.push(args[i]);
  }
  return bindArgs;
}

function toSqlValue(value: relationalStore.ValueType): SqlValue {
  if (value === null) {
    return null;
  }
  if (typeof value === 'string') {
    return value;
  }
  if (typeof value === 'number') {
    return value;
  }
  throw new Error('数据库返回了不支持的列类型');
}

// relationalStore 适配器：库文件位于应用沙箱的数据库目录（由系统按 StoreConfig.name 创建）。
export class RdbDatabase implements SqlDatabase {
  private store: relationalStore.RdbStore;
  private activeTransaction: relationalStore.Transaction | null = null;

  private constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }

  static async open(context: common.Context, name: string): Promise<RdbDatabase> {
    const config: relationalStore.StoreConfig = {
      name: name,
      securityLevel: relationalStore.SecurityLevel.S1
    };
    try {
      const store = await relationalStore.getRdbStore(context, config);
      return new RdbDatabase(store);
    } catch (error) {
      throw error as Error;
    }
  }

  async exec(sql: string, args: SqlValue[] = []): Promise<void> {
    const bindArgs = toBindArgs(args);
    try {
      if (this.activeTransaction !== null) {
        await this.activeTransaction.execute(sql, bindArgs);
      } else {
        await this.store.execute(sql, bindArgs);
      }
    } catch (error) {
      throw error as Error;
    }
  }

  async query(sql: string, args: SqlValue[] = []): Promise<SqlRow[]> {
    const bindArgs = toBindArgs(args);
    try {
      const resultSet: relationalStore.ResultSet = this.activeTransaction !== null
        ? await this.activeTransaction.querySql(sql, bindArgs)
        : await this.store.querySql(sql, bindArgs);
      const rows: SqlRow[] = [];
      try {
        const columnCount = resultSet.columnCount;
        while (resultSet.goToNextRow()) {
          const row: SqlRow = [];
          for (let i = 0; i < columnCount; i++) {
            row.push(toSqlValue(resultSet.getValue(i)));
          }
          rows.push(row);
        }
      } finally {
        resultSet.close();
      }
      return rows;
    } catch (error) {
      throw error as Error;
    }
  }

  async runInTransaction(work: (tx: SqlExecutor) => Promise<void>): Promise<void> {
    let transaction: relationalStore.Transaction | null = null;
    try {
      transaction = await this.store.createTransaction();
      this.activeTransaction = transaction;
      await work(this);
      await transaction.commit();
    } catch (error) {
      if (transaction !== null) {
        try {
          await transaction.rollback();
        } catch (rollbackError) {
        }
      }
      throw error as Error;
    } finally {
      this.activeTransaction = null;
    }
  }

  async close(): Promise<void> {
    try {
      await this.store.close();
    } catch (error) {
      throw error as Error;
    }
  }
}
