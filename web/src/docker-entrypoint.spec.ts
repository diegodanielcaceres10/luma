import { spawnSync } from 'node:child_process';
import { chmodSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

const script = resolve(process.cwd(), '..', 'docker/web/docker-entrypoint.sh');
const hasShell = process.platform !== 'win32' && spawnSync('sh', ['-c', 'true']).status === 0;

describe('docker-entrypoint.sh', () => {
  describe.skipIf(!hasShell)('when executed', () => {
    const bin = mkdtempSync(join(tmpdir(), 'entrypoint-'));
    const fakeNpm = join(bin, 'npm');

    beforeAll(() => {
      writeFileSync(fakeNpm, '#!/bin/sh\necho "npm $*"\n');
      chmodSync(fakeNpm, 0o755);
    });

    afterAll(() => rmSync(bin, { recursive: true, force: true }));

    const run = (appEnv?: string) =>
      spawnSync('sh', [script], {
        encoding: 'utf8',
        env: { PATH: `${bin}:${process.env['PATH'] ?? ''}`, ...(appEnv === undefined ? {} : { APP_ENV: appEnv }) },
      });

    it('starts the dev server when APP_ENV is local', () => {
      expect(run('local').stdout.trim()).toBe('npm start');
    });

    it('defaults to local when APP_ENV is not defined', () => {
      expect(run().stdout.trim()).toBe('npm start');
    });

    it.each([
      ['dev', 'development'],
      ['prod', 'production'],
    ])('builds with the matching Angular configuration when APP_ENV is %s', (appEnv, configuration) => {
      expect(run(appEnv).stdout.trim()).toBe(`npm run build -- --configuration=${configuration}`);
    });

    it.each(['prd', 'staging'])('fails without running npm when APP_ENV is %s, which is not a supported environment', (appEnv) => {
      const result = run(appEnv);

      expect(result.status).toBe(1);
      expect(result.stdout).toBe('');
      expect(result.stderr).toContain(`unsupported APP_ENV '${appEnv}'`);
    });
  });
});
