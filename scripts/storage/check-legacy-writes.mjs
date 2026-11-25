#!/usr/bin/env node
// 旧表写路径扫描：v56 / v57 之后 metric_samples 是只读视图，
// workout_samples / route_points 会被合并进 workout_series。
// 漏改的写不会在编译期被发现，只会在用户升级后报
// "cannot modify metric_samples because it is a view"。
//
// 扫描 Rust 源码里的 DML、CREATE INDEX 和 ALTER TABLE；迁移文件和测试
// 目录刻意放行（前者就是历史 DDL 与一次性迁移，后者需要构造旧库形态）。
// 新增一条写旧表的代码，CI 直接红。

import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join, relative, sep } from 'node:path';

const ROOTS = ['src-tauri/crates', 'app/rust'];

// PR 1 锁 metric_samples；v57 之后 workout_samples / route_points 也并入
// workout_series，一起锁上。
const ENFORCED_TABLES = new Set([
  'metric_samples',
  'workout_samples',
  'route_points',
]);

const WRITE_PATTERN =
  /\b(?:INSERT\s+(?:OR\s+\w+\s+)?INTO|REPLACE\s+INTO|UPDATE|DELETE\s+FROM)\s+(metric_samples|workout_samples|route_points)\b/gi;
const INDEX_PATTERN =
  /\bCREATE\s+(?:UNIQUE\s+)?INDEX\b[^;]*?\bON\s+(metric_samples|workout_samples|route_points)\b/gis;
const ALTER_PATTERN =
  /\bALTER\s+TABLE\s+(metric_samples|workout_samples|route_points)\b/gi;

function allowed(relativePath) {
  const posix = relativePath.split(sep).join('/');
  return (
    posix.endsWith('storage/migrations.rs') ||
    posix.includes('/tests/') ||
    posix.endsWith('tests.rs')
  );
}

function rustFiles(dir) {
  const found = [];
  for (const entry of readdirSync(dir)) {
    const path = join(dir, entry);
    if (statSync(path).isDirectory()) {
      found.push(...rustFiles(path));
    } else if (entry.endsWith('.rs')) {
      found.push(path);
    }
  }
  return found;
}

function lineAt(text, index) {
  let line = 1;
  for (let i = 0; i < index; i += 1) {
    if (text[i] === '\n') line += 1;
  }
  return line;
}

const violations = [];
for (const root of ROOTS) {
  let files;
  try {
    files = rustFiles(root);
  } catch {
    continue; // 这个 worktree 没有该目录（例如只带了 src-tauri）。
  }
  for (const file of files) {
    const path = relative(process.cwd(), file);
    if (allowed(path)) continue;
    const source = readFileSync(file, 'utf8');
    for (const pattern of [WRITE_PATTERN, INDEX_PATTERN, ALTER_PATTERN]) {
      pattern.lastIndex = 0;
      let match;
      while ((match = pattern.exec(source)) !== null) {
        if (!ENFORCED_TABLES.has(match[1].toLowerCase())) continue;
        const line = lineAt(source, match.index);
        const snippet = match[0].replace(/\s+/g, ' ').trim();
        violations.push(`${path}:${line}: ${snippet}`);
      }
    }
  }
}

if (violations.length > 0) {
  console.error(
    '发现写旧表的代码（v56 之后 metric_samples 是只读视图，v57 之后运动序列在 workout_series）：',
  );
  for (const violation of violations) console.error(`  ${violation}`);
  console.error(
    '\n写样本请用 `samples`、运动序列请用 `workout_series`（storage/writes.rs、' +
      'storage/workout_series.rs），迁移与测试夹具例外。',
  );
  process.exit(1);
}

console.log('storage write paths: ok');
