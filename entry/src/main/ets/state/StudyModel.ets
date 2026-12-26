import { Library } from '../data/Library';
import { UserFacingError } from '../model/Errors';
import { Bank, SearchHit, Study } from '../model/Models';

export type LibraryOpener = () => Promise<Library>;
export type StateListener = (state: AppState) => void;
export type MessageListener = (message: string) => void;

export class AppState {
  loaded: boolean;
  loadError: string | null;
  study: Study | null;
  banks: Bank[];

  constructor(loaded: boolean, loadError: string | null, study: Study | null, banks: Bank[]) {
    this.loaded = loaded;
    this.loadError = loadError;
    this.study = study;
    this.banks = banks;
  }
}

// 与 Kotlin StudyModel 等价的状态层：串行执行数据操作，发布不可变快照并转发 toast 消息。
// 所有操作返回的 Promise 在操作完成且订阅者已收到新快照后 resolve；错误已转成 fallback 消息。
export class StudyModel {
  private opener: LibraryOpener;
  private library: Library | null = null;
  private state: AppState = new AppState(false, null, null, []);
  private stateListeners: StateListener[] = [];
  private messageListeners: MessageListener[] = [];
  private queue: Promise<void> = Promise.resolve();

  constructor(opener: LibraryOpener) {
    this.opener = opener;
  }

  get snapshot(): AppState {
    return this.state;
  }

  get loaded(): boolean {
    return this.state.loaded;
  }

  get loadError(): string | null {
    return this.state.loadError;
  }

  get study(): Study | null {
    return this.state.study;
  }

  get banks(): Bank[] {
    return this.state.banks;
  }

  subscribe(listener: StateListener): () => void {
    this.stateListeners.push(listener);
    listener(this.state);
    return (): void => {
      const index = this.stateListeners.indexOf(listener);
      if (index >= 0) {
        this.stateListeners.splice(index, 1);
      }
    };
  }

  subscribeMessages(listener: MessageListener): () => void {
    this.messageListeners.push(listener);
    return (): void => {
      const index = this.messageListeners.indexOf(listener);
      if (index >= 0) {
        this.messageListeners.splice(index, 1);
      }
    };
  }

  // 首次加载与失败重试共用；可重复调用。
  start(): Promise<void> {
    return this.loadInternal();
  }

  retry(): Promise<void> {
    return this.loadInternal();
  }

  select(id: string): Promise<void> {
    return this.run('无法打开这个题库。', async (): Promise<void> => {
      const library = this.requireLibrary();
      const study = await library.select(id);
      await this.publishStudy(library, study);
    });
  }

  // 搜索不经过错误 toast 通道；数据库错误时 Promise reject，由调用方决定展示方式。
  search(query: string, after: number = 0): Promise<SearchHit[]> {
    return this.schedule<SearchHit[]>(async (): Promise<SearchHit[]> => {
      const library = this.requireLibrary();
      return await library.search(query, after);
    });
  }

  openQuestion(bankId: string, id: string): Promise<void> {
    return this.run('无法打开这道题。', async (): Promise<void> => {
      const library = this.requireLibrary();
      const active = this.state.study;
      if (active === null) {
        throw new Error('当前没有学习中的题库');
      }
      let source = active;
      let switched = false;
      if (active.bank.id !== bankId) {
        source = await library.select(bankId);
        switched = true;
      }
      let next: Study;
      try {
        next = source.focusById(id);
      } catch (error) {
        if (switched) {
          try {
            await library.select(active.bank.id);
          } catch (restoreError) {
          }
        }
        throw error as Error;
      }
      if (next !== source) {
        await library.saveProgress(next);
      }
      await this.publishStudy(library, next);
    });
  }

  createList(name: string, ids: string[]): Promise<void> {
    return this.run('未能创建题单。', async (): Promise<void> => {
      const library = this.requireLibrary();
      await library.createList(name.trim(), ids);
      const study = await library.load();
      await this.publishStudy(library, study);
    });
  }

  remove(id: string): Promise<void> {
    return this.run('未能移除题库。', async (): Promise<void> => {
      const library = this.requireLibrary();
      const study = await library.remove(id);
      await this.publishStudy(library, study);
    });
  }

  rename(id: string, name: string): Promise<void> {
    return this.run('重命名失败。', async (): Promise<void> => {
      const library = this.requireLibrary();
      await library.rename(id, name.trim());
      const study = await library.load();
      await this.publishStudy(library, study);
    });
  }

