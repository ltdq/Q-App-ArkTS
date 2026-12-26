export enum JsonKind {
  Null,
  Boolean,
  Number,
  String,
  Array,
  Object
}

export class JsonValue {
  kind: JsonKind;
  boolValue: boolean = false;
  numValue: number = 0;
  numRaw: string = '';
  strValue: string = '';
  arrayValue: JsonValue[] = [];
  objectValue: Map<string, JsonValue> = new Map<string, JsonValue>();

  constructor(kind: JsonKind) {
    this.kind = kind;
  }
}

const MAX_DEPTH: number = 64;

class JsonReader {
  private text: string;
  private pos: number = 0;
  private depth: number = 0;

  constructor(text: string) {
    this.text = text;
  }

  parse(): JsonValue {
    this.skipWhitespace();
    const value = this.parseValue();
    this.skipWhitespace();
    if (this.pos !== this.text.length) {
      throw this.error('unexpected trailing characters');
    }
    return value;
  }

  private error(reason: string): Error {
    return new Error('JSON 语法错误（位置 ' + this.pos + '）：' + reason);
  }

  private peek(): string {
    return this.pos < this.text.length ? this.text.charAt(this.pos) : '';
  }

  private skipWhitespace(): void {
    while (this.pos < this.text.length) {
      const ch = this.text.charAt(this.pos);
      if (ch === ' ' || ch === '\t' || ch === '\n' || ch === '\r') {
        this.pos += 1;
      } else {
        break;
      }
    }
  }

  private parseValue(): JsonValue {
    const ch = this.peek();
    if (ch === '{') {
      return this.parseObject();
    }
    if (ch === '[') {
      return this.parseArray();
    }
    if (ch === '"') {
      const value = new JsonValue(JsonKind.String);
      value.strValue = this.parseString();
      return value;
    }
    if (ch === '-' || (ch >= '0' && ch <= '9')) {
      return this.parseNumber();
    }
    if (ch === 't') {
      this.expectLiteral('true');
      const value = new JsonValue(JsonKind.Boolean);
      value.boolValue = true;
      return value;
    }
    if (ch === 'f') {
      this.expectLiteral('false');
      const value = new JsonValue(JsonKind.Boolean);
      value.boolValue = false;
      return value;
    }
    if (ch === 'n') {
      this.expectLiteral('null');
      return new JsonValue(JsonKind.Null);
    }
    throw this.error('unexpected token');
  }

  private expectLiteral(literal: string): void {
    if (this.text.substring(this.pos, this.pos + literal.length) !== literal) {
      throw this.error('invalid literal');
    }
    this.pos += literal.length;
  }

  private parseObject(): JsonValue {
    this.depth += 1;
    if (this.depth > MAX_DEPTH) {
      throw this.error('nesting too deep');
    }
    this.pos += 1;
    const result = new JsonValue(JsonKind.Object);
    this.skipWhitespace();
    if (this.peek() === '}') {
      this.pos += 1;
      this.depth -= 1;
      return result;
    }
    while (true) {
      this.skipWhitespace();
      if (this.peek() !== '"') {
        throw this.error('expected object key');
      }
      const key = this.parseString();
      if (result.objectValue.has(key)) {
        throw this.error('duplicate object key');
      }
      this.skipWhitespace();
      if (this.peek() !== ':') {
        throw this.error('expected colon');
      }
      this.pos += 1;
      this.skipWhitespace();
      const value = this.parseValue();
      result.objectValue.set(key, value);
      this.skipWhitespace();
      const next = this.peek();
      if (next === ',') {
        this.pos += 1;
        continue;
      }
      if (next === '}') {
        this.pos += 1;
        this.depth -= 1;
        return result;
      }
      throw this.error('expected comma or closing brace');
    }
  }

