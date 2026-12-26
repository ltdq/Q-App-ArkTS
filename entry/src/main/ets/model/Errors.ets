// 消息可直接展示给用户的错误（题库 JSON 校验失败等）。
export class UserFacingError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'UserFacingError';
  }
}
