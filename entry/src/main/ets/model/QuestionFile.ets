import { JsonKind, JsonValue, parseJson } from './Json';
import { Option, Question, SINGLE_CHOICE, isBlankText } from './Models';
import { UserFacingError } from './Errors';

const FORMAT_ERROR: string = 'JSON 格式或字段有误。请按题库示例检查文件。';
const INT_MIN: number = -2147483648;
const INT_MAX: number = 2147483647;

function structuralError(reason: string): Error {
  return new Error(reason);
}

function readType(value: JsonValue | undefined): number {
  if (value === undefined || value.kind !== JsonKind.Number) {
    throw structuralError('type 必须是数字');
  }
  const raw = value.numRaw;
  for (let i = 0; i < raw.length; i++) {
    const ch = raw.charAt(i);
    const isDigit = ch >= '0' && ch <= '9';
    const isSign = i === 0 && ch === '-';
    if (!isDigit && !isSign) {
      throw structuralError('type 必须是整数');
    }
  }
  const parsed = Number(raw);
  if (Math.floor(parsed) !== parsed || parsed < INT_MIN || parsed > INT_MAX) {
    throw structuralError('type 超出整数范围');
  }
  return parsed;
}

function readRequiredString(fields: Map<string, JsonValue>, key: string): string {
  const value = fields.get(key);
  if (value === undefined || value.kind !== JsonKind.String) {
    throw structuralError('字段 ' + key + ' 必须是字符串');
  }
  return value.strValue;
}

function readOptionalString(fields: Map<string, JsonValue>, key: string): string {
  const value = fields.get(key);
  if (value === undefined) {
    return '';
  }
  if (value.kind !== JsonKind.String) {
    throw structuralError('字段 ' + key + ' 必须是字符串');
  }
  return value.strValue;
}

function readOptions(value: JsonValue | undefined): Option[] {
  if (value === undefined || value.kind !== JsonKind.Array) {
    throw structuralError('options 必须是数组');
  }
  const options: Option[] = [];
  for (let i = 0; i < value.arrayValue.length; i++) {
    const item = value.arrayValue[i];
    if (item.kind !== JsonKind.Object) {
      throw structuralError('选项必须是对象');
    }
    item.objectValue.forEach((field: JsonValue, key: string): void => {
      if (key !== 'text' && key !== 'correct') {
        throw structuralError('选项包含未知字段');
      }
    });
    const text = readRequiredString(item.objectValue, 'text');
    let correct = false;
    const correctValue = item.objectValue.get('correct');
    if (correctValue !== undefined) {
      if (correctValue.kind !== JsonKind.Boolean) {
        throw structuralError('correct 必须是布尔值');
      }
      correct = correctValue.boolValue;
    }
    options.push(new Option(text, correct));
  }
  return options;
}

function decodeQuestions(root: JsonValue): Question[] {
  if (root.kind !== JsonKind.Array) {
    throw structuralError('题库必须是 JSON 数组');
  }
  const questions: Question[] = [];
  for (let i = 0; i < root.arrayValue.length; i++) {
    const item = root.arrayValue[i];
    if (item.kind !== JsonKind.Object) {
      throw structuralError('题目必须是对象');
    }
    const fields = item.objectValue;
    fields.forEach((field: JsonValue, key: string): void => {
      if (key !== 'type' && key !== 'stem' && key !== 'options' && key !== 'analysis' && key !== 'topic') {
        throw structuralError('题目包含未知字段');
      }
    });
    const type = readType(fields.get('type'));
    const stem = readRequiredString(fields, 'stem');
    const options = readOptions(fields.get('options'));
    const analysis = readOptionalString(fields, 'analysis');
    const topic = readOptionalString(fields, 'topic');
    questions.push(new Question(type, stem, options, analysis, topic));
  }
  return questions;
}

function quote(text: string): string {
  let result = '"';
  for (let i = 0; i < text.length; i++) {
    const ch = text.charAt(i);
    const code = text.charCodeAt(i);
    if (ch === '"') {
      result += '\\"';
    } else if (ch === '\\') {
      result += '\\\\';
    } else if (ch === '\n') {
      result += '\\n';
    } else if (ch === '\r') {
      result += '\\r';
    } else if (ch === '\t') {
      result += '\\t';
    } else if (ch === '\b') {
      result += '\\b';
    } else if (ch === '\f') {
      result += '\\f';
    } else if (code < 0x20) {
      const hex = code.toString(16);
      result += '\\u' + '0000'.substring(hex.length) + hex;
    } else {
      result += ch;
    }
  }
  return result + '"';
}

export class QuestionFile {
  static read(source: string): Question[] {
    let rows: Question[] = [];
    try {
      rows = decodeQuestions(parseJson(source));
    } catch (error) {
      throw new UserFacingError(FORMAT_ERROR);
    }
    if (rows.length === 0) {
      throw new UserFacingError('题库中没有题目。');
    }
    for (let i = 0; i < rows.length; i++) {
      const question = rows[i];
      const label = '数组第 ' + (i + 1) + ' 项';
      if (question.type !== SINGLE_CHOICE) {
        throw new UserFacingError(label + '的题型不支持，目前仅支持单选题。');
      }
      if (isBlankText(question.stem)) {
        throw new UserFacingError(label + '缺少题干。');
      }
      let invalidOptions = question.options.length < 2 || question.options.length > 26;
      for (let j = 0; j < question.options.length && !invalidOptions; j++) {
        if (isBlankText(question.options[j].text)) {
          invalidOptions = true;
        }
      }
      if (invalidOptions) {
        throw new UserFacingError(label + '需要 2 至 26 个非空选项。');
      }
      let correctCount = 0;
      for (let j = 0; j < question.options.length; j++) {
        if (question.options[j].correct) {
          correctCount += 1;
        }
      }
      if (correctCount !== 1) {
        throw new UserFacingError(label + '必须有且只有一个正确选项。');
      }
    }
    return rows;
  }

  static write(questions: Question[]): string {
    if (questions.length === 0) {
      return '[]';
    }
    let out = '[\n';
    for (let i = 0; i < questions.length; i++) {
      const question = questions[i];
      out += '    {\n';
      out += '        "type": ' + question.type.toString() + ',\n';
      out += '        "stem": ' + quote(question.stem) + ',\n';
      if (question.options.length === 0) {
        out += '        "options": []';
      } else {
        out += '        "options": [\n';
        for (let j = 0; j < question.options.length; j++) {
          const option = question.options[j];
          out += '            {\n';
          out += '                "text": ' + quote(option.text);
          if (option.correct) {
            out += ',\n                "correct": true\n';
          } else {
            out += '\n';
          }
          out += '            }';
          out += j + 1 < question.options.length ? ',\n' : '\n';
        }
        out += '        ]';
      }
      if (question.analysis.length > 0) {
        out += ',\n        "analysis": ' + quote(question.analysis);
      }
      if (question.topic.length > 0) {
        out += ',\n        "topic": ' + quote(question.topic);
      }
      out += '\n    }';
      out += i + 1 < questions.length ? ',\n' : '\n';
    }
    out += ']';
    return out;
  }
}
