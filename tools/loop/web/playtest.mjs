#!/usr/bin/env node
// Browser playtest for the Godot web build: real key/touch input, state assertions read from
// DebugBridge (window.__oni_state), screenshots, blank-frame and console-error checks.
// Needs a DEBUG web export (DebugBridge only publishes in debug builds).
//
//   node playtest.mjs --url http://127.0.0.1:8060/index.html --plan plans/smoke.json --out <new dir>
//        [--channel msedge|chrome|chromium] [--headed] [--boot-timeout-ms 90000] [--timeout-scale 1]
//
// Exit 0 = plan finished, no browser errors, no blank captures. 1 = test failure. 2 = setup error.
// Plans are JSON data, never evaluated as code. Step reference: tools/loop/web/README.md.
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { parseArgs } from 'node:util';
import { chromium } from 'playwright';
import { PNG } from 'pngjs';

const EXIT_FAIL = 1;
const EXIT_SETUP = 2;
// SwiftShader gives headless browsers WebGL2 without a GPU (verified 2026-12-29 with Edge).
const HEADLESS_GL_ARGS = ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'];
const BLANK_STDDEV = 6;          // luminance std-dev below this = flat / blank frame
const OPS = { '>': (a, b) => a > b, '<': (a, b) => a < b, '>=': (a, b) => a >= b,
  '<=': (a, b) => a <= b, '==': (a, b) => a === b, '!=': (a, b) => a !== b };

function setupError(message) {
  console.error('[SETUP] ' + message);
  process.exit(EXIT_SETUP);
}

function readArgs() {
  const { values } = parseArgs({ options: {
    url: { type: 'string' }, plan: { type: 'string' }, out: { type: 'string' },
    channel: { type: 'string', default: 'msedge' }, headed: { type: 'boolean', default: false },
    'boot-timeout-ms': { type: 'string', default: '90000' },
    'timeout-scale': { type: 'string', default: '1' },
  } });
  for (const key of ['url', 'plan', 'out']) if (!values[key]) setupError('missing --' + key);
  const scale = Number(values['timeout-scale']);
  if (!Number.isFinite(scale) || scale <= 0) setupError('--timeout-scale must be a positive number');
  const url = new URL(values.url);
  if (!['127.0.0.1', 'localhost'].includes(url.hostname)) setupError('only loopback URLs are allowed');
  return values;
}

function checkCondition(cond) {
  return cond && typeof cond.path === 'string' && OPS[cond.op] && cond.value !== undefined;
}

const MAX_REPEAT = 50;

function validateSteps(steps, nested, where = "") {
  const known = ['focus', 'down', 'up', 'hold', 'wait', 'until', 'expect', 'capture', 'touchTap', 'touchDrag', 'repeat'];
  for (const [i, step] of steps.entries()) {
    const keys = Object.keys(step).filter(k => k !== 'timeoutMs' && k !== 'note');
    if (keys.length !== 1 || !known.includes(keys[0])) throw new Error(`${where}step ${i + 1}: unknown ${JSON.stringify(step)}`);
    if (keys[0] === 'repeat') {
      const { times, steps: inner } = step.repeat ?? {};
      if (nested || !Number.isInteger(times) || times < 1 || times > MAX_REPEAT || !Array.isArray(inner) || !inner.length) {
        throw new Error(`${where}step ${i + 1}: repeat needs {times: 1..${MAX_REPEAT}, steps: [...]} and cannot nest`);
      }
      validateSteps(inner, true, `${where}repeat step ${i + 1} > `);
    }
    if (keys[0] === 'until' && !checkCondition(step.until)) throw new Error(`${where}step ${i + 1}: bad condition`);
    if (keys[0] === 'expect' && !(Array.isArray(step.expect) && step.expect.every(checkCondition))) {
      throw new Error(`${where}step ${i + 1}: expect needs [{path, op, value}]`);
    }
  }
}

