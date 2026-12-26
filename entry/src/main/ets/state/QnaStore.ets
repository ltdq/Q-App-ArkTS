import { common } from '@kit.AbilityKit';
import { Library } from '../data/Library';
import { RdbDatabase } from '../data/RdbDatabase';
import { StudyModel } from './StudyModel';

export const LIBRARY_DB_NAME: string = 'library.db';

// 每次调用都会打开新的 SQLite 连接；同一进程只应持有一个 StudyModel（RDB 禁止同进程重复打开同名库）。
export function createStudyModel(context: common.Context): StudyModel {
  return new StudyModel(async (): Promise<Library> => {
    const database = await RdbDatabase.open(context, LIBRARY_DB_NAME);
    return new Library(database);
  });
}

let sharedModel: StudyModel | null = null;

// 页面入口推荐用法：getStudyModel(context)；生命周期内复用同一实例。
export function getStudyModel(context: common.Context): StudyModel {
  if (sharedModel === null) {
    sharedModel = createStudyModel(context);
  }
  return sharedModel;
}

// 在 UIAbility.onDestroy 或测试收尾时调用，关闭数据库并允许下次重新创建。
export async function releaseStudyModel(): Promise<void> {
  const model = sharedModel;
  sharedModel = null;
  if (model !== null) {
    await model.close();
  }
}
