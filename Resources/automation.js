/* Q音增评助手 · 安卓平板版 - 页面内自动化脚本 v2.4（由软件注入到内置的网页版 QQ 音乐里执行）
   与宿主通信：Android 桥 window.__qyHost.post(JSON.stringify({qys: reqId, result: {...}}))
   v2.4：① 发送后要真的在评论区看到这条（或评论接口返回成功）才算成功，不再只看输入框清空
         ② 顺手记录评论相关请求的返回码，发不出去时把原因写进日志方便排查
         ③ 点发送没反应时会补一次鼠标事件点击 */
(function () {
  // 可被宿主定时「推进」的 sleep 队列：App 切到后台 / 锁屏时 WebView 的定时器会被降频，
  // 宿主每 150ms 调一次 window.__qyPump() 把到期的 Promise 正常唤醒（和鲨鱼助手同一个做法）
  /* ===== QQ 音乐网页签名函数（__sign_hash_20200305 / __getSecuritySign，来自 QQMusicApi sign.js）===== */
  var __qySign = (function () {
var O = function() {
  if ("undefined" != typeof self)
    return self;
  if ("undefined" != typeof window)
    return window;
  if ("undefined" != typeof global)
    return global;
  throw new Error("unable to locate global object")
}();
O.__sign_hash_20200305 = function(e) {
  function d(e, t) {
    var o = (65535 & e) + (65535 & t);
    return (e >> 16) + (t >> 16) + (o >> 16) << 16 | 65535 & o
  }
  function s(e, t, o, n, i, r) {
    return d((a = d(d(t, e), d(n, r))) << (s = i) | a >>> 32 - s, o);
    var a, s
  }
  function p(e, t, o, n, i, r, a) {
    return s(t & o | ~t & n, e, t, i, r, a)
  }
  function m(e, t, o, n, i, r, a) {
    return s(t & n | o & ~n, e, t, i, r, a)
  }
  function f(e, t, o, n, i, r, a) {
    return s(t ^ o ^ n, e, t, i, r, a)
  }
  function h(e, t, o, n, i, r, a) {
    return s(o ^ (t | ~n), e, t, i, r, a)
  }
  function t(e) {
    return function(e) {
      var t, o = "";
      for (t = 0; t < 32 * e.length; t += 8)
        o += String.fromCharCode(e[t >> 5] >>> t % 32 & 255);
      return o
    }(function(e, t) {
      e[t >> 5] |= 128 << t % 32,
        e[14 + (t + 64 >>> 9 << 4)] = t;
      var o, n, i, r, a, s = 1732584193, c = -271733879, l = -1732584194, u = 271733878;
      for (o = 0; o < e.length; o += 16)
        c = h(c = h(c = h(c = h(c = f(c = f(c = f(c = f(c = m(c = m(c = m(c = m(c = p(c = p(c = p(c = p(i = c, l = p(r = l, u = p(a = u, s = p(n = s, c, l, u, e[o], 7, -680876936), c, l, e[o + 1], 12, -389564586), s, c, e[o + 2], 17, 606105819), u, s, e[o + 3], 22, -1044525330), l = p(l, u = p(u, s = p(s, c, l, u, e[o + 4], 7, -176418897), c, l, e[o + 5], 12, 1200080426), s, c, e[o + 6], 17, -1473231341), u, s, e[o + 7], 22, -45705983), l = p(l, u = p(u, s = p(s, c, l, u, e[o + 8], 7, 1770035416), c, l, e[o + 9], 12, -1958414417), s, c, e[o + 10], 17, -42063), u, s, e[o + 11], 22, -1990404162), l = p(l, u = p(u, s = p(s, c, l, u, e[o + 12], 7, 1804603682), c, l, e[o + 13], 12, -40341101), s, c, e[o + 14], 17, -1502002290), u, s, e[o + 15], 22, 1236535329), l = m(l, u = m(u, s = m(s, c, l, u, e[o + 1], 5, -165796510), c, l, e[o + 6], 9, -1069501632), s, c, e[o + 11], 14, 643717713), u, s, e[o], 20, -373897302), l = m(l, u = m(u, s = m(s, c, l, u, e[o + 5], 5, -701558691), c, l, e[o + 10], 9, 38016083), s, c, e[o + 15], 14, -660478335), u, s, e[o + 4], 20, -405537848), l = m(l, u = m(u, s = m(s, c, l, u, e[o + 9], 5, 568446438), c, l, e[o + 14], 9, -1019803690), s, c, e[o + 3], 14, -187363961), u, s, e[o + 8], 20, 1163531501), l = m(l, u = m(u, s = m(s, c, l, u, e[o + 13], 5, -1444681467), c, l, e[o + 2], 9, -51403784), s, c, e[o + 7], 14, 1735328473), u, s, e[o + 12], 20, -1926607734), l = f(l, u = f(u, s = f(s, c, l, u, e[o + 5], 4, -378558), c, l, e[o + 8], 11, -2022574463), s, c, e[o + 11], 16, 1839030562), u, s, e[o + 14], 23, -35309556), l = f(l, u = f(u, s = f(s, c, l, u, e[o + 1], 4, -1530992060), c, l, e[o + 4], 11, 1272893353), s, c, e[o + 7], 16, -155497632), u, s, e[o + 10], 23, -1094730640), l = f(l, u = f(u, s = f(s, c, l, u, e[o + 13], 4, 681279174), c, l, e[o], 11, -358537222), s, c, e[o + 3], 16, -722521979), u, s, e[o + 6], 23, 76029189), l = f(l, u = f(u, s = f(s, c, l, u, e[o + 9], 4, -640364487), c, l, e[o + 12], 11, -421815835), s, c, e[o + 15], 16, 530742520), u, s, e[o + 2], 23, -995338651), l = h(l, u = h(u, s = h(s, c, l, u, e[o], 6, -198630844), c, l, e[o + 7], 10, 1126891415), s, c, e[o + 14], 15, -1416354905), u, s, e[o + 5], 21, -57434055), l = h(l, u = h(u, s = h(s, c, l, u, e[o + 12], 6, 1700485571), c, l, e[o + 3], 10, -1894986606), s, c, e[o + 10], 15, -1051523), u, s, e[o + 1], 21, -2054922799), l = h(l, u = h(u, s = h(s, c, l, u, e[o + 8], 6, 1873313359), c, l, e[o + 15], 10, -30611744), s, c, e[o + 6], 15, -1560198380), u, s, e[o + 13], 21, 1309151649), l = h(l, u = h(u, s = h(s, c, l, u, e[o + 4], 6, -145523070), c, l, e[o + 11], 10, -1120210379), s, c, e[o + 2], 15, 718787259), u, s, e[o + 9], 21, -343485551),
          s = d(s, n),
          c = d(c, i),
          l = d(l, r),
          u = d(u, a);
      return [s, c, l, u]
    }(function(e) {
      var t, o = [];
      for (o[(e.length >> 2) - 1] = void 0,
             t = 0; t < o.length; t += 1)
        o[t] = 0;
      for (t = 0; t < 8 * e.length; t += 8)
        o[t >> 5] |= (255 & e.charCodeAt(t / 8)) << t % 32;
      return o
    }(e), 8 * e.length))
  }
  function o(e) {
    return t(unescape(encodeURIComponent(e)))
  }
  return function(e) {
    var t, o, n = "0123456789abcdef", i = "";
    for (o = 0; o < e.length; o += 1)
      t = e.charCodeAt(o),
        i += n.charAt(t >>> 4 & 15) + n.charAt(15 & t);
    return i
  }(o(e))
}
  ,
  function s(c, l, u, d, p) {
    p = p || [[this], [{}]];
    for (var t = [], o = null, e = [function() {
      return !0
    }
      , function() {}
      , function() {
        p.length = u[l++]
      }
      , function() {
        p.push(u[l++])
      }
      , function() {
        p.pop()
      }
      , function() {
        var e = u[l++]
          , t = p[p.length - 2 - e];
        p[p.length - 2 - e] = p.pop(),
          p.push(t)
      }
      , function() {
        p.push(p[p.length - 1])
      }
      , function() {
        p.push([p.pop(), p.pop()].reverse())
      }
      , function() {
        p.push([d, p.pop()])
      }
      , function() {
        p.push([p.pop()])
      }
      , function() {
        var e = p.pop();
        p.push(e[0][e[1]])
      }
      , function() {
        p.push(p[p.pop()[0]][0])
      }
      , function() {
        var e = p[p.length - 2];
        e[0][e[1]] = p[p.length - 1]
      }
      , function() {
        p[p[p.length - 2][0]][0] = p[p.length - 1]
      }
      , function() {
        var e = p.pop()
          , t = p.pop();
        p.push([t[0][t[1]], e])
      }
      , function() {
        var e = p.pop();
        p.push([p[p.pop()][0], e])
      }
      , function() {
        var e = p.pop();
        p.push(delete e[0][e[1]])
      }
      , function() {
        var e = [];
        for (var t in p.pop())
          e.push(t);
        p.push(e)
      }
      , function() {
        p[p.length - 1].length ? p.push(p[p.length - 1].shift(), !0) : p.push(void 0, !1)
      }
      , function() {
        var e = p[p.length - 2]
          , t = Object.getOwnPropertyDescriptor(e[0], e[1]) || {
          configurable: !0,
          enumerable: !0
        };
        t.get = p[p.length - 1],
          Object.defineProperty(e[0], e[1], t)
      }
      , function() {
        var e = p[p.length - 2]
          , t = Object.getOwnPropertyDescriptor(e[0], e[1]) || {
          configurable: !0,
          enumerable: !0
        };
        t.set = p[p.length - 1],
          Object.defineProperty(e[0], e[1], t)
      }
      , function() {
        l = u[l++]
      }
      , function() {
        var e = u[l++];
        p[p.length - 1] && (l = e)
      }
      , function() {
        throw p[p.length - 1]
      }
      , function() {
        var e = u[l++]
          , t = e ? p.slice(-e) : [];
        p.length -= e,
          p.push(p.pop().apply(d, t))
      }
      , function() {
        var e = u[l++]
          , t = e ? p.slice(-e) : [];
        p.length -= e;
        var o = p.pop();
        p.push(o[0][o[1]].apply(o[0], t))
      }
      , function() {
        var e = u[l++]
          , t = e ? p.slice(-e) : [];
        p.length -= e,
          t.unshift(null),
          p.push(new (Function.prototype.bind.apply(p.pop(), t)))
      }
      , function() {
        var e = u[l++]
          , t = e ? p.slice(-e) : [];
        p.length -= e,
          t.unshift(null);
        var o = p.pop();
        p.push(new (Function.prototype.bind.apply(o[0][o[1]], t)))
      }
      , function() {
        p.push(!p.pop())
      }
      , function() {
        p.push(~p.pop())
      }
      , function() {
        p.push(typeof p.pop())
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] == p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] === p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] > p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] >= p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] << p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] >> p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] >>> p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] + p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] - p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] * p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] / p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] % p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] | p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] & p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] ^ p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2]in p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2]instanceof p.pop()
      }
      , function() {
        p[p[p.length - 1][0]] = void 0 === p[p[p.length - 1][0]] ? [] : p[p[p.length - 1][0]]
      }
      , function() {
        for (var n = u[l++], i = [], e = u[l++], t = u[l++], r = [], o = 0; o < e; o++)
          i[u[l++]] = p[u[l++]];
        for (var a = 0; a < t; a++)
          r[a] = u[l++];
        p.push(function e() {
          var t = i.slice(0);
          t[0] = [this],
            t[1] = [arguments],
            t[2] = [e];
          for (var o = 0; o < r.length && o < arguments.length; o++)
            0 < r[o] && (t[r[o]] = [arguments[o]]);
          return s(c, n, u, d, t)
        })
      }
      , function() {
        t.push([u[l++], p.length, u[l++]])
      }
      , function() {
        t.pop()
      }
      , function() {
        return !!o
      }
      , function() {
        o = null
      }
      , function() {
        p[p.length - 1] += String.fromCharCode(u[l++])
      }
      , function() {
        p.push("")
      }
      , function() {
        p.push(void 0)
      }
      , function() {
        p.push(null)
      }
      , function() {
        p.push(!0)
      }
      , function() {
        p.push(!1)
      }
      , function() {
        p.length -= u[l++]
      }
      , function() {
        p[p.length - 1] = u[l++]
      }
      , function() {
        var e = p.pop()
          , t = p[p.length - 1];
        t[0][t[1]] = p[e[0]][0]
      }
      , function() {
        var e = p.pop()
          , t = p[p.length - 1];
        t[0][t[1]] = e[0][e[1]]
      }
      , function() {
        var e = p.pop()
          , t = p[p.length - 1];
        p[t[0]][0] = p[e[0]][0]
      }
      , function() {
        var e = p.pop()
          , t = p[p.length - 1];
        p[t[0]][0] = e[0][e[1]]
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] < p.pop()
      }
      , function() {
        p[p.length - 2] = p[p.length - 2] <= p.pop()
      }
    ]; ; )
      try {
        for (; !e[u[l++]](); )
          ;
        if (o)
          throw o;
        return p.pop()
      } catch (e) {
        var n = t.pop();
        if (void 0 === n)
          throw e;
        o = e,
          l = n[0],
          p.length = n[1],
        n[2] && (p[n[2]][0] = o)
      }
  }(120731, 0, [21, 34, 50, 100, 57, 50, 102, 50, 98, 99, 101, 52, 54, 97, 52, 99, 55, 56, 52, 49, 57, 54, 57, 49, 56, 98, 102, 100, 100, 48, 48, 55, 55, 102, 2, 10, 3, 2, 9, 48, 61, 3, 9, 48, 61, 4, 9, 48, 61, 5, 9, 48, 61, 6, 9, 48, 61, 7, 9, 48, 61, 8, 9, 48, 61, 9, 9, 48, 4, 21, 427, 54, 2, 15, 3, 2, 9, 48, 61, 3, 9, 48, 61, 4, 9, 48, 61, 5, 9, 48, 61, 6, 9, 48, 61, 7, 9, 48, 61, 8, 9, 48, 61, 9, 9, 48, 61, 10, 9, 48, 61, 11, 9, 48, 61, 12, 9, 48, 61, 13, 9, 48, 61, 14, 9, 48, 61, 10, 9, 55, 54, 97, 54, 98, 54, 99, 54, 100, 54, 101, 54, 102, 54, 103, 54, 104, 54, 105, 54, 106, 54, 107, 54, 108, 54, 109, 54, 110, 54, 111, 54, 112, 54, 113, 54, 114, 54, 115, 54, 116, 54, 117, 54, 118, 54, 119, 54, 120, 54, 121, 54, 122, 54, 48, 54, 49, 54, 50, 54, 51, 54, 52, 54, 53, 54, 54, 54, 55, 54, 56, 54, 57, 13, 4, 61, 11, 9, 55, 54, 77, 54, 97, 54, 116, 54, 104, 8, 55, 54, 102, 54, 108, 54, 111, 54, 111, 54, 114, 14, 55, 54, 77, 54, 97, 54, 116, 54, 104, 8, 55, 54, 114, 54, 97, 54, 110, 54, 100, 54, 111, 54, 109, 14, 25, 0, 3, 4, 9, 11, 3, 3, 9, 11, 39, 3, 1, 38, 40, 3, 3, 9, 11, 38, 25, 1, 13, 4, 61, 12, 9, 55, 13, 4, 61, 13, 9, 3, 0, 13, 4, 4, 3, 13, 9, 11, 3, 11, 9, 11, 66, 22, 306, 4, 21, 422, 24, 4, 3, 14, 9, 55, 54, 77, 54, 97, 54, 116, 54, 104, 8, 55, 54, 102, 54, 108, 54, 111, 54, 111, 54, 114, 14, 55, 54, 77, 54, 97, 54, 116, 54, 104, 8, 55, 54, 114, 54, 97, 54, 110, 54, 100, 54, 111, 54, 109, 14, 25, 0, 3, 10, 9, 55, 54, 108, 54, 101, 54, 110, 54, 103, 54, 116, 54, 104, 15, 10, 40, 25, 1, 13, 4, 61, 12, 9, 6, 11, 3, 10, 9, 3, 14, 9, 11, 15, 10, 38, 13, 4, 61, 13, 9, 6, 11, 6, 5, 1, 5, 0, 3, 1, 38, 13, 4, 61, 0, 5, 0, 43, 4, 21, 291, 61, 3, 12, 9, 11, 0, 3, 9, 9, 49, 72, 0, 2, 3, 4, 13, 4, 61, 8, 9, 21, 721, 3, 2, 8, 3, 2, 9, 48, 61, 3, 9, 48, 61, 4, 9, 48, 61, 5, 9, 48, 61, 6, 9, 48, 61, 7, 9, 48, 4, 55, 54, 115, 54, 101, 54, 108, 54, 102, 8, 10, 30, 55, 54, 117, 54, 110, 54, 100, 54, 101, 54, 102, 54, 105, 54, 110, 54, 101, 54, 100, 32, 28, 22, 510, 4, 21, 523, 22, 4, 55, 54, 115, 54, 101, 54, 108, 54, 102, 8, 10, 0, 55, 54, 119, 54, 105, 54, 110, 54, 100, 54, 111, 54, 119, 8, 10, 30, 55, 54, 117, 54, 110, 54, 100, 54, 101, 54, 102, 54, 105, 54, 110, 54, 101, 54, 100, 32, 28, 22, 566, 4, 21, 583, 3, 4, 55, 54, 119, 54, 105, 54, 110, 54, 100, 54, 111, 54, 119, 8, 10, 0, 55, 54, 103, 54, 108, 54, 111, 54, 98, 54, 97, 54, 108, 8, 10, 30, 55, 54, 117, 54, 110, 54, 100, 54, 101, 54, 102, 54, 105, 54, 110, 54, 101, 54, 100, 32, 28, 22, 626, 4, 21, 643, 25, 4, 55, 54, 103, 54, 108, 54, 111, 54, 98, 54, 97, 54, 108, 8, 10, 0, 55, 54, 69, 54, 114, 54, 114, 54, 111, 54, 114, 8, 55, 54, 117, 54, 110, 54, 97, 54, 98, 54, 108, 54, 101, 54, 32, 54, 116, 54, 111, 54, 32, 54, 108, 54, 111, 54, 99, 54, 97, 54, 116, 54, 101, 54, 32, 54, 103, 54, 108, 54, 111, 54, 98, 54, 97, 54, 108, 54, 32, 54, 111, 54, 98, 54, 106, 54, 101, 54, 99, 54, 116, 27, 1, 23, 56, 0, 49, 444, 0, 0, 24, 0, 13, 4, 61, 8, 9, 55, 54, 95, 54, 95, 54, 103, 54, 101, 54, 116, 54, 83, 54, 101, 54, 99, 54, 117, 54, 114, 54, 105, 54, 116, 54, 121, 54, 83, 54, 105, 54, 103, 54, 110, 15, 21, 1126, 49, 2, 14, 3, 2, 9, 48, 61, 3, 9, 48, 61, 4, 9, 48, 61, 5, 9, 48, 61, 6, 9, 48, 61, 7, 9, 48, 61, 8, 9, 48, 61, 9, 9, 48, 61, 10, 9, 48, 61, 11, 9, 48, 61, 9, 9, 55, 54, 108, 54, 111, 54, 99, 54, 97, 54, 116, 54, 105, 54, 111, 54, 110, 8, 10, 30, 55, 54, 117, 54, 110, 54, 100, 54, 101, 54, 102, 54, 105, 54, 110, 54, 101, 54, 100, 32, 28, 22, 862, 21, 932, 21, 4, 55, 54, 108, 54, 111, 54, 99, 54, 97, 54, 116, 54, 105, 54, 111, 54, 110, 8, 55, 54, 104, 54, 111, 54, 115, 54, 116, 14, 55, 54, 105, 54, 110, 54, 100, 54, 101, 54, 120, 54, 79, 54, 102, 14, 55, 54, 121, 54, 46, 54, 113, 54, 113, 54, 46, 54, 99, 54, 111, 54, 109, 25, 1, 3, 0, 3, 1, 39, 32, 22, 963, 4, 55, 54, 67, 54, 74, 54, 66, 54, 80, 54, 65, 54, 67, 54, 114, 54, 82, 54, 117, 54, 78, 54, 121, 54, 55, 21, 974, 50, 4, 3, 12, 9, 11, 3, 8, 3, 10, 24, 2, 13, 4, 61, 10, 9, 3, 13, 9, 55, 54, 95, 54, 95, 54, 115, 54, 105, 54, 103, 54, 110, 54, 95, 54, 104, 54, 97, 54, 115, 54, 104, 54, 95, 54, 50, 54, 48, 54, 50, 54, 48, 54, 48, 54, 51, 54, 48, 54, 53, 15, 10, 22, 1030, 21, 1087, 22, 4, 3, 13, 9, 55, 54, 95, 54, 95, 54, 115, 54, 105, 54, 103, 54, 110, 54, 95, 54, 104, 54, 97, 54, 115, 54, 104, 54, 95, 54, 50, 54, 48, 54, 50, 54, 48, 54, 48, 54, 51, 54, 48, 54, 53, 15, 3, 9, 9, 11, 3, 3, 9, 11, 38, 25, 1, 13, 4, 61, 11, 9, 3, 12, 9, 11, 3, 10, 3, 53, 3, 37, 39, 24, 2, 13, 4, 4, 55, 54, 122, 54, 122, 54, 97, 3, 11, 9, 11, 38, 3, 10, 9, 11, 38, 0, 49, 771, 2, 1, 12, 9, 13, 8, 3, 12, 4, 4, 56, 0], O);
    var gs = O.__getSecuritySign;
    return function (obj) { return gs(typeof obj === 'object' ? JSON.stringify(obj) : String(obj)); };
  })();

  window.__qySleepQ = window.__qySleepQ || [];
  window.__qyPump = window.__qyPump || function () {
    var q = window.__qySleepQ, now = Date.now();
    for (var i = q.length - 1; i >= 0; i--) {
      var o = q[i];
      if (!o.done && o.at <= now) {
        o.done = true;
        q.splice(i, 1);
        try { o.r(); } catch (e) {}
      }
    }
  };

  /* ---------------- 网络嗅探（只记录评论 / musicu 相关的请求，滚动保留最近 30 条） ---------------- */
  (function installNet() {
    try {
      var net = window.__qyNet;
      if (!net || net.v !== 2) net = window.__qyNet = { v: 2, log: (net && net.log) || [] };
      var log = net.log;
      function push(rec) { log.push(rec); if (log.length > 30) log.shift(); }
      function relevant(url, body) {
        var u = String(url || '').toLowerCase();
        if (u.indexOf('comment') >= 0) return true;
        if (u.indexOf('musicu') >= 0 || u.indexOf('fcg') >= 0) {
          if (String(body || '').indexOf('omment') >= 0) return true;
        }
        return false;
      }
      if (!XMLHttpRequest.prototype.__qyHooked) {
        var XO = XMLHttpRequest.prototype.open, XS = XMLHttpRequest.prototype.send;
        XMLHttpRequest.prototype.open = function (m, u) {
          try { this.__qyUrl = String(u); } catch (e) {}
          return XO.apply(this, arguments);
        };
        XMLHttpRequest.prototype.send = function (body) {
          try {
            var xhr = this, b = (typeof body === 'string') ? body : '';
            if (relevant(xhr.__qyUrl, b)) {
              var t0 = Date.now();
              xhr.addEventListener('loadend', function () {
                try {
                  var resp = '';
                  try { resp = String(xhr.responseText || ''); } catch (e) { resp = ''; }
                  push({ t: t0, kind: 'xhr', url: String(xhr.__qyUrl || '').slice(0, 160), body: b.slice(0, 220), status: xhr.status, resp: resp.slice(0, 800) });
                } catch (e) {}
              });
            }
          } catch (e) {}
          return XS.apply(this, arguments);
        };
        XMLHttpRequest.prototype.__qyHooked = true;
      }
      if (window.fetch && !window.fetch.__qyHooked) {
        var OF = window.fetch;
        var nf = function (input, init) {
          try {
            var u = (typeof input === 'string') ? input : ((input && input.url) || '');
            var b = (init && typeof init.body === 'string') ? init.body : '';
            if (relevant(u, b)) {
              var t0 = Date.now();
              var pr = OF.apply(window, arguments);
              try {
                pr.then(function (res) {
                  try {
                    res.clone().text().then(function (txt) {
                      push({ t: t0, kind: 'fetch', url: String(u).slice(0, 160), body: b.slice(0, 220), status: res.status, resp: String(txt || '').slice(0, 800) });
                    }).catch(function () {});
                  } catch (e) {}
                }).catch(function () {});
              } catch (e) {}
              return pr;
            }
          } catch (e) {}
          return OF.apply(window, arguments);
        };
        nf.__qyHooked = true;
        window.fetch = nf;
      }
    } catch (e) {}
  })();

  /* ---------------- 评论里 @元宝：网页版发评论不带 @ 信息，这里给接口参数补上 AtList（App 里才会显示蓝色，元宝才会回复） ---------------- */
  (function installAtYuanbao() {
    try {
      if (window.__qyAtHook) return;
      var OJ = JSON.stringify;
      var NICK = '元宝';
      var ID = 'oiCPow4iNeCqov**';
      var f = function (v) {
        try {
          if (v && typeof v === 'object' && v.comm) {
            for (var k in v) {
              var r = v[k];
              if (r && typeof r === 'object' && r.module === 'music.globalComment.CommentWriteServer' && r.method === 'AddComment'
                  && r.param && typeof r.param.Content === 'string' && !r.param.AtList) {
                var idx = r.param.Content.indexOf('@' + NICK);
                if (idx >= 0) {
                  r.param.AtList = [{ T: 0, S: idx, E: idx + NICK.length, ID: ID }];
                }
              }
            }
          }
        } catch (e) {}
        return OJ.apply(JSON, arguments);
      };
      f.__qyAtHook = true;
      JSON.stringify = f;
      window.__qyAtHook = true;
    } catch (e) {}
  })();

  if (window.__qys && window.__qys.version === '2.6') return true;

  var sleep = function (ms) {
    return new Promise(function (r) {
      var q = window.__qySleepQ || (window.__qySleepQ = []);
      var o = { at: Date.now() + ms, r: r, done: false };
      q.push(o);
      setTimeout(function () {
        if (o.done) return;
        o.done = true;
        var k = q.indexOf(o);
        if (k >= 0) q.splice(k, 1);
        r();
      }, ms);
    });
  };
  var rnd = function (a, b) { return Math.floor(Math.random() * (b - a + 1)) + a; };

  function hostSend(reqId, res) {
    try {
      var s = JSON.stringify({ qys: reqId, result: res });
      if (window.__qyHost && window.__qyHost.post) { window.__qyHost.post(s); return; }
      if (window.chrome && window.chrome.webview) { window.chrome.webview.postMessage(s); }
    } catch (e) {}
  }

  function isVisible(el) {
    if (!el) return false;
    var r = el.getBoundingClientRect();
    if (r.width < 8 || r.height < 8) return false;
    var s = window.getComputedStyle(el);
    if (s.display === 'none' || s.visibility === 'hidden' || parseFloat(s.opacity || '1') === 0) return false;
    return true;
  }

  function getBox() { return document.querySelector('#comment_box'); }

  // 评论输入区（输入框 + 剩余字数 + 发表按钮 的那一块）
  function getInputBar() {
    var box = getBox();
    if (!box) return null;
    return box.querySelector('.comment__input') || box;
  }

  function getComposer() {
    var box = getBox();
    var t = box ? box.querySelector('.comment__textarea_input') : document.querySelector('.comment__textarea_input');
    return t || null;
  }

  // 输入框里实际写了什么（innerText 为空时再看 textContent；去掉零宽字符）
  function composerText() {
    var t = getComposer();
    if (!t) return '';
    var s = (t.innerText || '').replace(/\u200b/g, '').trim();
    if (!s) s = (t.textContent || '').replace(/\u200b/g, '').trim();
    return s;
  }

  function getPlaceholder() {
    var box = getBox();
    return box ? box.querySelector('.comment__textarea_default') : null;
  }

  function getSendBtn() {
    var box = getBox();
    if (!box) return null;
    var cands = [
      box.querySelector('a.comment__tool_btn'),
      box.querySelector('.comment__tool_btn'),
      box.querySelector('.comment__tool a')
    ];
    for (var i = 0; i < cands.length; i++) {
      if (cands[i] && isVisible(cands[i])) return cands[i];
    }
    var all = box.querySelectorAll('.comment__input a, .comment__input button, .comment__input div[class*="btn"]');
    for (var j = 0; j < all.length; j++) {
      var txt = (all[j].innerText || '').trim();
      if (isVisible(all[j]) && /发表评论|发送|评论/.test(txt)) return all[j];
    }
    return null;
  }

  function inputInView() {
    var bar = getInputBar();
    if (!bar) return true;
    var r = bar.getBoundingClientRect();
    var vh = window.innerHeight || 600;
    return r.top >= 8 && r.bottom <= vh - 8;
  }

  /* 确保评论输入区在视野内（页面懒加载会不断撑高，位置可能漂移，所以校验后重滚） */
  async function ensureInputVisible(tries) {
    var n = tries || 4;
    for (var i = 0; i < n; i++) {
      if (inputInView()) return true;
      var bar = getInputBar();
      if (!bar) return false;
      try { bar.scrollIntoView({ block: 'center', behavior: 'auto' }); } catch (e) {
        try { bar.scrollIntoView(); } catch (e2) {}
      }
      await sleep(260);
    }
    return inputInView();
  }

  /* 评论区里找自己刚发的那条（按去掉空白后的文字前 12 个字匹配） */
  function cleanKey(s) { return String(s || '').replace(/\s+/g, ''); }
  function findOwnComment(text) {
    var box = getBox();
    if (!box) return null;
    var key = cleanKey(text);
    if (!key) return null;
    var probe = key.slice(0, Math.min(12, key.length));
    var items = box.querySelectorAll('li, [class*="comment__item"], [class*="comment-item"], .comment__list > div');
    var best = null;
    for (var i = 0; i < items.length; i++) {
      var txt = '';
      var nodes = items[i].querySelectorAll('.comment__text, [class*="comment__text"], [class*="comment__con"]');
      for (var j = 0; j < nodes.length; j++) txt += (nodes[j].innerText || '');
      txt = cleanKey(txt);
      if (txt && txt.indexOf(probe) >= 0) {
        if (txt.indexOf(key) >= 0) return items[i];
        if (!best) best = items[i];
      }
    }
    return best;
  }

  async function showOwnComment(text) {
    var target = findOwnComment(text);
    for (var i = 0; i < 6 && !target; i++) {
      await sleep(400);
      target = findOwnComment(text);
    }
    if (!target) return false;
    for (var k = 0; k < 2; k++) {
      try { target.scrollIntoView({ block: 'center', behavior: 'auto' }); } catch (e) {}
      await sleep(k === 0 ? 500 : 150);
    }
    try {
      target.style.transition = 'background .5s';
      target.style.background = '#FFF6D6';
      target.style.borderRadius = '8px';
      setTimeout(function () { target.style.background = ''; }, 4500);
    } catch (e) {}
    return true;
  }

  /* 收集页面上弹出的提示层文字（toast / 弹窗 / 验证框等）
     注意：不要再用 layer / tips / message / notice 这类宽泛词——QQ 音乐页面里
     「播放器」(player 里含 layer)、「剩余300字」(字数提示) 之类都会被当成提示，
     曾被拼成「剩余269字 | 播放器 | 说话太快了…」并引发误判。*/
  function overlayTxt(el) {
    var txt = (el.innerText || '').trim();
    if (!txt || txt.length > 120) return '';
    if (/^剩余\s*\d+\s*字$/.test(txt)) return '';
    return txt;
  }
  function overlayEls() {
    var list = [];
    var els = document.querySelectorAll('body *');
    var re = /toast|cm-pop|qqmusic-pop|popup|modal|dialog|alert|verify|captcha|(^|[\s_-])pop([\s_-]|$)/i;
    for (var i = 0; i < els.length && list.length < 30; i++) {
      var el = els[i];
      if (el.children.length > 4) continue;
      var cls = '';
      try { cls = String(el.className && el.className.baseVal !== undefined ? el.className.baseVal : (el.className || '')); } catch (e) { cls = ''; }
      if (!re.test(cls + ' ' + (el.id || ''))) continue;
      if (!isVisible(el)) continue;
      if (!overlayTxt(el)) continue;
      if (list.indexOf(el) < 0) list.push(el);
    }
    return list;
  }
  function overlayText() {
    var els = overlayEls(), parts = [];
    for (var i = 0; i < els.length; i++) {
      var t = overlayTxt(els[i]);
      if (parts.indexOf(t) < 0) parts.push(t);
    }
    return parts.join(' | ').slice(0, 1200);
  }

  /* 频繁分两种：
     frequent = 真限制（频繁 / 上限 / 禁言）→ 按设置休息很久
     toofast  = QQ 音乐的短时提示（说话太快了，请休息一下～）→ 歇几十秒就能继续，不算封禁 */
  function classify(text) {
    if (!text) return '';
    if (/频繁|已达上限|发送上限|禁言|被限制|限制发言/.test(text)) return 'frequent';
    if (/太快|过快|休息一下|慢一点|冷静|歇一歇|稍后再/.test(text)) return 'toofast';
    if (/验证|captcha|滑块|人机|安全校验|拖动/.test(text)) return 'verify';
    if (/请先?登录|请先?登陆|登录后|扫码登录|登录查看|未登录/.test(text)) return 'login';
    return '';
  }

  function fireClick(el) {
    if (!el) return;
    try { el.click(); } catch (e) {
      try { el.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true, view: window })); } catch (e2) {}
    }
  }

  /* 补一次「像真人那样」的鼠标事件点击（有些按钮只监听 mousedown / pointerdown） */
  function clickByMouse(el) {
    if (!el) return;
    try {
      var r = el.getBoundingClientRect();
      var x = Math.round(r.left + r.width / 2), y = Math.round(r.top + r.height / 2);
      var names = ['pointerdown', 'mousedown', 'pointerup', 'mouseup', 'click'];
      for (var i = 0; i < names.length; i++) {
        var n = names[i];
        var ev;
        try {
          ev = (n.indexOf('pointer') === 0 && window.PointerEvent)
            ? new PointerEvent(n, { bubbles: true, cancelable: true, view: window, clientX: x, clientY: y, pointerType: 'touch' })
            : new MouseEvent(n, { bubbles: true, cancelable: true, view: window, clientX: x, clientY: y });
        } catch (e) {
          ev = document.createEvent('MouseEvents');
          ev.initEvent(n, true, true);
        }
        try { el.dispatchEvent(ev); } catch (e) {}
      }
    } catch (e) {}
  }

  async function typeInto(t, text, opts) {
    try { t.focus(); } catch (e) {}
    try { t.click(); } catch (e) {}
    await sleep(rnd(120, 240));
    t.innerText = '';
    try { t.dispatchEvent(new Event('input', { bubbles: true })); } catch (e) {}
    for (var ch of text) {
      t.innerText = (t.innerText || '') + ch;
      try { t.dispatchEvent(new Event('input', { bubbles: true })); } catch (e) {}
      await sleep(rnd(opts.typeMin || 15, opts.typeMax || 45));
    }
    // 逐字输入没有真正写进去时，退回到 execCommand 一次性插入
    var a = (t.innerText || '').replace(/\s+/g, '');
    var b = text.replace(/\s+/g, '');
    if (a !== b) {
      await insertByExec(t, text);
    }
  }

  async function insertByExec(t, text) {
    try {
      t.focus();
      var range = document.createRange();
      range.selectNodeContents(t);
      var sel = window.getSelection();
      sel.removeAllRanges();
      sel.addRange(range);
      document.execCommand('insertText', false, text);
      t.dispatchEvent(new Event('input', { bubbles: true }));
    } catch (e) {}
    await sleep(180);
  }

  /* ---------------- 网络记录解析 ---------------- */
  function netLen() { return (window.__qyNet && window.__qyNet.log) ? window.__qyNet.log.length : 0; }
  function netSince(before) {
    var log = (window.__qyNet && window.__qyNet.log) ? window.__qyNet.log : [];
    return log.slice(Math.max(0, before));
  }
  function parseVerdict(rec) {
    var t = String((rec && rec.resp) || '');
    var msg = '', code = null;
    try {
      var j = JSON.parse(t);
      var c1 = (typeof j.code === 'number') ? j.code : (typeof j.code === 'string' && /^-?\d+$/.test(j.code) ? parseInt(j.code, 10) : null);
      var c2 = (j.req && typeof j.req.code === 'number') ? j.req.code : null;
      var c3 = (j.errCode != null) ? Number(j.errCode) : null;
      code = (c2 != null ? c2 : (c1 != null ? c1 : c3));
      msg = String(j.msg || j.message || j.errMsg || (j.req && (j.req.msg || j.req.message)) || (j.data && (j.data.msg || j.data.errMsg)) || '');
      var data = (j.req && j.req.data) || j.data || null;
      if (data) {
        if (typeof data === 'object' && (data.commentid != null || data.commentId != null)) {
          return { verdict: 'ok', text: 'commentid=' + (data.commentid || data.commentId) };
        }
        if (data.comment && typeof data.comment === 'object' && (data.comment.commentid != null || data.comment.content)) {
          return { verdict: 'ok', text: 'comment' };
        }
      }
      if (code === 0) return { verdict: 'ok', text: 'code=0' };
      if (code != null) return { verdict: 'fail', text: 'code=' + code + (msg ? ' ' + msg.slice(0, 50) : '') };
      if (msg) return { verdict: 'fail', text: msg.slice(0, 60) };
    } catch (e) {}
    if (/commentid/i.test(t)) return { verdict: 'ok', text: 'commentid' };
    if (!t) return { verdict: '', text: '' };
    return { verdict: '', text: t.replace(/\s+/g, ' ').slice(0, 60) };
  }
  function netSummary(before) {
    var recs = netSince(before);
    if (!recs.length) return '';
    var out = [];
    for (var i = 0; i < recs.length && i < 3; i++) {
      var r = recs[i];
      var v = parseVerdict(r);
      var shortUrl = String(r.url || '').replace(/^https?:\/\/[^/]+/, '').slice(0, 46);
      out.push(shortUrl + ' → ' + (v.text || ('http ' + r.status)).slice(0, 60));
    }
    return out.join(' ; ');
  }
  function netLastVerdict(before) {
    var recs = netSince(before);
    for (var i = recs.length - 1; i >= 0; i--) {
      var v = parseVerdict(recs[i]);
      if (v.verdict) return v;
    }
    return null;
  }

  /* ---------------- 发一条评论 ---------------- */
  async function postInner(text, opts) {
    var started = Date.now();
    var box = getBox();
    var t = getComposer();
    if (!box || !t) return { ok: false, reason: 'no_box', detail: '页面还没有加载出评论区' };

    await ensureInputVisible(4);
    await sleep(rnd(250, 450));

    // 输入框默认是隐藏的，先点一下占位文字把编辑器激活；未登录会弹出登录框
    if (!isVisible(t)) {
      var ph = getPlaceholder() || box.querySelector('.comment__textarea_inner') || box;
      fireClick(ph);
      await sleep(rnd(400, 600));
    }
    t = getComposer();
    if (!t) return { ok: false, reason: 'no_composer', detail: '找不到评论输入框' };
    if (!isVisible(t)) {
      var ov0 = overlayText();
      if (classify(ov0) === 'login' || /QQ登录|微信登录|扫码登录/.test(ov0)) {
        return { ok: false, reason: 'login', detail: '需要登录：' + ov0.slice(0, 100) };
      }
      var ph2 = getPlaceholder();
      if (ph2) fireClick(ph2);
      await sleep(450);
      t = getComposer();
      if (!t || !isVisible(t)) {
        return { ok: false, reason: 'no_composer', detail: '评论输入框没有出现（可能未登录）' };
      }
    }

    // 写入文案：如果写不进去（页面失焦 / 编辑器被重渲染清空等），重新激活输入框再试
    await typeInto(t, text, opts);
    await sleep(rnd(250, 450));
    var typed = composerText();
    if (!typed) {
      for (var attempt = 0; attempt < 2 && !typed; attempt++) {
        await sleep(350);
        var t2 = getComposer();
        if (!t2 || !isVisible(t2)) {
          var ph3 = getPlaceholder();
          if (ph3) fireClick(ph3);
          await sleep(450);
          t2 = getComposer();
        }
        if (!t2 || !isVisible(t2)) continue;
        await typeInto(t2, text, opts);
        await sleep(rnd(250, 450));
        typed = composerText();
      }
    }
    if (!typed) {
      return { ok: false, reason: 'type_failed', detail: '重试 2 次后输入框仍为空（页面可能失焦或没加载完）' };
    }

    var btn = getSendBtn();
    if (!btn) return { ok: false, reason: 'no_btn', detail: '找不到“发表评论”按钮' };

    // 发送按钮被置灰（文案可能没同步进页面里）→ 用 execCommand 重新写入一次
    try {
      if (/dis|不能为空|disable/i.test(String(btn.className || '') + ' ' + String(btn.getAttribute('disabled') || ''))) {
        var tc = getComposer();
        if (tc) {
          tc.innerText = '';
          try { tc.dispatchEvent(new Event('input', { bubbles: true })); } catch (e) {}
          await sleep(120);
          await insertByExec(tc, text);
          await sleep(300);
          btn = getSendBtn() || btn;
        }
      }
    } catch (e) {}

    await ensureInputVisible(2);
    var netBefore = netLen();
    var ovBeforeEls = overlayEls();   // 点之前页面上已有的提示（旧 toast 不算数）
    var ovBeforeTexts = [];
    for (var bi = 0; bi < ovBeforeEls.length; bi++) {
      var bt = overlayTxt(ovBeforeEls[bi]);
      if (bt && ovBeforeTexts.indexOf(bt) < 0) ovBeforeTexts.push(bt);
    }
    var tClick = Date.now();
    fireClick(btn);

    var clicked2 = false;
    var found = false, cleared = false, cls = '', ovText = '';
    var deadline = tClick + 16000;
    while (Date.now() < deadline) {
      await sleep(350);
      var c = getComposer();
      var now = c ? ((c.innerText || c.textContent || '').replace(/\u200b/g, '')).trim() : '';
      if (!now) cleared = true;
      if (findOwnComment(text)) { found = true; break; }
      var curOv = overlayEls();
      var fresh = [];
      for (var pi = 0; pi < curOv.length; pi++) {
        var pt = overlayTxt(curOv[pi]);
        if (!pt) continue;
        // 新元素，或被复用的提示层里换了新文字，都算新提示
        if (ovBeforeEls.indexOf(curOv[pi]) < 0 || ovBeforeTexts.indexOf(pt) < 0) {
          if (fresh.indexOf(pt) < 0) fresh.push(pt);
        }
      }
      var ov = fresh.join(' | ');
      if (ov) {
        ovText = ov.slice(0, 200);
        cls = classify(ov);
        if (cls) break;
      }
      var since = Date.now() - tClick;
      var recs = netSince(netBefore);
      int: {
        // 3.5 秒了：既没发请求、输入框也没清空、也没提示 → 换鼠标事件再点一次
        if (!clicked2 && since > 3500 && !recs.length && !cleared && !cls) {
          clicked2 = true;
          clickByMouse(btn);
          tClick = Date.now();
          deadline = tClick + 16000;
          break int;
        }
      }
      if (recs.length) {
        var lv = parseVerdict(recs[recs.length - 1]);
        if (lv.verdict === 'fail') break;
        // 接口已返回成功：等列表刷新，最多再多等 4 秒
        if (lv.verdict === 'ok' && since > 4000) break;
      }
    }

    var ms = Date.now() - started;
    if (found) {
      await showOwnComment(text);
      return { ok: true, reason: 'ok', detail: '', verified: 'list', ms: ms };
    }
    var lastV = netLastVerdict(netBefore);
    if (lastV && lastV.verdict === 'ok') {
      return { ok: true, reason: 'ok', detail: '', verified: 'net:' + lastV.text, ms: ms };
    }
    if (cls === 'frequent' || cls === 'toofast' || cls === 'verify' || cls === 'login') {
      return { ok: false, reason: cls, detail: ovText.slice(0, 200), ms: ms };
    }
    if (lastV && lastV.verdict === 'fail') {
      return { ok: false, reason: classify(lastV.text) || 'net_fail', detail: ('评论接口返回：' + lastV.text).slice(0, 160), ms: ms };
    }
    var ns = netSummary(netBefore);
    var diag = (cleared ? '输入框已清空' : '输入框还在') + (clicked2 ? '；补点过一次' : '')
      + (ovText ? '；页面提示：' + ovText.slice(0, 50) : '；没有看到页面提示')
      + (ns ? '；接口：' + ns : '；没有抓到评论请求');
    return { ok: false, reason: 'not_found', detail: '发送后评论区里没出现这条（' + diag + '）'.slice(0, 200), ms: ms };
  }

  /* ---------------- 自动收藏 ---------------- */
  /* 歌曲详情页操作栏里的「收藏」按钮：<a class="mod_btn"><i class="mod_btn__icon_like"></i><span class="btn__txt">收藏</span></a>
     收藏后通常是文字变「已收藏」、图标 class 带 liked / like_on 之类，这里都兼容 */
  function findFavBtn() {
    var btns = document.querySelectorAll('a.mod_btn, .mod_btn, button.mod_btn');
    for (var i = 0; i < btns.length; i++) {
      var el = btns[i];
      var t = (el.innerText || '').replace(/\s+/g, '');
      if (/^(收藏|已收藏)$/.test(t)) return el;
    }
    var all = document.querySelectorAll('a, button, span, div');
    for (var j = 0; j < all.length && j < 5000; j++) {
      var e = all[j];
      if (e.children.length > 2) continue;
      var s = (e.innerText || '').trim();
      if (s !== '收藏' && s !== '已收藏') continue;
      var p = e.closest ? (e.closest('a.mod_btn') || e.closest('a,button')) : null;
      if (p) return p;
      return e;
    }
    return null;
  }

  function favLiked(el) {
    if (!el) return false;
    var txt = (el.innerText || '').replace(/\s+/g, '');
    if (txt.indexOf('已收藏') >= 0 || txt.indexOf('取消收藏') >= 0) return true;
    var cls = '';
    try {
      cls = String(el.className || '');
      var kids = el.querySelectorAll('i, span, [class*="icon"]');
      for (var i = 0; i < kids.length; i++) cls += ' ' + String(kids[i].className || '');
    } catch (e) {}
    if (/liked|--like\b|like[_-]?on|is[_-]?liked/i.test(cls)) return true;
    return false;
  }

  function favState() {
    var btn = findFavBtn();
    if (!btn) return 'nofav';
    return favLiked(btn) ? 'liked' : 'not';
  }

  function favClick() {
    var btn = findFavBtn();
    if (!btn) return 'nofav';
    if (favLiked(btn)) return 'liked';
    try { btn.scrollIntoView({ block: 'center' }); } catch (e) {}
    fireClick(btn);
    return 'clicked';
  }

  async function post(text, opts, reqId) {
    var res;
    try {
      res = await postInner(text, opts || {});
    } catch (e) {
      res = { ok: false, reason: 'exception', detail: String((e && e.message) || e) };
    }
    if (reqId) hostSend(reqId, res);
    return res;
  }


  /* ---------------- 登录自动续期：用当前 musickey 换一个新的（QQConnectLogin.LoginServer / QQLogin） ---------------- */
  function qyCookie(name) {
    try {
      var m = ('; ' + document.cookie).match(new RegExp('(?:; )' + name + '=([^;]*)'));
      return m ? decodeURIComponent(m[1]) : '';
    } catch (e) { return ''; }
  }
  function setQyCookie(name, val, maxAge) {
    try { document.cookie = name + '=' + val + '; domain=.qq.com; path=/; max-age=' + maxAge; } catch (e) {}
  }
  /* 续期成功时，把这些「登录命根子」cookie 的到期时间也一并延长（不然 qm_keyst 没过期、它们先过期 → 还是会掉登录） */
  var LOGIN_EXP_COOKIES = ['uin', 'tmeLoginType', 'euin', 'wxopenid', 'wxunionid', 'wxuin', 'wxrefresh_token', 'psrf_qqopenid', 'psrf_qqrefresh_token', 'psrf_qqunionid', 'music_ignore_pskey'];
  function extendLoginCookies(exp) {
    for (var i = 0; i < LOGIN_EXP_COOKIES.length; i++) {
      var n = LOGIN_EXP_COOKIES[i], v = qyCookie(n);
      if (v) setQyCookie(n, v, exp);
    }
  }
  /* 微信登录的号续期：① login_get_musickey.fcg 用 wxrefresh_token 换 wxaccess_token；② music.login.LoginServer.Login 换新 musickey */
  async function refreshLoginWx(key) {
    var wxopenid = qyCookie('wxopenid');
    var wxrefresh = qyCookie('wxrefresh_token');
    var wxuin = String(qyCookie('wxuin') || '').replace(/\D/g, '');
    if (!wxopenid || !wxrefresh) return { ok: false, detail: '微信登录信息不完整（缺 wxopenid / wxrefresh_token），请重新扫码' };
    var q = 'from=1&force_access=1&wxopenid=' + encodeURIComponent(wxopenid) + '&wxrefresh_token=' + encodeURIComponent(wxrefresh) + '&musickey=' + encodeURIComponent(key) + '&musicuin=' + encodeURIComponent(wxuin) + '&get_access_token=1&ct=1001&format=json&inCharset=utf-8&outCharset=utf-8';
    var j = null;
    try {
      var r = await fetch('https://c.y.qq.com/base/fcgi-bin/login_get_musickey.fcg?' + q, { credentials: 'include' });
      j = await r.json();
    } catch (e) { return { ok: false, detail: '微信续期请求失败：' + String((e && e.message) || e) }; }
    if (!j || j.code !== 0 || !j.wxaccess_token) return { ok: false, detail: '微信续期接口未通过（code=' + (j && j.code) + '），登录太久需重新扫码' };
    var at = j.wxaccess_token, rt = j.wxrefresh_token || wxrefresh;
    var body = { comm: { ct: 24, cv: 0, platform: 'yqq' }, req: { module: 'music.login.LoginServer', method: 'Login', param: { strAppid: 'wx48db31d50e334801', access_token: at, refresh_token: rt, openid: wxopenid, tmeLoginType: '1' } } };
    var j2 = null;
    try {
      var r2 = await fetch('https://u.y.qq.com/cgi-bin/musicu.fcg', { method: 'POST', credentials: 'include', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: JSON.stringify(body) });
      j2 = await r2.json();
    } catch (e) { return { ok: false, detail: '微信换 musickey 请求失败：' + String((e && e.message) || e) }; }
    var d2 = (j2 && j2.req && j2.req.data) || {};
    var nk = d2.musickey;
    if (!j2 || !j2.req || j2.req.code !== 0 || !nk) return { ok: false, detail: '微信换 musickey 未成功（code=' + (j2 && j2.req && j2.req.code) + '）' };
    var exp = Number(d2.keyExpiresIn) || 259200;
    if (exp < 86400) exp = 259200;
    setQyCookie('wxrefresh_token', rt, exp);
    setQyCookie('qm_keyst', nk, exp);
    setQyCookie('qqmusic_key', nk, exp);
    if (d2.musickeyCreateTime) setQyCookie('psrf_musickey_createtime', String(d2.musickeyCreateTime), exp);
    extendLoginCookies(exp);
    if (d2.openid) setQyCookie('wxopenid', String(d2.openid), exp);
    if (d2.unionid) setQyCookie('wxunionid', String(d2.unionid), exp);
    if (d2.access_token) setQyCookie('psrf_qqaccess_token', String(d2.access_token), exp);
    return { ok: true, expiresIn: exp };
  }
  async function refreshLogin() {
    try {
      var uin = String(qyCookie('uin') || '').replace(/\D/g, '');
      var key = qyCookie('qm_keyst') || qyCookie('qqmusic_key');
      if (!key) return { ok: false, detail: '没有登录 cookie' };
      if (!uin) {
        var wxLogin = qyCookie('tmeLoginType') === '1' || !!qyCookie('wxopenid');
        if (wxLogin) return await refreshLoginWx(key);
        return { ok: false, detail: '读不到 uin（musicid），无法续期' };
      }
      var data = { req1: { module: 'QQConnectLogin.LoginServer', method: 'QQLogin', param: { musicid: Number(uin), musickey: key } } };
      var sign = __qySign(data);
      var url = 'https://u6.y.qq.com/cgi-bin/musics.fcg?sign=' + sign + '&format=json&inCharset=utf8&outCharset=utf-8&data=' + encodeURIComponent(JSON.stringify(data));
      var j = null;
      try {
        var resp = await fetch(url, { credentials: 'include' });
        j = await resp.json();
      } catch (e) { return { ok: false, detail: '请求失败：' + String((e && e.message) || e) }; }
      var r1 = (j && j.req1) || {};
      var d = r1.data || {};
      if (r1.code !== 0 || !d.musickey) return { ok: false, detail: '接口返回 code=' + r1.code };
      var nk = String(d.musickey);
      var exp = Number(d.keyExpiresIn) || 259200;
      if (exp < 86400) exp = 259200;
      setQyCookie('qm_keyst', nk, exp);
      setQyCookie('qqmusic_key', nk, exp);
      if (d.musickeyCreateTime) setQyCookie('psrf_musickey_createtime', String(d.musickeyCreateTime), exp);
      if (d.access_token) setQyCookie('psrf_qqaccess_token', String(d.access_token), exp);
      if (d.expired_at) setQyCookie('psrf_access_token_expiresAt', String(d.expired_at), exp);
      if (d.openid) setQyCookie('psrf_qqopenid', String(d.openid), exp);
      if (d.unionid) setQyCookie('psrf_qqunionid', String(d.unionid), exp);
      if (d.refresh_token) setQyCookie('psrf_qqrefresh_token', String(d.refresh_token), exp);
      extendLoginCookies(exp);
      return { ok: true, expiresIn: exp };
    } catch (e) {
      return { ok: false, detail: String((e && e.message) || e) };
    }
  }
  /* 宿主调用：点一下就开始续期，结果写到 window.__qysRefresh（JSON 字符串），宿主轮询这个值 */
  function refreshLoginKick() {
    try { window.__qysRefresh = null; } catch (e) {}
    refreshLogin().then(function (r) {
      try { window.__qysRefresh = JSON.stringify(r || { ok: false }); } catch (e) {}
    }, function (e) {
      try { window.__qysRefresh = JSON.stringify({ ok: false, detail: String((e && e.message) || e) }); } catch (e2) {}
    });
    return true;
  }

  window.__qys = {
    version: '2.6',
    post: post,
    refreshLogin: refreshLogin,
    refreshKick: refreshLoginKick,
    favState: favState,
    favClick: favClick,
    info: function () {
      var t = getComposer();
      return JSON.stringify({
        url: location.href,
        hasBox: !!getBox(),
        hasComposer: !!t,
        composerVisible: isVisible(t),
        overlay: overlayText(),
        net: netSummary(0)
      });
    }
  };
  return true;
})();
