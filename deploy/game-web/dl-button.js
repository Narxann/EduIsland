// Web demo (Godot index.html) deer "Android апп татах" jijig tovch nemne.
// Export preset-iin html/head_include-ees achaalna. Togloom ehelsnees 12 sek-iin daraa
// jijig dugui bolj baruun dood buland vldene (togloomyn tovchnuudyg haahgvi).
(function () {
  function add() {
    var a = document.createElement('a');
    a.href = 'download.html';
    a.id = 'edu-dl';
    a.title = 'Android апп татах';
    a.innerHTML = '<span class="i">📱</span><span class="t">Android апп татах</span>';
    var s = document.createElement('style');
    s.textContent =
      '#edu-dl{position:fixed;right:14px;bottom:14px;z-index:10;display:flex;align-items:center;gap:8px;' +
      'padding:10px 16px;border-radius:999px;background:rgba(15,29,51,.82);color:#f6efe0;text-decoration:none;' +
      'font:800 15px system-ui,-apple-system,"Segoe UI",sans-serif;border:1px solid rgba(232,182,76,.6);' +
      'box-shadow:0 4px 14px rgba(0,0,0,.35);transition:all .35s}' +
      '#edu-dl:hover{background:#e8b64c;color:#1d2333}' +
      '#edu-dl.mini{padding:8px 10px;opacity:.75}#edu-dl.mini .t{display:none}#edu-dl.mini:hover{opacity:1}';
    document.head.appendChild(s);
    document.body.appendChild(a);
    setTimeout(function () { a.classList.add('mini'); }, 12000);
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', add);
  else add();
})();