  private parseArray(): JsonValue {
    this.depth += 1;
    if (this.depth > MAX_DEPTH) {
      throw this.error('nesting too deep');
    }
    this.pos += 1;
    const result = new JsonValue(JsonKind.Array);
    this.skipWhitespace();
    if (this.peek() === ']') {
      this.pos += 1;
      this.depth -= 1;
      return result;
    }
    while (true) {
      this.skipWhitespace();
      result.arrayValue.push(this.parseValue());
      this.skipWhitespace();
      const next = this.peek();
      if (next === ',') {
        this.pos += 1;
        continue;
      }
      if (next === ']') {
        this.pos += 1;
        this.depth -= 1;
        return result;
      }
      throw this.error('expected comma or closing bracket');
    }
  }

  private parseString(): string {
    this.pos += 1;
    let result = '';
    while (this.pos < this.text.length) {
      const ch = this.text.charAt(this.pos);
      this.pos += 1;
      if (ch === '"') {
        return result;
      }
      if (ch === '\\') {
        if (this.pos >= this.text.length) {
          throw this.error('unterminated escape');
        }
        const escaped = this.text.charAt(this.pos);
        this.pos += 1;
        if (escaped === '"' || escaped === '\\' || escaped === '/') {
          result += escaped;
        } else if (escaped === 'b') {
          result += '\b';
        } else if (escaped === 'f') {
          result += '\f';
        } else if (escaped === 'n') {
          result += '\n';
        } else if (escaped === 'r') {
          result += '\r';
        } else if (escaped === 't') {
          result += '\t';
        } else if (escaped === 'u') {
          let code = 0;
          for (let i = 0; i < 4; i++) {
            if (this.pos >= this.text.length) {
              throw this.error('invalid unicode escape');
            }
            const digit = this.hexValue(this.text.charAt(this.pos));
            if (digit < 0) {
              throw this.error('invalid unicode escape');
            }
            code = code * 16 + digit;
            this.pos += 1;
          }
          result += String.fromCharCode(code);
        } else {
          throw this.error('invalid escape');
        }
        continue;
      }
      if (ch.charCodeAt(0) < 0x20) {
        throw this.error('unescaped control character');
      }
      result += ch;
    }
    throw this.error('unterminated string');
  }

  private hexValue(ch: string): number {
    const code = ch.charCodeAt(0);
    if (code >= 48 && code <= 57) {
      return code - 48;
    }
    if (code >= 97 && code <= 102) {
      return code - 87;
    }
    if (code >= 65 && code <= 70) {
      return code - 55;
    }
    return -1;
  }

  private parseNumber(): JsonValue {
    const start = this.pos;
    if (this.peek() === '-') {
      this.pos += 1;
    }
    const first = this.peek();
    if (first === '0') {
      this.pos += 1;
      const next = this.peek();
      if (next >= '0' && next <= '9') {
        throw this.error('leading zero');
      }
    } else if (first >= '1' && first <= '9') {
      while (this.peek() >= '0' && this.peek() <= '9') {
        this.pos += 1;
      }
    } else {
      throw this.error('invalid number');
    }
    if (this.peek() === '.') {
      this.pos += 1;
      let digits = 0;
      while (this.peek() >= '0' && this.peek() <= '9') {
        this.pos += 1;
        digits += 1;
      }
      if (digits === 0) {
        throw this.error('invalid fraction');
      }
    }
    const exponent = this.peek();
    if (exponent === 'e' || exponent === 'E') {
      this.pos += 1;
      const sign = this.peek();
      if (sign === '+' || sign === '-') {
        this.pos += 1;
      }
      let digits = 0;
      while (this.peek() >= '0' && this.peek() <= '9') {
        this.pos += 1;
        digits += 1;
      }
      if (digits === 0) {
        throw this.error('invalid exponent');
      }
    }
    const raw = this.text.substring(start, this.pos);
    const value = new JsonValue(JsonKind.Number);
    value.numRaw = raw;
    value.numValue = Number(raw);
    return value;
  }
}

export function parseJson(text: string): JsonValue {
  return new JsonReader(text).parse();
}
