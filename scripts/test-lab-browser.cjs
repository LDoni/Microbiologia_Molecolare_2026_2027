// Browser checks for the Italian classroom edition.
// Serve the rendered site first, then run:
//   NODE_PATH=/path/to/node_modules node scripts/test-lab-browser.cjs
//   COURSE_LABS=02,03,04  (default: all four lessons)
// Optional:
//   COURSE_TEST_URL=https://host/course/
//   CHROMIUM_EXECUTABLE_PATH=/absolute/path/to/chromium
// No browser installation or external scientific analysis is performed here.

const assert = require('node:assert/strict');
const { chromium } = require('playwright');

const base = new URL(
  (process.env.COURSE_TEST_URL || 'http://127.0.0.1:8765').replace(/\/+$/, '') + '/'
);
const lessons = [
  { id: '01', cards: 5, file: 'lab-01-fastq-asv.html' },
  { id: '02', cards: 2, file: 'lab-02-atlantic-microbiome.html' },
  { id: '03', cards: 8, file: 'lab-03-interactive-investigation.html' },
  { id: '04', cards: 6, file: 'lab-04-virtual-experiment.html' },
].filter(lab => !process.env.COURSE_LABS || process.env.COURSE_LABS.split(',').includes(lab.id));
assert.ok(lessons.length, "COURSE_LABS must select at least one lab");
const resourceCache = new Map();

function urlFor(file) {
  return new URL(file, base).href;
}

async function navigate(page, url) {
  const response = await page.goto(url, { waitUntil: 'domcontentloaded' });
  assert.ok(response?.ok(), 'Page unavailable: ' + url);
  await page.locator('main').waitFor();
  assert.equal(await page.locator('html').getAttribute('lang'), 'it', 'Italian page language');
}

async function resource(page, href) {
  const url = new URL(href);
  url.hash = '';
  if (!resourceCache.has(url.href)) {
    const response = await page.request.get(url.href);
    assert.ok(response.ok(), 'Missing local resource: ' + url.href + ' (' + response.status() + ')');
    const type = response.headers()['content-type'] || '';
    const html = /(?:text\/html|application\/xhtml\+xml)/i.test(type) ? await response.text() : null;
    resourceCache.set(url.href, { type, html });
  }
  return resourceCache.get(url.href);
}

async function checkLinks(page) {
  // Open disclosures first so links in worked solutions are covered as well.
  const links = await page.locator('main a[href]').evaluateAll(nodes =>
    nodes.filter(node => node.getClientRects().length && getComputedStyle(node).visibility !== 'hidden')
      .map(node => node.href)
  );
  for (const href of new Set(links)) {
    const url = new URL(href);
    if (!/^https?:$/.test(url.protocol) || url.origin !== base.origin) continue;
    const target = await resource(page, url.href);
    if (!url.hash || url.hash === '#') continue;
    const id = decodeURIComponent(url.hash.slice(1));
    if (target.html !== null) {
      const exists = await page.evaluate(({ html, id }) => {
        const document = new DOMParser().parseFromString(html, 'text/html');
        return !!document.getElementById(id) || document.getElementsByName(id).length > 0;
      }, { html: target.html, id });
      assert.ok(exists, 'Missing anchor: ' + url.href);
    }
  }
}

