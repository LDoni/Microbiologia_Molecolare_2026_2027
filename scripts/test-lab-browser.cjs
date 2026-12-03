// Run with NODE_PATH pointing to Playwright and the site served locally.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const base = process.env.COURSE_TEST_URL ?? 'http://127.0.0.1:8765';

const lessons = {
  '01': ['lab-01-fastq-asv', /Linux.*AmpWrap/, null, [60, 25, 35, 30]],
  '02': ['lab-02-atlantic-microbiome', /Atlantic/, null, [60, 20, 25, 25, 20]],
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

    await page.goto(`${base}/index.html`);
    const start = page.locator('.course-start:visible');
    assert.match(await start.innerText(), /Inizia dalla lezione 1/);
    const classLinks = await page.locator('.course-home .lang-block:visible ol li a')
      .evaluateAll(nodes => nodes.map(node => new URL(node.href).pathname.slice(1)));
    assert.deepEqual(classLinks, Object.values(lessons).map(([file]) => `${file}.html`));
    assert.equal(await page.locator('.navbar a[href$="bash.html"], .navbar a[href$="ampwrap.html"]').count(), 0);

    for (const [lab, [file, englishTitle, answers, schedule]] of Object.entries(lessons)) {
      await page.goto(`${base}/${file}.html`);
      const lesson = page.locator('[data-investigation]');
      await lesson.locator('.mission-card').first().waitFor();
      assert.equal(await lesson.locator('.mission-card').count(), lab === '01' ? 4 : 5);
      if (lab === '01' || lab === '02') {
        assert.equal(await lesson.locator('.math').count(), 0);
        const examples = await lesson.locator(':is(p, li) .lang-it code').allTextContents();
        const expectedExamples = lab === '01' ? ['$', '$MICROMOL_LAB01_READS'] : ['$', 'getwd()', '[2]'];
        for (const example of expectedExamples) assert.ok(examples.includes(example), example);
      }
      assert.equal(await lesson.locator('#nickname, #reset, #export, #final-note').count(), 0);
      const cards = lesson.locator('details.mission-card');
      const durations = (await cards.locator('.mission-duration').allTextContents()).map(text => Number.parseInt(text, 10));
      assert.equal(durations.reduce((total, duration) => total + duration, 0), 150);
      if (schedule) assert.deepEqual(durations, schedule);
      const buttons = cards.locator(':scope > summary');
      const last = cards.last();
      assert.equal(await last.evaluate(node => node.open), false);
      await buttons.last().focus();
      await buttons.last().press('Enter');
      assert.equal(await last.evaluate(node => node.open), true);
      await buttons.last().press('Enter');
      assert.equal(await last.evaluate(node => node.open), false);
      const forms = lesson.locator('.formative-question');
      if (answers) {
        const wrong = (await forms.first().locator('input[type=number]').count()) ? 999 : 1;
        await answer(forms.first(), wrong);
        assert.match(await forms.first().locator('[role=status]').innerText(), /Rivedi/);

        assert.equal(await forms.count(), answers.length);
        for (const [index, value] of answers.entries()) {
          const form = forms.nth(index);
          const card = form.locator('xpath=ancestor::details[1]');
          if (!(await card.evaluate(node => node.open))) await card.locator('summary').click();
          await answer(form, value);
          assert.match(await form.locator('[role=status]').innerText(), /Corretto/);
        }
      } else {
        assert.equal(await forms.count(), 0);
        const solutions = cards.locator('.lesson-solution');
        assert.equal(await solutions.count(), schedule.length);
        for (const card of await cards.all()) {
          if (!(await card.evaluate(node => node.open))) await card.locator(':scope > summary').click();
          const hint = card.locator('.lesson-hint');
          assert.equal(await hint.evaluate(node => node.open), false);
          await hint.locator('summary').click();
          assert.equal(await hint.evaluate(node => node.open), true);
          await hint.locator('summary').click();
          const solution = card.locator('.lesson-solution');
          assert.equal(await solution.evaluate(node => node.open), false);
          await solution.locator('summary').click();
          assert.equal(await solution.evaluate(node => node.open), true);
          assert.match(await solution.innerText(), /Controlla il tuo lavoro/);
          await solution.locator('summary').click();
          assert.equal(await solution.evaluate(node => node.open), false);
        }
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
        assert.deepEqual(await sections.evaluateAll(nodes => nodes.map(section => section.querySelectorAll('details.mission-card').length)), [1, 3]);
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
      if (answers) {
        assert.match(await page.title(), englishTitle);
        assert.match(await forms.last().locator('[role=status]').innerText(), /Correct/);
      } else {
        assert.match(await page.locator('main h1 .lang-en:visible').first().innerText(), englishTitle);
        assert.equal(await cards.first().getByText(/Check your work/).count(), 1);
      }

      const links = await lesson.locator('a[href]').evaluateAll(nodes => nodes.map(node => node.href));
      for (const link of links.filter(href => href.startsWith('http://127.'))) {
        assert.equal((await page.request.get(link)).ok(), true, link);
      }

      const images = await page.locator('main img[src]').evaluateAll(nodes => nodes.map(node => node.src));
      for (const url of new Set(images.filter(src => src.startsWith('http://127.')))) {
        const image = await page.request.get(url);
        assert.equal(image.ok(), true, url);
        assert.match(image.headers()['content-type'], /^image\//, url);
      }

      await page.setViewportSize({ width: 390, height: 844 });
      assert.equal(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), true);
      await page.evaluate(() => document.fonts.ready);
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
    await staticPage.goto(`${base}/lab-01-fastq-asv.html`);
    const replay = staticPage.locator('.mission-card').filter({ hasText: /ampwrap short/ }).first();
    await replay.locator(':scope > summary').click();
    assert.equal(await replay.locator('.mission-body').isVisible(), true);
    assert.match(await replay.innerText(), /ampwrap short/);
    await offlineScripts.close();
  } finally {
    await browser.close();
  }
})().catch(error => {
  console.error(error);
  process.exit(1);
});
