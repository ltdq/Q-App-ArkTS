const HEX_DIGITS: string = '0123456789abcdef';
const MAX_SEQUENCE: number = 0xfff;

let lastTimestamp: number = 0;
let sequence: number = 0;

function hexByte(value: number): string {
  return HEX_DIGITS.charAt((value >> 4) & 0x0f) + HEX_DIGITS.charAt(value & 0x0f);
}

function randomByte(): number {
  return Math.floor(Math.random() * 256);
}

function formatBytes(bytes: number[]): string {
  let hex = '';
  for (let i = 0; i < bytes.length; i++) {
    hex += hexByte(bytes[i]);
  }
  return hex.substring(0, 8) + '-' + hex.substring(8, 12) + '-' + hex.substring(12, 16) + '-' +
    hex.substring(16, 20) + '-' + hex.substring(20);
}

function hexValue(ch: string): number {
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

// UUID v7（RFC 9562）：48 位毫秒时间戳 + 版本/变体位 + 12 位单调序列 + 62 位随机位。
// 同一毫秒内序列递增，必要时借位到时间戳，因此按规范字符串比较即创建顺序。
export function uuidV7(): string {
  const now = Date.now();
  if (now > lastTimestamp) {
    lastTimestamp = now;
    sequence = Math.floor(Math.random() * (MAX_SEQUENCE + 1));
  } else {
    sequence += 1;
    if (sequence > MAX_SEQUENCE) {
      lastTimestamp += 1;
      sequence = 0;
    }
  }

  const bytes: number[] = [];
  let stamp = lastTimestamp;
  for (let i = 5; i >= 0; i--) {
    const unit = Math.pow(2, i * 8);
    bytes.push(Math.floor(stamp / unit) % 256);
  }
  bytes.push(0x70 | ((sequence >> 8) & 0x0f));
  bytes.push(sequence & 0xff);
  bytes.push(0x80 | (randomByte() & 0x3f));
  for (let i = 0; i < 7; i++) {
    bytes.push(randomByte());
  }
  return formatBytes(bytes);
}

export function uuidToBytes(id: string): Uint8Array {
  if (id.length !== 36) {
    throw new Error('无效的 UUID');
  }
  const bytes = new Uint8Array(16);
  let nibble = -1;
  let index = 0;
  for (let i = 0; i < id.length; i++) {
    const ch = id.charAt(i);
    if (ch === '-') {
      if (i !== 8 && i !== 13 && i !== 18 && i !== 23) {
        throw new Error('无效的 UUID');
      }
      continue;
    }
    const value = hexValue(ch);
    if (value < 0) {
      throw new Error('无效的 UUID');
    }
    if (nibble < 0) {
      nibble = value;
    } else {
      bytes[index] = (nibble << 4) | value;
      index += 1;
      nibble = -1;
    }
  }
  if (index !== 16 || nibble >= 0) {
    throw new Error('无效的 UUID');
  }
  return bytes;
}

export function uuidFromBytes(bytes: Uint8Array): string {
  if (bytes.length !== 16) {
    throw new Error('UUID 需要 16 字节');
  }
  const values: number[] = [];
  for (let i = 0; i < bytes.length; i++) {
    values.push(bytes[i]);
  }
  return formatBytes(values);
}

export function uuidCompare(a: string, b: string): number {
  if (a < b) {
    return -1;
  }
  if (a > b) {
    return 1;
  }
  return 0;
}
