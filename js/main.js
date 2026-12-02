// claushell landing: replays the example session and handles the copy buttons.
// Without JavaScript the page shows the full session as static text.
(function () {
  'use strict';

  var screen = document.getElementById('screen');
  var tries = document.getElementById('tries');
  var still = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  var busy = false;

  // The example session is written in the page (in its language): read the cases from it.
  var CASES = [];
  if (screen) {
    Array.prototype.forEach.call(screen.querySelectorAll('.l'), function (el) {
      if (el.querySelector('.ps')) {
        CASES.push({ cmd: el.textContent.replace(/^\s*\$\s*/, ''), kind: 'out', out: [] });
      } else if (CASES.length) {
        var c = CASES[CASES.length - 1];
        c.kind = el.classList.contains('ans') ? 'ans' : 'out';
        c.out.push(el.textContent);
      }
    });
  }

  function sleep(ms) {
    return new Promise(function (resolve) { setTimeout(resolve, still ? 0 : ms); });
  }

  function line(cls) {
    var el = document.createElement('div');
    el.className = 'l' + (cls ? ' ' + cls : '');
    screen.appendChild(el);
    return el;
  }

  function prompt() {
    var el = line();
    var ps = document.createElement('span');
    ps.className = 'ps';
    ps.textContent = '$';
    var text = document.createTextNode('');
    var caret = document.createElement('span');
    caret.className = 'caret';
    el.appendChild(ps);
    el.appendChild(text);
    el.appendChild(caret);
    return { el: el, text: text, caret: caret };
  }

  async function play(c) {
    var p = prompt();
    await sleep(350);
    for (var i = 0; i < c.cmd.length; i++) {
      p.text.data += c.cmd[i];
      await sleep(28 + Math.random() * 55);
    }
    await sleep(320);
    p.caret.remove();

    if (c.kind === 'ans') {
      // Claude takes a moment; a real command answers at once.
      var wait = line('wait');
      for (var d = 0; d < 3; d++) {
        wait.textContent += '.';
        await sleep(260);
      }
      wait.remove();
    }
    c.out.forEach(function (t) { line(c.kind).textContent = t; });
    await sleep(650);
  }

  function setBusy(state) {
    busy = state;
    Array.prototype.forEach.call(tries.querySelectorAll('button'), function (b) { b.disabled = state; });
  }

  async function run(list) {
    if (busy) return;
    setBusy(true);
    screen.textContent = '';
    for (var i = 0; i < list.length; i++) await play(list[i]);
    prompt(); // leave a live prompt at the end
    setBusy(false);
  }

  if (screen && tries) {
    CASES.forEach(function (c, i) {
      var b = document.createElement('button');
      b.type = 'button';
      b.dataset.case = i;
      b.textContent = c.cmd;
      tries.appendChild(b);
    });
    tries.hidden = false;
    tries.addEventListener('click', function (e) {
      var b = e.target.closest('button[data-case]');
      if (b) run([CASES[Number(b.dataset.case)]]);
    });
    // One orchestrated moment on load; with reduced motion the static session stays as is.
    if (!still) setTimeout(function () { run(CASES); }, 1300);
  }

  // Copy buttons
  function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) return navigator.clipboard.writeText(text);
    return new Promise(function (resolve, reject) {
      var ta = document.createElement('textarea');
      ta.value = text;
      ta.setAttribute('readonly', '');
      ta.style.position = 'fixed';
      ta.style.opacity = '0';
      document.body.appendChild(ta);
      ta.select();
      var ok = document.execCommand('copy');
      ta.remove();
      ok ? resolve() : reject(new Error('copy refused'));
    });
  }

  Array.prototype.forEach.call(document.querySelectorAll('.copy'), function (btn) {
    var label = btn.textContent;
    btn.addEventListener('click', function () {
      var src = document.getElementById(btn.dataset.copy);
      if (!src) return;
      copyText(src.textContent.trim()).then(function () {
        btn.textContent = btn.dataset.done || 'Copied';
      }, function () {
        btn.textContent = btn.dataset.fail || 'Select it';
        var range = document.createRange();
        range.selectNodeContents(src);
        var sel = window.getSelection();
        sel.removeAllRanges();
        sel.addRange(range);
      });
      setTimeout(function () { btn.textContent = label; }, 1800);
    });
  });
})();