function validatePlan(plan) {
  if (!plan || !Array.isArray(plan.steps) || !plan.steps.length) throw new Error('plan needs steps[]');
  validateSteps(plan.steps, false);
  const query = plan.query ?? '';
  if (typeof query !== 'string' || !/^[A-Za-z0-9_=&]*$/.test(query)) throw new Error('plan query: letters, digits, _ = & only');
  return { viewport: plan.viewport ?? [1280, 720], touch: plan.touch === true, minFps: plan.minFps ?? 0, query, steps: plan.steps };
}

const readPath = (state, path) => path.split('.').reduce((o, k) => (o == null ? undefined : o[k]), state);

async function gameState(page) {
  return page.evaluate(() => window.__oni_state ?? null);
}

async function waitFor(page, cond, timeoutMs) {
  const deadline = Date.now() + timeoutMs;
  let last;
  while (Date.now() < deadline) {
    const state = await gameState(page);
    last = readPath(state, cond.path);
    if (last !== undefined && OPS[cond.op](last, cond.value)) return last;
    await page.waitForTimeout(50);
  }
  throw new Error(`until ${cond.path} ${cond.op} ${JSON.stringify(cond.value)} timed out (last=${JSON.stringify(last)})`);
}

function frameStats(buffer) {
  const png = PNG.sync.read(buffer);
  let sum = 0, sumSq = 0;
  const n = png.width * png.height;
  for (let i = 0; i < png.data.length; i += 4) {
    const lum = 0.2126 * png.data[i] + 0.7152 * png.data[i + 1] + 0.0722 * png.data[i + 2];
    sum += lum; sumSq += lum * lum;
  }
  const mean = sum / n;
  return { mean: +mean.toFixed(2), stddev: +Math.sqrt(Math.max(0, sumSq / n - mean * mean)).toFixed(2) };
}

async function canvasPoint(page, [fx, fy]) {
  const box = await page.locator('canvas').boundingBox();
  if (!box) throw new Error('canvas not visible');
  return { x: box.x + box.width * fx, y: box.y + box.height * fy };
}

// One CDP session per page: Chromium tracks an active touch per session, so touchMove and
// touchEnd must go through the session that sent touchStart.
const touchSessions = new WeakMap();
async function touch(page, type, point) {
  if (!touchSessions.has(page)) touchSessions.set(page, await page.context().newCDPSession(page));
  await touchSessions.get(page).send('Input.dispatchTouchEvent', { type, touchPoints: point ? [point] : [] });
}

async function perform(page, step, ctx) {
  const timeoutMs = step.timeoutMs ?? 8000;
  const [op] = Object.keys(step).filter(k => k !== 'timeoutMs' && k !== 'note');
  const arg = step[op];
  switch (op) {
    case 'focus': return page.locator('canvas').click({ position: { x: 5, y: 5 } });
    case 'down': return page.keyboard.down(arg);
    case 'up': return page.keyboard.up(arg);
    case 'hold': return page.keyboard.press(arg[0], { delay: arg[1] });
    case 'wait': return page.waitForTimeout(arg);
    case 'until': return waitFor(page, arg, timeoutMs * ctx.timeoutScale);
    case 'expect': {
      const state = await gameState(page);
      for (const cond of arg) {
        const actual = readPath(state, cond.path);
        if (actual === undefined || !OPS[cond.op](actual, cond.value)) {
          throw new Error(`expect ${cond.path} ${cond.op} ${JSON.stringify(cond.value)} failed (actual=${JSON.stringify(actual)})`);
        }
      }
      return;
    }
    case 'capture': {
      const buffer = await page.screenshot({ path: join(ctx.out, arg + '.png') });
      const stats = frameStats(buffer);
      ctx.report.captures.push({ name: arg + '.png', ...stats, state: await gameState(page) });
      if (stats.stddev < BLANK_STDDEV) throw new Error(`capture ${arg} looks blank (luminance stddev ${stats.stddev})`);
      return;
    }
    case 'repeat':
      for (let i = 0; i < arg.times; i++) for (const inner of arg.steps) await perform(page, inner, ctx);
      return;
    case 'touchTap': {
      const p = await canvasPoint(page, arg.slice(0, 2));
      await touch(page, 'touchStart', p);
      await page.waitForTimeout(arg[2] ?? 120);
      return touch(page, 'touchEnd');
    }
    case 'touchDrag': {
      const from = await canvasPoint(page, arg.from), to = await canvasPoint(page, arg.to);
      const steps = 12, ms = arg.ms ?? 600;
      await touch(page, 'touchStart', from);
      for (let i = 1; i <= steps; i++) {
        await page.waitForTimeout(ms / steps);
        await touch(page, 'touchMove', { x: from.x + (to.x - from.x) * i / steps, y: from.y + (to.y - from.y) * i / steps });
      }
      await page.waitForTimeout(arg.holdMs ?? 0);
      return touch(page, 'touchEnd');
    }
  }
}

