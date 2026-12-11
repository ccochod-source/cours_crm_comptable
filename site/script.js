// Orion · navigation de la présentation.
// Clic, flèches, espace, Page suivante, glisser du doigt : diapo suivante. F : plein écran. Le numéro est dans l'URL (#5).
(function () {
  var stage = document.getElementById('stage');
  var view = document.getElementById('view');
  var slides = Array.prototype.slice.call(document.querySelectorAll('.slide'));
  var fill = document.getElementById('fill');
  var count = document.getElementById('count');
  var prevBtn = document.getElementById('prev');
  var nextBtn = document.getElementById('next');
  var hint = document.getElementById('hint');
  var W = 1600, H = 900, n = slides.length, cur = -1;
  var reduce = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  function pad(x) { return (x < 10 ? '0' : '') + x; }

  function fit() {
    var vw = view.clientWidth, vh = view.clientHeight;
    var s = Math.min((vw - 24) / W, (vh - 24) / H);
    if (s <= 0) s = 0.1;
    stage.style.transform = 'translate(' + (-W * s / 2) + 'px,' + (-H * s / 2) + 'px) scale(' + s + ')';
  }

  function countUp(el) {
    var target = parseInt(el.getAttribute('data-count'), 10);
    if (reduce || !target) return;
    var t0 = null;
    function step(t) {
      if (!t0) t0 = t;
      var p = Math.min((t - t0) / 1100, 1);
      el.textContent = Math.round(target * (1 - Math.pow(1 - p, 3)));
      if (p < 1) requestAnimationFrame(step);
    }
    el.textContent = '0';
    setTimeout(function () { requestAnimationFrame(step); }, 300);
  }

  function go(i) {
    i = Math.max(0, Math.min(n - 1, i));
    if (i === cur) return;
    slides.forEach(function (s, k) {
      s.classList.toggle('active', k === i);
      s.classList.toggle('before', k < i);
      s.setAttribute('aria-hidden', k === i ? 'false' : 'true');
    });
    cur = i;
    slides[i].querySelectorAll('[data-count]').forEach(countUp);
    fill.style.width = ((i + 1) / n * 100) + '%';
    count.textContent = pad(i + 1) + ' / ' + pad(n);
    prevBtn.disabled = i === 0;
    nextBtn.disabled = i === n - 1;
    document.title = 'Orion · ' + slides[i].getAttribute('data-title');
    if (location.hash !== '#' + (i + 1)) history.replaceState(null, '', '#' + (i + 1));
  }
  function next() { go(cur + 1); hideHint(); }
  function prev() { go(cur - 1); hideHint(); }
  function hideHint() { hint.classList.add('gone'); }

  function fromHash() {
    var k = parseInt((location.hash || '').replace('#', ''), 10);
    return k >= 1 && k <= n ? k - 1 : 0;
  }

  // Clic sur la diapo : à gauche du premier quart on recule, ailleurs on avance.
  view.addEventListener('click', function (e) {
    if (e.target.closest('a')) return;
    var r = view.getBoundingClientRect();
    if (e.clientX - r.left < r.width * 0.25) prev(); else next();
  });
  prevBtn.addEventListener('click', prev);
  nextBtn.addEventListener('click', next);
  document.getElementById('progress').addEventListener('click', function (e) {
    var r = this.getBoundingClientRect();
    go(Math.floor((e.clientX - r.left) / r.width * n)); hideHint();
  });
  document.getElementById('fs').addEventListener('click', toggleFs);

  function toggleFs() {
    var d = document, el = d.documentElement;
    if (!d.fullscreenElement && !d.webkitFullscreenElement) {
      (el.requestFullscreen || el.webkitRequestFullscreen || function () {}).call(el);
    } else {
      (d.exitFullscreen || d.webkitExitFullscreen || function () {}).call(d);
    }
  }

  document.addEventListener('keydown', function (e) {
    if (e.metaKey || e.ctrlKey || e.altKey) return;
    switch (e.key) {
      case 'ArrowRight': case 'ArrowDown': case 'PageDown': case ' ': case 'Enter':
        e.preventDefault(); next(); break;
      case 'ArrowLeft': case 'ArrowUp': case 'PageUp': case 'Backspace':
        e.preventDefault(); prev(); break;
      case 'Home': go(0); break;
      case 'End': go(n - 1); break;
      case 'f': case 'F': toggleFs(); break;
    }
  });

  // Glisser du doigt sur mobile
  var x0 = null, y0 = null;
  view.addEventListener('touchstart', function (e) { x0 = e.touches[0].clientX; y0 = e.touches[0].clientY; }, { passive: true });
  view.addEventListener('touchend', function (e) {
    if (x0 === null) return;
    var dx = e.changedTouches[0].clientX - x0, dy = e.changedTouches[0].clientY - y0;
    if (Math.abs(dx) > 40 && Math.abs(dx) > Math.abs(dy)) { e.preventDefault(); dx < 0 ? next() : prev(); }
    x0 = null;
  });

  window.addEventListener('resize', fit);
  window.addEventListener('hashchange', function () { go(fromHash()); });
  fit();
  go(fromHash());
  setTimeout(hideHint, 6000);
})();
