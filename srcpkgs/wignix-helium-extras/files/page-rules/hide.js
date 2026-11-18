// Shared by every page-rules script: marks elements hidden, and runs a
// matcher over the page now and over everything the page adds later.
// Marking rather than removing leaves the site's own scripts their nodes.
var wignixHide = function (el) {
  if (el && !el.hasAttribute('data-wignix-hidden'))
    el.setAttribute('data-wignix-hidden', '');
};

var wignixWatch = function (scan) {
  var pending = [];
  var queued = false;
  var flush = function () {
    queued = false;
    var roots = pending;
    pending = [];
    for (var i = 0; i < roots.length; i++)
      if (roots[i].isConnected) scan(roots[i]);
  };
  new MutationObserver(function (records) {
    for (var i = 0; i < records.length; i++) {
      var r = records[i];
      if (r.type === 'characterData') {
        if (r.target.parentElement) pending.push(r.target.parentElement);
        continue;
      }
      for (var j = 0; j < r.addedNodes.length; j++) {
        var n = r.addedNodes[j];
        if (n.nodeType === 1) pending.push(n);
        else if (n.nodeType === 3 && n.parentElement) pending.push(n.parentElement);
      }
    }
    if (pending.length && !queued) {
      queued = true;
      queueMicrotask(flush);
    }
  }).observe(document, { childList: true, subtree: true, characterData: true });
  if (document.documentElement) scan(document.documentElement);
};

// el, or the wrapper around it when el is its only child, up to `levels`
// wrappers and never past an element with an id (page-level containers).
var wignixOnly = function (el, levels) {
  for (var n = 0; n < (levels || 3); n++) {
    var p = el.parentElement;
    if (!p || p === document.body || p.id || p.childElementCount !== 1) break;
    el = p;
  }
  return el;
};

// The card around el: the nearest ancestor, no taller than 320px, that has
// a background, a border or rounded corners. null when there is none.
var wignixCard = function (el) {
  for (var up = el, n = 0; up && up !== document.body && n < 8; up = up.parentElement, n++) {
    if (up.getBoundingClientRect().height > 320) break;
    var cs = getComputedStyle(up);
    var bg = cs.backgroundColor;
    if (cs.borderTopLeftRadius !== '0px' || parseFloat(cs.borderTopWidth) > 0
        || (bg !== 'rgba(0, 0, 0, 0)' && bg !== 'transparent'))
      return wignixOnly(up, 2);
  }
  return null;
};
