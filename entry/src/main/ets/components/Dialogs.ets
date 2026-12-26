import { MiuixButtonRole } from '../miuix/MiuixBasic';
import { MiuixDialog, MiuixDialogButtons } from '../miuix/MiuixOverlay';
import { MiuixTextField } from '../miuix/MiuixTextField';

// 重命名题库/题单：预填当前名称，空白时禁用保存。
@Component
export struct RenameDialog {
  @Prop title: string = '';
  @Prop fieldLabel: string = '';
  @Prop initialName: string = '';
  onCancel: () => void = () => {
  };
  onConfirm: (name: string) => void = () => {
  };
  @State private name: string = '';

  aboutToAppear(): void {
    this.name = this.initialName;
  }

  build() {
    MiuixDialog({
      title: this.title,
      nodeId: 'renameDialog',
      onDismiss: () => {
        this.onCancel();
      }
    }) {
      Column({ space: 16 }) {
        MiuixTextField({
          initial: this.initialName,
          label: this.fieldLabel,
          nodeId: 'bankName',
          onChange: (value: string) => {
            this.name = value;
          }
        })
        MiuixDialogButtons({
          confirmLabel: '保存',
          role: MiuixButtonRole.Primary,
          confirmEnabled: this.name.trim().length > 0,
          onCancel: () => {
            this.onCancel();
          },
          onConfirm: () => {
            this.onConfirm(this.name);
          }
        })
      }
      .width('100%')
    }
  }
}

// 移除确认：标题「移除『name』？」，说明共享题保留。
@Component
export struct RemoveDialog {
  @Prop title: string = '';
  @Prop summary: string = '';
  onCancel: () => void = () => {
  };
  onConfirm: () => void = () => {
  };

  build() {
    MiuixDialog({
      title: this.title,
      summary: this.summary,
      nodeId: 'removeDialog',
      onDismiss: () => {
        this.onCancel();
      }
    }) {
      MiuixDialogButtons({
        confirmLabel: '移除',
        role: MiuixButtonRole.Destructive,
        confirmEnabled: true,
        onCancel: () => {
          this.onCancel();
        },
        onConfirm: () => {
          this.onConfirm();
        }
      })
    }
  }
}

// 导入题库：名称预填文件名（去 .json），留空自动命名；导入按钮始终可用。
@Component
export struct ImportDialog {
  @Prop initialName: string = '';
  onCancel: () => void = () => {
  };
  onConfirm: (name: string) => void = () => {
  };
  @State private name: string = '';

  aboutToAppear(): void {
    this.name = this.initialName;
  }

  build() {
    MiuixDialog({
      title: '导入题库',
      nodeId: 'importDialog',
      onDismiss: () => {
        this.onCancel();
      }
    }) {
      Column({ space: 16 }) {
        MiuixTextField({
          initial: this.initialName,
          label: '题库名称，留空自动命名',
          nodeId: 'importName',
          onChange: (value: string) => {
            this.name = value;
          }
        })
        MiuixDialogButtons({
          confirmLabel: '导入',
          role: MiuixButtonRole.Primary,
          confirmEnabled: true,
          onCancel: () => {
            this.onCancel();
          },
          onConfirm: () => {
            this.onConfirm(this.name);
          }
        })
      }
      .width('100%')
    }
  }
}

// 新建题单（仅名称）：书签菜单「新建题单」和空库收藏页创建共用。
@Component
export struct NewListDialog {
  onCancel: () => void = () => {
  };
  onConfirm: (name: string) => void = () => {
  };
  @State private name: string = '';

  build() {
    MiuixDialog({
      title: '新建题单',
      nodeId: 'newListDialog',
      onDismiss: () => {
        this.onCancel();
      }
    }) {
      Column({ space: 16 }) {
        MiuixTextField({
          initial: '',
          label: '题单名称',
          nodeId: 'newListName',
          onChange: (value: string) => {
            this.name = value;
          }
        })
        MiuixDialogButtons({
          confirmLabel: '创建',
          role: MiuixButtonRole.Primary,
          confirmEnabled: this.name.trim().length > 0,
          onCancel: () => {
            this.onCancel();
          },
          onConfirm: () => {
            this.onConfirm(this.name);
          }
        })
      }
      .width('100%')
    }
  }
}