async function main() {
  const args = readArgs();
  let plan;
  try {
    plan = validatePlan(JSON.parse(await readFile(args.plan, 'utf8')));
  } catch (err) {
    setupError('plan: ' + err.message);
  }
  const out = resolve(args.out);
  await mkdir(out, { recursive: false }).catch(err => setupError(`--out must be a new directory (${err.code})`));
  const report = { schema: 'oni-web-playtest/1', plan: args.plan, url: args.url, channel: args.channel,
    viewport: plan.viewport, touch: plan.touch, completed: 0, captures: [], errors: [], fpsSamples: [] };
  const browser = await chromium.launch({ channel: args.channel === 'chromium' ? undefined : args.channel,
    headless: !args.headed, args: args.headed ? [] : HEADLESS_GL_ARGS }).catch(err => setupError('browser launch: ' + err.message));
  report.browserVersion = browser.version();
  const page = await browser.newPage({ viewport: { width: plan.viewport[0], height: plan.viewport[1] },
    hasTouch: plan.touch, isMobile: plan.touch });
  page.on('pageerror', err => report.errors.push('pageerror: ' + err.message));
  page.on('console', msg => { if (msg.type() === 'error') report.errors.push('console: ' + msg.text()); });
  page.on('requestfailed', req => report.errors.push('requestfailed: ' + new URL(req.url()).pathname));
  page.on('response', res => { if (res.status() >= 400) report.errors.push(`http ${res.status()} ${new URL(res.url()).pathname}`); });
  const fpsTimer = setInterval(async () => {
    const fps = await gameState(page).then(s => s?.fps).catch(() => undefined);
    if (typeof fps === 'number' && fps > 0) report.fpsSamples.push(fps);
  }, 1000);
  try {
    const t0 = Date.now();
    const target = new URL(args.url);
    if (plan.query) target.search = plan.query;
    report.url = target.href;
    await page.goto(target.href, { waitUntil: 'domcontentloaded' });
    await page.waitForFunction(() => window.__oni_state && window.__oni_state.ready === true, null,
      { timeout: Number(args['boot-timeout-ms']) }).catch(() => {
      throw new Error('game never reported ready: is this a DEBUG export with the DebugBridge autoload?');
    });
    report.bootMs = Date.now() - t0;
    for (const step of plan.steps) {
      await perform(page, step, { out, report, timeoutScale: Number(args['timeout-scale']) });
      report.completed++;
    }
  } catch (err) {
    report.errors.push(err.message);
    report.failedStep = plan.steps[report.completed];
    await page.screenshot({ path: join(out, '_failure.png') }).catch(() => {});
  } finally {
    clearInterval(fpsTimer);
    await browser.close();
  }
  const fps = report.fpsSamples;
  report.fps = fps.length ? { min: Math.min(...fps), avg: +(fps.reduce((a, b) => a + b, 0) / fps.length).toFixed(1) } : null;
  if (plan.minFps && report.fps && report.fps.avg < plan.minFps) report.errors.push(`avg fps ${report.fps.avg} < ${plan.minFps}`);
  report.passed = report.errors.length === 0;
  await writeFile(join(out, 'report.json'), JSON.stringify(report, null, 2) + '\n');
  console.log(JSON.stringify({ passed: report.passed, completed: report.completed, steps: plan.steps.length,
    bootMs: report.bootMs, fps: report.fps, errors: report.errors, out }, null, 2));
  process.exit(report.passed ? 0 : EXIT_FAIL);
}

main().catch(err => setupError(err.stack || String(err)));
