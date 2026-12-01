// Run with NODE_PATH pointing to Playwright and the site served at 8765.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');

const lessons = {
  '01': ['lab-01-fastq-asv', /Linux.*AmpWrap/, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
  '02': ['lab-02-atlantic-microbiome', /Atlantic/, [0, 0, 17, 43, 1219, 0, 0, 0, 0, 0]],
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

    await page.goto('http://127.0.0.1:8765/index.html');
    const start = page.locator('.course-start:visible');
    assert.match(await start.innerText(), /Inizia dalla lezione 1/);
    const classLinks = await page.locator('.course-home .lang-block:visible ol li a')
      .evaluateAll(nodes => nodes.map(node => new URL(node.href).pathname.slice(1)));
    assert.deepEqual(classLinks, Object.values(lessons).map(([file]) => `${file}.html`));
    assert.equal(await page.locator('.navbar a[href$="bash.html"], .navbar a[href$="ampwrap.html"]').count(), 0);

    for (const [lab, [file, englishTitle, answers]] of Object.entries(lessons)) {
      await page.goto(`http://127.0.0.1:8765/${file}.html`);
      const lesson = page.locator('[data-investigation]');
      await lesson.locator('.mission-card').first().waitFor();
      assert.equal(await lesson.locator('.mission-card').count(), 5);
      if (lab === '01' || lab === '02') {
        assert.equal(await lesson.locator('.math').count(), 0);
        const examples = await lesson.locator('p .lang-it code').allTextContents();
        const expectedExamples = lab === '01' ? ['$', '$MICROMOL_LAB01_READS'] : ['$', 'mean(demo$reads)', 'table(demo$zone)'];
        for (const example of expectedExamples) assert.ok(examples.includes(example), example);
      }
      assert.equal(await lesson.locator('#nickname, #reset, #export, #final-note').count(), 0);
      const cards = lesson.locator('details.mission-card');
      const buttons = cards.locator('summary');
      const last = cards.last();
      assert.equal(await last.evaluate(node => node.open), false);
      await buttons.last().focus();
      await buttons.last().press('Enter');
      assert.equal(await last.evaluate(node => node.open), true);
      await buttons.last().press('Enter');
      assert.equal(await last.evaluate(node => node.open), false);
      const forms = lesson.locator('.formative-question');
      const wrong = (await forms.first().locator('input[type=number]').count()) ? 999 : 1;
      await answer(forms.first(), wrong);
      assert.match(await forms.first().locator('[role=status]').innerText(), /Rivedi/);

      for (const [index, value] of answers.entries()) {
        const mission = Math.floor(index / 2);
        if (index % 2 === 0 && !(await cards.nth(mission).evaluate(node => node.open))) {
          await buttons.nth(mission).click();
        }
        await answer(forms.nth(index), value);
        assert.match(await forms.nth(index).locator('[role=status]').innerText(), /Corretto/);
      }

      const nextClass = Object.entries(lessons)[Number(lab)];
      if (nextClass) {
        const [, [nextFile]] = nextClass;
        const nextHref = await page.locator('.lesson-nav .next-class').evaluate(node => node.href);
        assert.equal(new URL(nextHref).pathname, `/${nextFile}.html`);
      }
      if (lab === '01') {
        const chapterNav = page.locator('.chapter-nav');
        const chapterLinks = chapterNav.getByRole('link');
        const sections = lesson.locator('.lesson-chapter');
        assert.deepEqual(await sections.locator('h2').evaluateAll(nodes => nodes.map(node => node.id)), ['bash', 'ampwrap']);
        assert.deepEqual(await sections.evaluateAll(nodes => nodes.map(section => section.querySelectorAll('details.mission-card').length)), [2, 3]);
        assert.match(await sections.first().locator('h2').innerText(), /Bash essenziale per il metabarcoding/);
        assert.equal((await sections.last().locator('h2').innerText()).trim(), 'AmpWrap');
        await chapterLinks.last().click();
        assert.equal(new URL(page.url()).hash, '#ampwrap');
        assert.equal(page.context().pages().length, 1);
        await chapterLinks.first().click();
        assert.equal(new URL(page.url()).hash, '#bash');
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
      assert.equal(await cards.last().evaluate(node => node.open), false);
      await page.locator('.lang-toggle[data-lang=it]').click();
      console.log(`LAB ${lab}: disclosures, feedback, language, mobile and resources PASS`);
    }
    assert.deepEqual(errors, []);

    const offlineScripts = await browser.newContext({ javaScriptEnabled: false });
    const staticPage = await offlineScripts.newPage();
    await staticPage.goto('http://127.0.0.1:8765/lab-01-fastq-asv.html');
    const fourth = staticPage.locator('.mission-card').nth(3);
    await fourth.locator('summary').click();
    assert.equal(await fourth.locator('.mission-body').isVisible(), true);
    assert.match(await fourth.innerText(), /ampwrap short/);
    await offlineScripts.close();
  } finally {
    await browser.close();
  }
})().catch(error => {
  console.error(error);
  process.exit(1);
});
