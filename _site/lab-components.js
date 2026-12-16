/* Classroom interactions: feedback, copy and figure zoom.
 * No accounts, scores, attempt history, browser storage or remote requests.
 */
document.addEventListener("DOMContentLoaded", () => {
  "use strict";

  document.querySelectorAll("[data-quiz]").forEach((quiz, index) => {
    const feedback = quiz.querySelector("[data-quiz-feedback]");
    const button = quiz.querySelector("[data-check-answer]");
    if (!feedback || !button) return;
    feedback.setAttribute("role", "status");
    feedback.setAttribute("aria-live", "polite");
    quiz.querySelectorAll('input[type="radio"]').forEach(input => {
      if (!input.name) input.name = "question-" + index;
      input.addEventListener("change", () => {
        feedback.textContent = "";
        feedback.classList.remove("is-correct", "is-incorrect");
      });
    });
    button.addEventListener("click", event => {
      event.preventDefault();
      const choice = quiz.querySelector('input[type="radio"]:checked');
      feedback.classList.remove("is-correct", "is-incorrect");
      if (!choice) {
        feedback.textContent = "Scegli una risposta, poi confronta il tuo ragionamento con il feedback.";
        return;
      }
      const correct = choice.dataset.correct === "true";
      feedback.textContent = choice.dataset.feedbackIt || choice.dataset.feedback ||
        (correct ? "Corretto. Spiega quale osservazione sostiene la risposta." :
          "Rileggi il dato indicato nella domanda e riprova.");
      feedback.classList.add(correct ? "is-correct" : "is-incorrect");
    });
  });

  // Preserve native <details> keyboard interaction and make a long lesson easy to scan.
  document.querySelectorAll("[data-investigation]").forEach(host => {
    const cards = [...host.querySelectorAll("details.mission-card")];
    if (!cards.length) return;
    const toolbar = document.createElement("div");
    toolbar.className = "lesson-controls";
    toolbar.setAttribute("aria-label", "Visualizzazione delle attività");
    for (const [label, open] of [["Apri tutte le attività", true], ["Chiudi tutte le attività", false]]) {
      const button = document.createElement("button");
      button.type = "button";
      button.textContent = label;
      button.addEventListener("click", () => cards.forEach(card => { card.open = open; }));
      toolbar.append(button);
    }
    host.prepend(toolbar);
  });

  function revealSection(hash) {
    if (!hash) return;
    let id;
    try {
      id = decodeURIComponent(hash.slice(1));
    } catch {
      return;
    }
    const target = document.getElementById(id);
    for (let details = target?.closest("details"); details; details = details.parentElement.closest("details")) {
      details.open = true;
    }
  }

  document.querySelectorAll('#TOC a[data-scroll-target], .chapter-nav a[href^="#"]').forEach(link => {
    link.addEventListener("click", () => revealSection(link.hash));
  });
  revealSection(window.location.hash);
  window.addEventListener("hashchange", () => revealSection(window.location.hash));

  // Keep the destination outside the code and the clipboard payload.
  document.querySelectorAll("main pre.bash, main pre.r").forEach((pre, index) => {
    const box = pre.closest(".code-copy-outer-scaffold") || pre;
    const terminal = pre.classList.contains("bash");
    const title = document.createElement("div");
    title.className = "code-destination " + (terminal ? "terminal-title" : "rstudio-title");
    title.id = "code-destination-" + index;
    for (const [lang, text] of [
      ["it", terminal ? "Esegui nel terminale Linux" : "Esegui in RStudio · Script R"],
      ["en", terminal ? "Run in the Linux terminal" : "Run in RStudio · R script"]
    ]) {
      const label = document.createElement("span");
      label.className = "lang-" + lang;
      label.textContent = text;
      title.append(label);
    }
    pre.setAttribute("aria-labelledby", title.id);
    box.before(title);
  });

  // Plain Pandoc output and hand-written examples also get a copy button.
  document.querySelectorAll("main pre").forEach(pre => {
    const codeBlock = pre.closest(".code-copy-outer-scaffold") || pre.closest(".sourceCode") || pre;
    if (codeBlock.querySelector(".code-copy-button, [data-copy-code]")) return;
    const code = pre.querySelector("code");
    if (!code) return;
    const button = document.createElement("button");
    button.type = "button";
    button.className = "lesson-copy";
    button.dataset.copyCode = "";
    button.textContent = "Copia";
    button.setAttribute("aria-label", "Copia il blocco di codice");
    button.addEventListener("click", async () => {
      const text = code.innerText || code.textContent;
      try {
        if (navigator.clipboard && window.isSecureContext) {
          await navigator.clipboard.writeText(text);
        } else {
          const field = document.createElement("textarea");
          field.value = text;
          field.style.position = "fixed";
          field.style.opacity = "0";
          document.body.append(field);
          field.select();
          const success = document.execCommand("copy");
          field.remove();
          if (!success) throw new Error("copy unavailable");
        }
        button.textContent = "Copiato";
      } catch (_) {
        button.textContent = "Seleziona e copia";
      }
      window.setTimeout(() => { button.textContent = "Copia"; }, 1800);
    });
    pre.append(button);
  });

  document.querySelectorAll("main table").forEach(table => {
    if (table.parentElement.classList.contains("table-scroll")) return;
    const wrapper = document.createElement("div");
    wrapper.className = "table-scroll";
    wrapper.tabIndex = 0;
    wrapper.setAttribute("role", "region");
    wrapper.setAttribute("aria-label", table.querySelector("caption")?.textContent || "Tabella, scorrevole se necessario");
    table.before(wrapper);
    wrapper.append(table);
  });

  const dialog = document.createElement("dialog");
  dialog.className = "figure-dialog";
  dialog.setAttribute("aria-label", "Figura ingrandita");
  const close = document.createElement("button");
  close.type = "button";
  close.textContent = "Chiudi figura";
  const image = document.createElement("img");
  const caption = document.createElement("p");
  dialog.append(close, image, caption);
  document.body.append(dialog);
  close.addEventListener("click", () => dialog.close());
  dialog.addEventListener("click", event => {
    if (event.target === dialog) {
      const rect = dialog.getBoundingClientRect();
      if (event.clientX < rect.left || event.clientX > rect.right || event.clientY < rect.top || event.clientY > rect.bottom)
        dialog.close();
    }
  });
  document.querySelectorAll("main figure").forEach(figure => {
    const sources = [...figure.querySelectorAll("img")];
    sources.forEach((source, index) => {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "figure-enlarge";
    button.textContent = sources.length > 1 ? "Ingrandisci immagine " + (index + 1) : "Ingrandisci figura";
    button.setAttribute("aria-label", "Ingrandisci: " + source.alt);
    button.addEventListener("click", () => {
      image.src = source.currentSrc || source.src;
      image.alt = source.alt;
      caption.textContent = figure.querySelector("figcaption")?.textContent || source.alt;
      if (typeof dialog.showModal === "function") dialog.showModal();
      else window.open(image.src, "_blank", "noopener");
    });
    figure.append(button);
    });
  });

  let printState = [];
  window.addEventListener("beforeprint", () => {
    printState = [...document.querySelectorAll("main details")].map(node => [node, node.open]);
    printState.forEach(([node]) => { node.open = true; });
  });
  window.addEventListener("afterprint", () => {
    printState.forEach(([node, open]) => { node.open = open; });
    printState = [];
  });
});
