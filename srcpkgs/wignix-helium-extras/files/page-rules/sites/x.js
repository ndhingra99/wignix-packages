// x.com: no Grok, no recommendation modules in the timeline and no sports
// score modules.
(function () {
  var clickable = 'button, a, [role="button"], [role="link"]';
  var grok = 'svg[viewBox="0 0 33 32"]';
  var drawers = '[data-testid="GrokDrawerHeader"], [data-testid="chat-drawer-main"]';
  var recHeading = /^\s*(?:Who to follow|You might like)\s*$/;
  var league = /^\/i\/(?:nfl|nba|mlb|nhl|wnba|mls|ncaaf|ncaab|cfb|cbb|soccer|sports)(?:\/|$)/;
  var recCell = '[data-testid="UserCell"], a[href^="/i/connect_people"]';

  var each = function (root, sel, fn) {
    if (root.matches(sel)) fn(root);
    var found = root.querySelectorAll(sel);
    for (var i = 0; i < found.length; i++) fn(found[i]);
  };

  // a sidebar or timeline module: the nearest ancestor with a heading
  var moduleOf = function (el) {
    for (var up = el, n = 0; up && n < 8; up = up.parentElement, n++)
      if (up.querySelector('h2')) return wignixOnly(up, 3);
    return el;
  };

  // Timeline recommendation modules span several cells: the heading cell,
  // one cell per suggested account, "Show more" and an empty divider.
  var lists = new Set();
  var queued = false;
  var passLists = function () {
    queued = false;
    var home = location.pathname === '/home';
    lists.forEach(function (list) {
      var inRec = false;
      for (var c = list.firstElementChild; c; c = c.nextElementSibling) {
        var h = c.querySelector('h2');
        if (h && recHeading.test(h.textContent)) { wignixHide(c); inRec = true; continue; }
        if ((inRec || home) && c.querySelector(recCell)) { wignixHide(c); continue; }
        if (inRec && !c.textContent.trim()) wignixHide(c);
        inRec = false;
      }
    });
    lists.clear();
  };
  var noteCell = function (cell) {
    if (cell.parentElement) lists.add(cell.parentElement);
    if (!queued) { queued = true; queueMicrotask(passLists); }
  };

  var scan = function (root) {
    if (!root.querySelectorAll) return;
    each(root, grok, function (svg) { wignixHide(svg.closest(clickable)); });
    each(root, drawers, function (b) { wignixHide(wignixOnly(b, 2)); });
    each(root, 'a[href^="/i/"]', function (a) {
      if (league.test(a.getAttribute('href'))) wignixHide(moduleOf(a));
    });
    var cell = root.closest('[data-testid="cellInnerDiv"]');
    if (cell) noteCell(cell);
    each(root, '[data-testid="cellInnerDiv"]', noteCell);
  };
  wignixWatch(scan);
})();