async function checkImages(page) {
  const images = page.locator('main img[src]');
  assert.ok(await images.count() > 0, 'Lesson has supporting figures');
  await page.waitForFunction(() =>
    [...document.querySelectorAll('main img[src]')].every(image => image.complete && image.naturalWidth > 0),
    null, { timeout: 15000 }
  );
  const sources = await images.evaluateAll(nodes => nodes.map(node => node.currentSrc || node.src));
  for (const src of new Set(sources)) {
    const url = new URL(src);
    if (!/^https?:$/.test(url.protocol) || url.origin !== base.origin) continue;
    const { type } = await resource(page, url.href);
    assert.match(type, /^image\//, 'Image content type: ' + src);
  }
  const missingAlt = await images.evaluateAll(nodes =>
    nodes.filter(image => !image.alt.trim()).map(image => image.src)
  );
  assert.deepEqual(missingAlt, [], 'Figures have meaningful alternative text');
}

async function checkStudentLayout(page, host, lab) {
  assert.equal(await page.locator('#quarto-content.page-layout-full').count(), 1,
    'LAB ' + lab.id + ': wide lesson layout');
  assert.equal(await page.locator('details.mission-card').count(), lab.cards,
    'LAB ' + lab.id + ': all activities are rendered');
  assert.equal(await host.locator('details.mission-card').count(), lab.cards,
    'LAB ' + lab.id + ': all activities are covered by the lesson controls');
  assert.equal(await host.locator('.mission-duration').count(), 0,
    'LAB ' + lab.id + ': no duration labels on the student page');
}

async function checkSea4BlueIndex(page) {
  const sidebar = page.locator('#quarto-sidebar #TOC');
  const indexBox = await sidebar.boundingBox();
  const contentBox = await page.locator('main').boundingBox();
  assert.ok(indexBox && contentBox && indexBox.x < contentBox.x, 'LAB 02 index is to the left');

  const analysis = page.locator('details#sea4blue');
  const heading = sidebar.getByRole('link', { name: '2. Analisi SEA4BLUE', exact: true });
  const map = sidebar.getByRole('link', { name: 'Mappa del transetto', exact: true });
  assert.equal(await analysis.evaluate(node => node.open), false);
  await heading.click();
  assert.equal(await analysis.evaluate(node => node.open), true, 'Index opens the analysis');
  await analysis.evaluate(node => { node.open = false; });
  await map.click();
  assert.equal(await analysis.evaluate(node => node.open), true, 'Index opens a subsection');
  assert.ok(await page.locator('#mappa-del-transetto').isVisible(), 'The target heading is visible');
}

async function checkDisclosures(host) {
  const cards = host.locator('details.mission-card');
  assert.ok(await cards.count() > 0, 'At least one activity is available');
  for (const card of await cards.all()) {
    const summary = card.locator(':scope > summary');
    const initiallyOpen = await card.evaluate(node => node.open);
    await summary.focus();
    await summary.press('Enter');
    assert.equal(await card.evaluate(node => node.open), !initiallyOpen, 'Keyboard toggles an activity');
    await summary.press('Enter');
    assert.equal(await card.evaluate(node => node.open), initiallyOpen, 'Second toggle restores the state');
  }

  const openAll = host.getByRole('button', { name: 'Apri tutte le attività', exact: true });
  const closeAll = host.getByRole('button', { name: 'Chiudi tutte le attività', exact: true });
  await openAll.click();
  assert.ok(await cards.evaluateAll(nodes => nodes.every(node => node.open)), 'Open all activities');
  await closeAll.click();
  assert.ok(await cards.evaluateAll(nodes => nodes.every(node => !node.open)), 'Close all activities');
  await openAll.click();

  // Nested hints and answers are native disclosures and must remain keyboard-operable.
  const nested = host.locator('details:not(.mission-card)').first();
  if (await nested.count()) {
    const initiallyOpen = await nested.evaluate(node => node.open);
    const summary = nested.locator(':scope > summary');
    await summary.focus();
    await summary.press('Enter');
    assert.equal(await nested.evaluate(node => node.open), !initiallyOpen, 'Hint/answer disclosure opens');
    await summary.press('Enter');
    assert.equal(await nested.evaluate(node => node.open), initiallyOpen, 'Hint/answer disclosure closes');
  }

  // This also exposes figures and links inside optional worked answers.
  await host.locator('details').evaluateAll(nodes => nodes.forEach(node => { node.open = true; }));
}

async function checkQuizzes(host) {
  const quizzes = host.locator('[data-quiz]');
  assert.ok(await quizzes.count() > 0, 'Formative questions are present');
  for (const quiz of await quizzes.all()) {
    const correct = quiz.locator('input[type="radio"][data-correct="true"]');
    const wrong = quiz.locator('input[type="radio"]:not([data-correct="true"])').first();
    const button = quiz.locator('[data-check-answer]');
    const feedback = quiz.locator('[data-quiz-feedback]');
    const legend = (await quiz.locator('legend').innerText()).trim();
    assert.equal(await correct.count(), 1, 'One correct radio answer: ' + legend);
    assert.ok(await wrong.count() > 0, 'At least one distractor: ' + legend);
    assert.equal(await feedback.getAttribute('role'), 'status');
    assert.equal(await feedback.getAttribute('aria-live'), 'polite');

    await button.click();
    assert.ok((await feedback.innerText()).trim(), 'An empty submission gets instructions: ' + legend);
    assert.equal(await quiz.locator('input:checked').count(), 0, 'No answer is selected automatically');

    await wrong.check();
    assert.equal((await feedback.textContent()).trim(), '', 'Changing answer clears prior feedback');
    await button.click();
    assert.ok(await feedback.evaluate(node => node.classList.contains('is-incorrect')), 'Wrong answer feedback');
    const wrongExplanation = await wrong.getAttribute('data-feedback-it');
    if (wrongExplanation) assert.equal((await feedback.textContent()).trim(), wrongExplanation.trim());

    await correct.check();
    assert.equal((await feedback.textContent()).trim(), '', 'Correction clears stale feedback');
    assert.ok(await feedback.evaluate(node =>
      !node.classList.contains('is-correct') && !node.classList.contains('is-incorrect')
    ), 'Correction clears stale feedback classes');
    await button.click();
    assert.ok(await feedback.evaluate(node => node.classList.contains('is-correct')), 'Correct answer feedback');
    const correctExplanation = await correct.getAttribute('data-feedback-it');
    if (correctExplanation) assert.equal((await feedback.textContent()).trim(), correctExplanation.trim());

    // A later choice must not inherit "correct" from the previous answer.
    await wrong.check();
    assert.equal((await feedback.textContent()).trim(), '', 'A later answer starts without old feedback');
    assert.ok(await feedback.evaluate(node =>
      !node.classList.contains('is-correct') && !node.classList.contains('is-incorrect')
    ));
  }
}

async function checkCopy(page, context) {
  const button = page.locator('main [data-copy-code], main .code-copy-button').first();
  if (!await button.count()) return 'not present';
  const expected = await button.evaluate(node => {
    const pre = node.closest('pre') || node.closest('.code-copy-outer-scaffold, .sourceCode')?.querySelector('pre');
    const code = pre?.querySelector('code');
    return code ? (code.innerText || code.textContent) : null;
  });
  assert.ok(expected?.trim(), 'Copy button has a code block');
  const secureClipboard = await page.evaluate(() => !!navigator.clipboard && window.isSecureContext);
  if (secureClipboard) {
    await context.grantPermissions(['clipboard-read', 'clipboard-write'], { origin: base.origin });
  }
  await button.click();
  if (secureClipboard) {
    await page.waitForFunction(async expected => {
      try {
        const copied = await navigator.clipboard.readText();
        return copied.replace(/\r\n/g, '\n').trimEnd() === expected.replace(/\r\n/g, '\n').trimEnd();
      } catch (_) {
        return false;
      }
    }, expected, { timeout: 5000 });
    return 'clipboard checked';
  }
  // HTTP hosts other than localhost may lack the browser Clipboard API.
  // The component must either confirm its fallback or give a usable manual instruction.
  await page.waitForFunction(() =>
    [...document.querySelectorAll('main [data-copy-code], main .code-copy-button')].some(node =>
      /Copiato|Seleziona e copia/i.test(node.textContent + ' ' + (node.title || '')) ||
      node.classList.contains('code-copy-button-checked')
    ), null, { timeout: 5000 });
  return 'insecure-context fallback checked';
}

async function checkZoom(page) {
  const button = page.locator('main .figure-enlarge').first();
  if (!await button.count()) return 'not present';
  await button.click();
  const dialog = page.locator('dialog.figure-dialog[open]');
  await dialog.waitFor();
  const image = dialog.locator('img');
  await image.waitFor();
  await page.waitForFunction(() => {
    const image = document.querySelector('dialog.figure-dialog[open] img');
    return image?.complete && image.naturalWidth > 0;
  });
  assert.ok((await image.getAttribute('alt'))?.trim(), 'Enlarged image has alt text');
  await page.keyboard.press('Escape');
  assert.equal(await page.locator('dialog.figure-dialog[open]').count(), 0, 'Escape closes figure');
  await button.click();
  await page.locator('dialog.figure-dialog[open]').getByRole('button', { name: 'Chiudi figura' }).click();
  assert.equal(await page.locator('dialog.figure-dialog[open]').count(), 0, 'Button closes figure');
  return 'checked';
}

async function checkMobile(page, host) {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.evaluate(() => document.fonts ? document.fonts.ready.then(() => true) : true);
  assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth + 1),
    'No horizontal page overflow at 390px');
  // Exercise an answer at the mobile size too, not just a width calculation.
  const quiz = host.locator('[data-quiz]').first();
  await quiz.locator('input[data-correct="true"]').check();
  await quiz.locator('[data-check-answer]').click();
  assert.ok(await quiz.locator('[data-quiz-feedback]').evaluate(node => node.classList.contains('is-correct')),
    'Quiz remains usable on mobile');
  const firstCard = host.locator('details.mission-card').first();
  await firstCard.locator(':scope > summary').click();
  assert.equal(await firstCard.evaluate(node => node.open), false, 'Mobile disclosure closes');
  await firstCard.locator(':scope > summary').click();
  assert.equal(await firstCard.evaluate(node => node.open), true, 'Mobile disclosure reopens');
  await checkZoom(page);
  assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth + 1),
    'No page overflow after mobile interactions');
}

