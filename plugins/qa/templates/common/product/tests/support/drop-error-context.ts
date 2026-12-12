// A reporter that deletes the error-context.md of every failed test as soon as the test ends.
// Made by the qa plugin of the jalankan-tiket kit.
//
// Playwright writes error-context.md for each failed test. It holds an aria snapshot of the page or of the
// asserted element, and a snapshot shows the value of every text field, a password field included. Turning off
// the page snapshot is not enough: an assertion such as toHaveText on a container adds its own snapshot. The
// error message stays in test-results.json and in the list output, and the screenshot stays in test-results/.
import type { Reporter, TestCase, TestResult } from '@playwright/test/reporter';
import { rmSync } from 'node:fs';

export default class DropErrorContext implements Reporter {
  onTestEnd(_test: TestCase, result: TestResult) {
    for (const attachment of result.attachments) {
      if (attachment.name === 'error-context' && attachment.path) rmSync(attachment.path, { force: true });
    }
  }
}
