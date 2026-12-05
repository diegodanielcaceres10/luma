import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const root = resolve(process.cwd(), '..');
const read = (path: string) => readFileSync(resolve(root, path), 'utf8');

const codeownersPath = '.github/CODEOWNERS';
const templatePath = '.github/pull_request_template.md';

describe('repository governance', () => {
  describe('CODEOWNERS', () => {
    const rules = () =>
      read(codeownersPath)
        .split('\n')
        .map((line) => line.trim())
        .filter((line) => line && !line.startsWith('#'));

    it('exists', () => {
      expect(existsSync(resolve(root, codeownersPath))).toBe(true);
    });

    it('assigns an owner to every path with a catch-all rule', () => {
      expect(rules()[0]).toMatch(/^\*\s+@[\w-]+(\/[\w-]+)?(\s+@[\w-]+(\/[\w-]+)?)*$/);
    });

    it('gives the pipelines an explicit owner', () => {
      expect(rules().some((rule) => /^\/\.github\/\s+@[\w-]+/.test(rule))).toBe(true);
    });

    it('only uses well-formed rules (a path followed by one or more owners)', () => {
      expect(rules().filter((rule) => !/^\S+(\s+@[\w-]+(\/[\w-]+)?)+$/.test(rule))).toEqual([]);
    });
  });

  describe('pull request template', () => {
    it('exists', () => {
      expect(existsSync(resolve(root, templatePath))).toBe(true);
    });

    it('asks for a summary and the type of change', () => {
      const template = read(templatePath);

      expect(template).toMatch(/^## Summary\r?$/m);
      expect(template).toMatch(/^## Type of change\r?$/m);
      expect(template).toMatch(/^- \[ \] /m);
    });

    it('does not repeat the checks the pipeline already enforces', () => {
      expect(read(templatePath)).not.toMatch(/npm run|Checklist|Lista de verificaci/i);
    });
  });
});
