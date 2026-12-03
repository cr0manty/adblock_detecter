import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:http/http.dart' as http;
import 'package:web/web.dart';

class Helper {
  HTMLElement createBaitElement() {
    final bait = HTMLDivElement();

    bait.setAttribute(
      'class',
      'pub_300x250 pub_300x250m pub_728x90 text-ad textAd '
          'text_ad text_ads text-ads text-ad-links ad-text '
          'adSense adBlock adContent adBanner',
    );
    bait.setAttribute(
      'style',
      'width: 1px !important; height: 1px !important;'
          ' position: absolute !important; left: -10000px !important;'
          ' top: -1000px !important;',
    );

    return bait;
  }

  bool doesElementIsBlocked(HTMLElement? element) {
    if (element?.offsetParent == null ||
        element?.offsetHeight == 0 ||
        element?.offsetLeft == 0 ||
        element?.offsetTop == 0 ||
        element?.offsetWidth == 0 ||
        element?.clientHeight == 0 ||
        element?.clientWidth == 0) {
      return true;
    } else if (element != null) {
      final elemCS = window.getComputedStyle(element);
      if (elemCS.getPropertyValue('display') == 'none' ||
          elemCS.getPropertyValue('visibility') == 'hidden') {
        return true;
      }
    }

    return false;
  }

  bool isBraveBrowser() {
    final agent = window.navigator.userAgent.toLowerCase();
    final chrom = RegExp('chrome|crios');
    final edge = RegExp('edge|opr');

    final isChrome = chrom.hasMatch(agent) && !edge.hasMatch(agent);
    final isBrave = isChrome && (window.navigator.mimeTypes.length == 0);
    return isBrave;
  }

  bool isOperaBrowser() {
    final regExp = RegExp('Opera|OPR');
    final isMatching = regExp.hasMatch(window.navigator.userAgent);

    return isMatching;
  }

  Future<http.Response> createBaitRequest() {
    final url = Uri.parse(
      'https://raw.githubusercontent.com/wmcmurray/just-detect-adblock/master/baits/pagead2.googlesyndication.com',
    );
    return http.get(url);
  }

  Future<bool> doesBaitRequestIsBlockedByBrave() async {
    final response = await createBaitRequest();

    final regExp = RegExp(r'^thistextshouldbethere(\n|)$');
    final isMatching = regExp.hasMatch(response.body);

    return response.statusCode == 200 && !isMatching;
  }

  Future<bool> doesBaitRequestIsBlockedByOpera() async {
    final response = await createBaitRequest();

    final regExp = RegExp(r'^thistextshouldbethere(\n|)$');
    final isMatching = regExp.hasMatch(response.body);

    return response.statusCode == 0 && !isMatching;
  }

  bool uBlockOriginDetection() {
    final adsbygoogle = globalContext.getProperty<JSAny?>('adsbygoogle'.toJS);
    if (adsbygoogle.typeofEquals('object') && adsbygoogle != null) {
      final pushed = (adsbygoogle as JSObject).callMethod<JSAny?>(
        'push'.toJS,
        JSArray<JSAny?>(),
      );
      if (pushed.typeofEquals('object') && pushed != null) {
        final length = (pushed as JSObject).getProperty<JSAny?>('length'.toJS);
        if (length.typeofEquals('number') &&
            (length! as JSNumber).toDartDouble > 0) {
          return false;
        }
      }
    }
    return true;
  }

  HTMLElement createIdBaitElement() {
    final bait = HTMLDivElement();
    bait.id = 'ad-banner';
    bait.setAttribute(
      'class',
      'ad-placement ad-unit adsbox ad-banner advert advertisement '
          'banner_ad sponsored-ad google-ad',
    );
    bait.setAttribute(
      'style',
      'width: 10px !important; height: 10px !important;'
          ' position: absolute !important; left: -10000px !important;'
          ' top: -1000px !important;',
    );
    return bait;
  }

  bool doesIdBaitGetBlocked() {
    final bait = createIdBaitElement();
    document.body?.append(bait);
    final blocked = doesElementIsBlocked(bait);
    bait.remove();
    return blocked;
  }

  bool doesInjectedStyleHideBait() {
    final bait = HTMLDivElement();
    bait.setAttribute('class', 'adsbox ad-slot');
    bait.setAttribute(
      'style',
      'position: absolute !important; left: -10000px !important;',
    );
    bait.textContent = '\u00a0';
    document.body?.append(bait);
    final hidden = bait.offsetHeight == 0 || bait.offsetParent == null;
    bait.remove();
    return hidden;
  }

  bool hasKnownAdblockGlobals() {
    const globals = ['canRunAds', 'adblockDetected'];
    for (final name in globals) {
      final value = globalContext.getProperty<JSAny?>(name.toJS);
      if (value.typeofEquals('boolean') && !(value! as JSBoolean).toDart) {
        return true;
      }
    }
    return false;
  }

  bool hasAdblockInjectedElements() {
    const selectors = [
      '[id^="abp-"]',
      '[class*="adblock-overlay"]',
      'style[id^="ublock"]',
      'html[abp]',
      'iframe[src*="adblockplus"]',
    ];
    for (final selector in selectors) {
      if (document.querySelector(selector) != null) {
        return true;
      }
    }
    return false;
  }

  Future<bool> doesBaitScriptGetBlocked({
    Duration timeout = const Duration(seconds: 3),
  }) {
    final completer = Completer<bool>();
    final script = HTMLScriptElement()
      ..async = true
      ..src = 'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js'
          '?adblock_check=${DateTime.now().millisecondsSinceEpoch}';

    void finish(bool blocked) {
      if (!completer.isCompleted) {
        completer.complete(blocked);
      }
      script.remove();
    }

    script.addEventListener('load', ((Event _) => finish(false)).toJS);
    script.addEventListener('error', ((Event _) => finish(true)).toJS);
    Timer(timeout, () => finish(false));
    document.head?.append(script);
    return completer.future;
  }

  Future<bool> doesBaitImageGetBlocked({
    Duration timeout = const Duration(seconds: 3),
  }) {
    final completer = Completer<bool>();
    final image = HTMLImageElement()
      ..src = 'https://googleads.g.doubleclick.net/pagead/images/ad.gif'
          '?adblock_check=${DateTime.now().millisecondsSinceEpoch}';

    void finish(bool blocked) {
      if (!completer.isCompleted) {
        completer.complete(blocked);
      }
    }

    image.addEventListener('load', ((Event _) => finish(false)).toJS);
    image.addEventListener('error', ((Event _) => finish(true)).toJS);
    Timer(timeout, () => finish(false));
    return completer.future;
  }

  Future<bool> doesBaitFetchGetBlocked({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    const urls = [
      'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js',
      'https://www.googletagservices.com/tag/js/gpt.js',
      'https://static.ads-twitter.com/uwt.js',
    ];
    for (final url in urls) {
      try {
        await window
            .fetch(url.toJS, RequestInit(method: 'HEAD', mode: 'no-cors'))
            .toDart
            .timeout(timeout);
      } on TimeoutException {
        continue;
      } on Object {
        return true;
      }
    }
    return false;
  }
}
