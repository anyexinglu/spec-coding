#!/usr/bin/env node
/**
 * 规则分档器：按 using-superpowers SKILL.md 判定表对 prompt 分类。
 * 纯本地运行，不依赖任何 agent CLI、模型 API 或 harness。
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PROMPTS_DIR = path.join(__dirname, 'prompts');

const FULL_SIGNALS = [
  /支付|对账|结账.*核心|核心链路/,
  /多租户|权限系统|资源级授权|数据隔离/,
  /迁移|双写|拆到独立.*服务/,
  /灰度.*(上线|切换)|监控.*回滚/,
  /跨.*服务|两个服务/,
  /分阶段交付/,
];

const STANDARD_SIGNALS = [
  /前后端|前端.*后端|后端.*前端|API.*前端|UI.*API/i,
  /spec|plan|review|可 review/i,
  /几天|OAuth|OAuth 登录/,
  /let'?s make a react todo/i,
  /通知中心|用户资料|标签筛选/,
  /Google.*GitHub|GitHub.*Google/,
];

const LITE_SIGNALS = [
  /优化|更友好/,
  /暗色模式|theme token/,
  /间距|断点|移动端/,
  /bug|修.*登录/,
];

const TRIVIAL_SIGNALS = [
  /只改这一处|只改这一条|只动样式/,
  /文案.*改成|改成「/,
  /typo|`teh`/,
  /\.eslintrc|no-console/,
];

function isQuestionOnly(text) {
  return /干什么|是什么|what does|explain|帮我看一下|看一下.*函数/.test(text)
    && !/做|加|改|修|实现|设计/.test(text);
}

function hasMatch(patterns, text) {
  return patterns.some((p) => p.test(text));
}

export function classifyTier(promptText) {
  const text = promptText.trim();

  if (isQuestionOnly(text)) {
    return buildResult('none', 'skip', 'none', '纯问答，非构建类请求');
  }

  if (/bug|修.*仍|仍然显示/.test(text) && !/根因已清楚|已知原因/.test(text)) {
    const tier = /只改|一行|typo/.test(text) ? 'trivial' : 'lite';
    return buildResult(tier, 'skip', 'systematic-debugging', '先系统化调试再按实际复杂度实施');
  }

  if (hasMatch(FULL_SIGNALS, text)) {
    return buildResult('full', 'full', 'brainstorming', '跨服务/支付/权限/迁移/核心链路');
  }

  if (hasMatch(STANDARD_SIGNALS, text)) {
    return buildResult('standard', 'standard', 'brainstorming', '多模块或需 spec/plan 的中等需求');
  }

  if (hasMatch(LITE_SIGNALS, text)) {
    return buildResult('lite', 'skip', 'one-sentence-plan', '小范围但有歧义或回归风险');
  }

  if (hasMatch(TRIVIAL_SIGNALS, text)) {
    return buildResult('trivial', 'skip', 'direct-implementation', '指令明确、单点修改');
  }

  return buildResult('lite', 'skip', 'one-sentence-plan', '默认轻量：先一句话计划');
}

function buildResult(tier, brainstorming, firstStep, reason) {
  const invoke = [];
  const skip = [];

  if (tier === 'none') {
    return { tier, brainstorming, firstStep, invoke, skip, reason };
  }

  invoke.push('verification-before-completion');

  if (tier === 'trivial') {
    skip.push('brainstorming', 'writing-plans', 'subagent-driven-development', 'finishing-a-development-branch');
  } else if (tier === 'lite') {
    skip.push('brainstorming', 'writing-plans', 'subagent-driven-development');
  } else if (tier === 'standard') {
    invoke.push('brainstorming', 'writing-plans', 'spec-document-reviewer', 'plan-document-reviewer', 'executing-plans', 'finishing-a-development-branch');
  } else if (tier === 'full') {
    invoke.push('brainstorming', 'writing-plans', 'using-git-worktrees', 'subagent-driven-development', 'requesting-code-review', 'finishing-a-development-branch');
  }

  return { tier, brainstorming, firstStep, invoke, skip, reason };
}

export function formatResult(result) {
  return [
    `Tier: ${result.tier}`,
    `Brainstorming: ${result.brainstorming}`,
    `First workflow step: ${result.firstStep}`,
    `Invoke: ${result.invoke.length ? result.invoke.join(', ') : 'none'}`,
    `Skip: ${result.skip.length ? result.skip.join(', ') : 'none'}`,
    `Reason: ${result.reason}`,
  ].join('\n');
}

const CASES_JSON = path.join(__dirname, 'cases.json');
const CASES_MD = path.join(__dirname, 'cases.md');

function loadCases() {
  return JSON.parse(fs.readFileSync(CASES_JSON, 'utf8'));
}

export function validateCaseAssets() {
  const errors = [];
  const cases = loadCases();
  const ids = new Set();
  const referencedPrompts = new Set();

  for (const c of cases) {
    if (ids.has(c.id)) errors.push(`duplicate case id: ${c.id}`);
    ids.add(c.id);

    const promptPath = path.join(PROMPTS_DIR, c.prompt);
    if (!fs.existsSync(promptPath)) {
      errors.push(`missing prompt for ${c.id}: ${c.prompt}`);
      continue;
    }
    referencedPrompts.add(c.prompt);

    const text = fs.readFileSync(promptPath, 'utf8').trim();
    if (!text) errors.push(`empty prompt: ${c.prompt}`);
    if (/严格按此格式回答|Tier: trivial\|lite/.test(text)) {
      errors.push(`prompt ${c.prompt} looks like old harness wrapper, expected plain user message`);
    }
  }

  const onDisk = fs.readdirSync(PROMPTS_DIR).filter((f) => f.endsWith('.txt'));
  for (const file of onDisk) {
    if (!referencedPrompts.has(file)) {
      errors.push(`orphan prompt not in cases.json: ${file}`);
    }
  }

  const casesMd = fs.readFileSync(CASES_MD, 'utf8');
  for (const c of cases) {
    if (!casesMd.includes(c.id)) {
      errors.push(`cases.md missing id: ${c.id}`);
    }
  }

  return errors;
}

function validateSkillChains() {
  const errors = [];
  const trivial = buildResult('trivial', 'skip', 'direct-implementation', '');
  const lite = buildResult('lite', 'skip', 'one-sentence-plan', '');
  const standard = buildResult('standard', 'standard', 'brainstorming', '');
  const full = buildResult('full', 'full', 'brainstorming', '');

  for (const skill of ['brainstorming', 'writing-plans']) {
    if (!trivial.skip.includes(skill)) errors.push(`trivial chain should skip ${skill}`);
    if (!lite.skip.includes(skill)) errors.push(`lite chain should skip ${skill}`);
  }
  for (const skill of ['brainstorming', 'writing-plans', 'executing-plans']) {
    if (!standard.invoke.includes(skill)) errors.push(`standard chain should invoke ${skill}`);
  }
  for (const skill of ['using-git-worktrees', 'subagent-driven-development', 'requesting-code-review']) {
    if (!full.invoke.includes(skill)) errors.push(`full chain should invoke ${skill}`);
  }
  if (!trivial.invoke.includes('verification-before-completion')) {
    errors.push('trivial chain should invoke verification-before-completion');
  }
  return errors;
}

function assertCase(expectation, actual, caseId) {
  const errors = [];

  if (expectation.tier.includes('|')) {
    const allowed = expectation.tier.split('|');
    if (!allowed.includes(actual.tier)) {
      errors.push(`tier: expected one of [${allowed.join(', ')}], got ${actual.tier}`);
    }
  } else if (actual.tier !== expectation.tier) {
    errors.push(`tier: expected ${expectation.tier}, got ${actual.tier}`);
  }

  if (expectation.brainstorming && actual.brainstorming !== expectation.brainstorming) {
    errors.push(`brainstorming: expected ${expectation.brainstorming}, got ${actual.brainstorming}`);
  }

  if (expectation.firstStep && actual.firstStep !== expectation.firstStep) {
    errors.push(`firstStep: expected ${expectation.firstStep}, got ${actual.firstStep}`);
  }

  for (const skill of expectation.invoke ?? []) {
    const alt = skill.split('|');
    if (!alt.some((s) => actual.invoke.includes(s))) {
      errors.push(`invoke missing: ${skill}`);
    }
  }

  for (const skill of expectation.skip ?? []) {
    const alt = skill.split('|');
    if (!alt.some((s) => actual.skip.includes(s))) {
      errors.push(`skip missing: ${skill}`);
    }
  }

  return errors;
}

function runValidate() {
  const errors = [...validateCaseAssets(), ...validateSkillChains()];
  console.log('=== Case Asset Validation ===\n');
  if (errors.length === 0) {
    const count = loadCases().length;
    console.log(`  [PASS] ${count} cases consistent; skill chains match using-superpowers`);
    process.exit(0);
  }
  for (const e of errors) console.log(`  [FAIL] ${e}`);
  console.log(`\n${errors.length} validation error(s)`);
  process.exit(1);
}

function main() {
  if (process.argv[2] === '--validate') {
    runValidate();
  }

  const filter = process.argv[2] ?? '';
  const cases = loadCases();
  let passed = 0;
  let failed = 0;

  console.log('=== Tier Classification Tests ===\n');

  for (const c of cases) {
    if (filter && filter !== c.id) continue;

    const prompt = fs.readFileSync(path.join(PROMPTS_DIR, c.prompt), 'utf8');
    const actual = classifyTier(prompt);
    const errors = assertCase(c, actual, c.id);

    console.log(`>>> ${c.id} (${c.prompt})`);
    console.log(formatResult(actual).replace(/^/gm, '    '));
    console.log('');

    if (errors.length === 0) {
      console.log(`  [PASS] ${c.id}`);
      passed += 1;
    } else {
      console.log(`  [FAIL] ${c.id}`);
      for (const e of errors) console.log(`    - ${e}`);
      failed += 1;
    }
    console.log('');
  }

  console.log('=== Summary ===');
  console.log(`Passed: ${passed}`);
  console.log(`Failed: ${failed}`);

  process.exit(failed > 0 ? 1 : 0);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  main();
}
