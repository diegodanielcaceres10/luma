import { spawnSync } from 'node:child_process';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

const script = resolve(process.cwd(), 'scripts/coverage-summary.mjs');

describe('coverage summary script (scripts/coverage-summary.mjs)', () => {
  let dir: string;

  const run = (file: string) => spawnSync('node', [script, file], { encoding: 'utf8' });

  beforeEach(() => {
    dir = mkdtempSync(join(tmpdir(), 'coverage-summary-'));
  });

  afterEach(() => rmSync(dir, { recursive: true, force: true }));

  it('prints a Markdown table with the four totals', () => {
    const file = join(dir, 'coverage-summary.json');
    const metric = (pct: number, covered: number, total: number) => ({ total, covered, skipped: 0, pct });
    writeFileSync(
      file,
      JSON.stringify({
        total: {
          statements: metric(99.93, 1462, 1463),
          branches: metric(99.71, 344, 345),
          functions: metric(100, 100, 100),
          lines: metric(100, 1007, 1007),
        },
      }),
    );

    const result = run(file);

    expect(result.status).toBe(0);
    expect(result.stdout).toContain('| Metric | Covered | Total | % |');
    expect(result.stdout).toContain('| Statements | 1462 | 1463 | 99.93% |');
    expect(result.stdout).toContain('| Branches | 344 | 345 | 99.71% |');
    expect(result.stdout).toContain('| Functions | 100 | 100 | 100% |');
    expect(result.stdout).toContain('| Lines | 1007 | 1007 | 100% |');
  });

  it('reports a missing summary without failing the job', () => {
    const result = run(join(dir, 'missing.json'));

    expect(result.status).toBe(0);
    expect(result.stdout).toContain('Coverage summary not found');
  });

  it('reports an unreadable summary without failing the job', () => {
    const file = join(dir, 'broken.json');
    writeFileSync(file, '{ not json');

    const result = run(file);

    expect(result.status).toBe(0);
    expect(result.stdout).toContain('Coverage summary not found');
  });
});
