// coinbase.com: the promotion cards on the home and asset pages (USDC
// rewards, lending, staking, loans), each hidden with the card around it.
(function () {
  var titles = [
    '[data-testid="hold-cash-earn-crypto-rewards-banner-title"]',
    '[data-testid^="nudge-card-title"]',
    '[data-testid="staking-home-content-card-title"]',
    '[data-testid$="-upsell-title"]'
  ].join(', ');

  // the card, else the row holding the title with its picture, else with
  // its button
  var near = function (t, sel) {
    for (var up = t, n = 0; up.parentElement && n < 4; up = up.parentElement, n++)
      if (up.querySelector(sel)) return up;
    return null;
  };
  var cardOf = function (t) {
    return wignixCard(t) || near(t, 'img') || near(t, 'button') || t;
  };

  var scan = function (root) {
    if (!root.querySelectorAll) return;
    var found = root.querySelectorAll(titles);
    for (var i = 0; i < found.length; i++) wignixHide(cardOf(found[i]));
    if (root.matches(titles)) wignixHide(cardOf(root));
  };
  wignixWatch(scan);
})();
