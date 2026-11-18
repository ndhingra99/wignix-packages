// Sign in with Google, Apple or Facebook on every site, by visible text:
// "Sign in with Google", "Continue with Apple", "Log in with Facebook" and
// the like. Elements with these labels in aria-label are hidden by
// global.css.
(function () {
  var label = /^\s*(?:(?:sign|log)\s*(?:in|up|on)|continue|login)\s+(?:with|using|via)\s+(?:google|apple|facebook)\s*$/i;
  var clickable = 'button, a, [role="button"], [role="link"], input[type="button"], input[type="submit"]';

  var scan = function (root) {
    var list = root.matches && root.matches(clickable) ? [root] : [];
    var found = root.querySelectorAll ? root.querySelectorAll(clickable) : [];
    for (var i = 0; i < found.length; i++) list.push(found[i]);
    // text changed inside a button: check the button around it
    var around = root.closest && root.closest(clickable);
    if (around) list.push(around);
    for (var k = 0; k < list.length; k++) {
      var el = list[k];
      var text = el.value !== undefined && el.tagName === 'INPUT' ? el.value : el.textContent;
      if (text && text.length < 80 && label.test(text)) wignixHide(el);
    }
  };
  wignixWatch(scan);
})();