(async () => {
  const options = { headless: true };
  if (process.env.CHROMIUM_EXECUTABLE_PATH) {
    options.executablePath = process.env.CHROMIUM_EXECUTABLE_PATH;
  }
  const browser = await chromium.launch(options);
  const errors = [];
  try {
    const homeContext = await browser.newContext();
    const home = await homeContext.newPage();
    await navigate(home, urlFor('index.html'));
    const homeLinks = await home.locator('main a[href]').evaluateAll(nodes =>
      nodes.filter(node => node.getClientRects().length).map(node => node.href)
    );
    for (const lab of lessons) {
      assert.ok(homeLinks.some(href => new URL(href).pathname === new URL(urlFor(lab.file)).pathname),
        'Homepage links to LAB ' + lab.id);
    }
    await homeContext.close();

    for (const lab of lessons) {
      // A new context gives every lesson a clean browser, without shared student state.
      const context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
      await context.addInitScript(() => {
        window.__courseLocalStorageWrites = [];
        const original = Storage.prototype.setItem;
        Storage.prototype.setItem = function(key, value) {
          if (this === window.localStorage) window.__courseLocalStorageWrites.push(String(key));
          return original.call(this, key, value);
        };
      });
      const page = await context.newPage();
      page.on('pageerror', error => errors.push('LAB ' + lab.id + ': ' + error.message));
      await navigate(page, urlFor(lab.file));
      const host = page.locator('[data-investigation="' + lab.id + '"]');
      await host.locator('.lesson-controls').waitFor();
      assert.equal(await page.locator(
        '#nickname, input[name="nickname"], [data-nickname], #score, #total-score, ' +
        '[data-lab-score], [data-first-attempt], [data-export-report], #export, #final-note'
      ).count(), 0, 'No student identity, score or export controls');

      await checkStudentLayout(page, host, lab);
      if (lab.id === "02") await checkSea4BlueIndex(page);
      await checkDisclosures(host);
      await checkQuizzes(host);
      await checkImages(page);
      await checkLinks(page);
      const copy = await checkCopy(page, context);
      const zoom = await checkZoom(page);
      await checkMobile(page, host);

      // Quarto may initialize an empty tabset preferences object at page load.
      const storage = await page.evaluate(() => ({
        writes: window.__courseLocalStorageWrites,
        entries: Object.entries(localStorage),
      }));
      const quartoTabsetsKey = 'quarto-persistent-tabsets-data';
      assert.deepEqual(storage.writes.filter(key => key !== quartoTabsetsKey), [],
        'Lesson interactions do not write localStorage');
      assert.deepEqual(storage.entries.filter(([key, value]) => key !== quartoTabsetsKey || value !== '{}'), [],
        'No student state remains in localStorage');

      await page.reload({ waitUntil: 'domcontentloaded' });
      await host.locator('.lesson-controls').waitFor();
      assert.equal(await host.locator('[data-quiz] input:checked').count(), 0,
        'Answers are not restored on reload');
      assert.ok(await host.locator('[data-quiz-feedback]').evaluateAll(nodes =>
        nodes.every(node => !node.textContent.trim())
      ), 'Feedback is not restored on reload');
      console.log('LAB ' + lab.id + ': layout, disclosures, quizzes, resources and mobile PASS; copy: ' +
        copy + '; zoom: ' + zoom);
      await context.close();
    }

    assert.deepEqual(errors, [], 'No uncaught JavaScript errors');

    // Core lesson text and native disclosures must remain readable without JavaScript.
    const staticContext = await browser.newContext({ javaScriptEnabled: false });
    const staticPage = await staticContext.newPage();
    await navigate(staticPage, urlFor(lessons[0].file));
    const first = staticPage.locator('details.mission-card').first();
    const initial = await first.evaluate(node => node.open);
    await first.locator(':scope > summary').click();
    assert.equal(await first.evaluate(node => node.open), !initial);
    if (!await first.evaluate(node => node.open)) await first.locator(':scope > summary').click();
    assert.ok(await first.locator('.mission-body').isVisible(), 'Lesson is readable without JavaScript');
    await staticContext.close();
    console.log('All selected Italian labs passed. English pages, R execution and scientific pipelines are outside this test.');
  } finally {
    await browser.close();
  }
})().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