  importBank(name: string | null, read: () => Promise<string>): Promise<void> {
    return this.run('导入失败，请检查文件是否可读。', async (): Promise<void> => {
      const library = this.requireLibrary();
      const source = await read();
      const cleaned = name === null ? null : name.trim();
      const title = cleaned === null || cleaned.length === 0 ? null : cleaned;
      const study = await library.importBank(source, title);
      await this.publishStudy(library, study);
      this.emitMessage('已将 ' + study.bank.size.toString() + ' 道题导入「' + study.bank.name + '」');
    });
  }

  exportBank(id: string, write: (json: string) => Promise<void>): Promise<void> {
    return this.run('导出失败，请检查文件写入权限。', async (): Promise<void> => {
      const library = this.requireLibrary();
      const json = await library.exportBank(id);
      await write(json);
      this.emitMessage('题库已导出');
    });
  }

  respond(choice: number): Promise<void> {
    return this.updateProgress((study: Study): Study => study.respond(choice));
  }

  focus(index: number): Promise<void> {
    return this.updateProgress((study: Study): Study => study.focus(index));
  }

  focusById(id: string): Promise<void> {
    return this.updateProgress((study: Study): Study => study.focusById(id));
  }

  toggleList(id: string): Promise<void> {
    return this.run('未能保存收藏。', async (): Promise<void> => {
      const library = this.requireLibrary();
      const current = this.state.study;
      if (current === null) {
        throw new Error('当前没有学习中的题目');
      }
      const study = await library.toggleList(id, current.current);
      await this.publishStudy(library, study);
    });
  }

  async close(): Promise<void> {
    await this.queue;
    const library = this.library;
    this.library = null;
    if (library !== null) {
      await library.close();
    }
  }

  private loadInternal(): Promise<void> {
    return this.schedule<void>(async (): Promise<void> => {
      if (this.state.loadError !== null) {
        this.updateState(new AppState(this.state.loaded, null, this.state.study, this.state.banks));
      }
      let library = this.library;
      try {
        if (library === null) {
          library = await this.opener();
          this.library = library;
        }
        const study = await library.initialize();
        let banks: Bank[];
        if (study !== null) {
          banks = study.banks;
        } else {
          banks = await library.banks();
        }
        this.updateState(new AppState(true, null, study, banks));
      } catch (error) {
        if (this.library !== null) {
          const broken = this.library;
          this.library = null;
          try {
            await broken.close();
          } catch (closeError) {
          }
        }
        const message = '无法打开题库，请检查设备存储空间。';
        if (this.state.loaded) {
          this.emitMessage(message);
        } else {
          this.updateState(new AppState(false, message, this.state.study, this.state.banks));
        }
      }
    });
  }

  private run(fallback: string, work: () => Promise<void>): Promise<void> {
    return this.schedule<void>(async (): Promise<void> => {
      try {
        await work();
      } catch (error) {
        this.fail(fallback, error as Error);
      }
    });
  }

  private updateProgress(change: (study: Study) => Study): Promise<void> {
    return this.run('未能保存学习进度。', async (): Promise<void> => {
      const library = this.requireLibrary();
      const current = this.state.study;
      if (current === null) {
        throw new Error('当前没有学习中的题目');
      }
      const next = change(current);
      await library.saveProgress(next);
      this.updateState(new AppState(this.state.loaded, null, next, this.state.banks));
    });
  }

  private requireLibrary(): Library {
    const library = this.library;
    if (library === null) {
      throw new Error('题库尚未加载');
    }
    return library;
  }

  private async publishStudy(library: Library, study: Study | null): Promise<void> {
    let banks: Bank[];
    if (study !== null) {
      banks = study.banks;
    } else {
      banks = await library.banks();
    }
    this.updateState(new AppState(this.state.loaded, null, study, banks));
  }

  private fail(fallback: string, error: Error): void {
    let message = fallback;
    if (error instanceof UserFacingError) {
      message = error.message;
    }
    if (this.state.loaded) {
      this.emitMessage(message);
    } else {
      this.updateState(new AppState(false, message, this.state.study, this.state.banks));
    }
  }

  private updateState(next: AppState): void {
    this.state = next;
    const listeners = this.stateListeners.slice();
    for (let i = 0; i < listeners.length; i++) {
      listeners[i](next);
    }
  }

  private emitMessage(message: string): void {
    const listeners = this.messageListeners.slice();
    for (let i = 0; i < listeners.length; i++) {
      listeners[i](message);
    }
  }

  private schedule<T>(work: () => Promise<T>): Promise<T> {
    const task: Promise<T> = this.queue.then(work);
    this.queue = task.then((): void => {
    }, (): void => {
    });
    return task;
  }
}
