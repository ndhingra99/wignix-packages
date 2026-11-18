// x.com, in the page's own JavaScript: pictures, videos and GIFs in posts
// from X's media servers are never requested. The page's scripts cannot
// set them as an image or video source, and its requests for video
// segments fail. x.js hides the empty places they leave.
(function () {
  var blocked = /^https:\/\/(?:pbs\.twimg\.com\/(?:media|ext_tw_video_thumb|amplify_video_thumb|tweet_video_thumb)\/|video\.twimg\.com\/)/;
  var isBlocked = function (v) { return blocked.test(String(v).trim()); };

  var guard = function (proto, prop) {
    var d = Object.getOwnPropertyDescriptor(proto, prop);
    if (!d || !d.set) return;
    Object.defineProperty(proto, prop, {
      configurable: true, enumerable: d.enumerable, get: d.get,
      set: function (v) { if (!isBlocked(v)) d.set.call(this, v); }
    });
  };
  guard(HTMLImageElement.prototype, 'src');
  guard(HTMLImageElement.prototype, 'srcset');
  guard(HTMLMediaElement.prototype, 'src');
  guard(HTMLSourceElement.prototype, 'src');
  guard(HTMLSourceElement.prototype, 'srcset');
  guard(HTMLVideoElement.prototype, 'poster');

  var attrs = { src: 1, srcset: 1, poster: 1 };
  var setAttribute = Element.prototype.setAttribute;
  Element.prototype.setAttribute = function (name, value) {
    if (attrs[String(name).toLowerCase()] && isBlocked(value)) return;
    return setAttribute.call(this, name, value);
  };

  var fetch = window.fetch;
  window.fetch = function (input) {
    var url = input instanceof Request ? input.url : input;
    if (isBlocked(url)) return Promise.reject(new TypeError('Failed to fetch'));
    return fetch.apply(this, arguments);
  };
  var open = XMLHttpRequest.prototype.open;
  XMLHttpRequest.prototype.open = function (method, url) {
    if (isBlocked(url)) arguments[1] = 'data:,';
    return open.apply(this, arguments);
  };
})();
