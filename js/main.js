// claushell landing: replays the example session and handles the copy buttons.
// Without JavaScript the page shows the full session as static text.
(function () {
  'use strict';

  var CASES = [
    { cmd: 'pwd', kind: 'out', out: ['/home/me'] },
    { cmd: 'how do I see open ports', kind: 'ans', out: ['ss -tulnp'] },
    { cmd: 'htop', kind: 'ans', out: ['htop is not installed:  sudo dnf install htop'] },
    { cmd: 'gti status', kind: 'ans', out: ['Did you mean: git status'] }
  ];

  var screen = document.getElementById('screen');
  var tries = document.getElementById('tries');
  var still = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  var busy = false;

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
    btn.addEventListener('click', function () {
      var src = document.getElementById(btn.dataset.copy);
      if (!src) return;
      copyText(src.textContent.trim()).then(function () {
        btn.textContent = 'Copied';
      }, function () {
        btn.textContent = 'Select it';
        var range = document.createRange();
        range.selectNodeContents(src);
        var sel = window.getSelection();
        sel.removeAllRanges();
        sel.addRange(range);
      });
      setTimeout(function () { btn.textContent = 'Copy'; }, 1800);
    });
  });
})();
