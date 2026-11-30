// Run with NODE_PATH pointing to Playwright and the site served at 8765.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');

const lessons = {
  '01': ['lab-01-fastq-asv', /FASTQ/, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
  '02': ['lab-02-atlantic-microbiome', /Atlantic/, [17, 0, 15, 43, 1219, 0, 0, 0, 0, 0]],
  '03': ['lab-03-interactive-investigation', /Outbreak/, [0, 0, 0, 0, 4287, 0, 2, 0, 0, 0]],
  '04': ['lab-04-virtual-experiment', /Phage/, [64, 0, 12, 52, 4, 5, 0, 0, 6, 0]],
};

async function answer(form, value) {
  const number = form.locator('input[type=number]');
  if (await number.count()) await number.fill(String(value));
  else await form.locator(`input[value="${value}"]`).check();
  await form.getByRole('button').click();
}

(async () => {
  const browser = await chromium.launch({ headless: true });
  try {
    const page = await browser.newPage();
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));

    for (const [lab, [file, englishTitle, answers]] of Object.entries(lessons)) {
      await page.goto(`http://127.0.0.1:8765/${file}.html`);
      const lesson = page.locator('[data-investigation]');
      await lesson.locator('.mission-card').first().waitFor();
      assert.equal(await lesson.locator('.mission-card').count(), 5);
      assert.equal(await lesson.locator('#nickname, #reset, #export, #final-note').count(), 0);
      const buttons = lesson.locator('.mission-card .reveal');
      const forms = lesson.locator('.formative-question');
      assert.equal(await buttons.nth(1).isDisabled(), true);
      const wrong = (await forms.first().locator('input[type=number]').count()) ? 999 : 1;
      await answer(forms.first(), wrong);
      assert.match(await forms.first().locator('[role=status]').innerText(), /Rivedi/);
      assert.equal(await buttons.nth(1).isDisabled(), true);

      for (const [index, value] of answers.entries()) {
        await buttons.nth(Math.floor(index / 2)).click();
        await answer(forms.nth(index), value);
        assert.match(await forms.nth(index).locator('[role=status]').innerText(), /Corretto/);
      }

      await page.locator('.lang-toggle[data-lang=en]').click();
      assert.equal(await page.locator('html').getAttribute('lang'), 'en');
      assert.match(await page.title(), englishTitle);
      assert.match(await forms.last().locator('[role=status]').innerText(), /Correct/);

      const links = await lesson.locator('a[href]').evaluateAll(nodes => nodes.map(node => node.href));
      for (const link of links.filter(href => href.startsWith('http://127.'))) {
        assert.equal((await page.request.get(link)).ok(), true, link);
      }

      await page.setViewportSize({ width: 390, height: 844 });
      assert.equal(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), true);
      await page.setViewportSize({ width: 1280, height: 900 });

      await page.reload();
      assert.equal(await buttons.nth(1).isDisabled(), true);
      await page.locator('.lang-toggle[data-lang=it]').click();
      console.log(`LAB ${lab}: feedback, progression, language, mobile and resources PASS`);
    }
    assert.deepEqual(errors, []);
  } finally {
    await browser.close();
  }
})().catch(error => {
  console.error(error);
  process.exit(1);
});
