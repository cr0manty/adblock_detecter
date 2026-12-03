import 'dart:async';
import 'dart:html';
import 'dart:js' as js;

import 'package:http/http.dart' as http;

class Helper {
  /// Create a DOM element that should be seen as an ad by adblockers
  /// return [Element]
  Element createBaitElement() {
    final bait = document.createElement('div');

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

  /// Check if a DOM element seems to be blocked by an adblocker or not
  bool doesElementIsBlocked(Element? element) {
    if (element?.offsetParent == null ||
        element?.offsetHeight == 0 ||
        element?.offsetLeft == 0 ||
        element?.offsetTop == 0 ||
        element?.offsetWidth == 0 ||
        element?.clientHeight == 0 ||
        element?.clientWidth == 0) {
      return true;
    } else if (element != null) {
      final elemCS = element.getComputedStyle();
      if (elemCS.getPropertyValue('display') == 'none' ||
          elemCS.getPropertyValue('visibility') == 'hidden') {
        return true;
      }
    }

    return false;
  }

  /// Check if Brave is the current browser
  bool isBraveBrowser() {
    // TODO: add cheking for brave browser
    final agent = window.navigator.userAgent.toLowerCase();
    final chrom = RegExp('chrome|crios');
    final edge = RegExp('edge|opr');

    final isChrome = chrom.hasMatch(agent) && !edge.hasMatch(agent);
    final isBrave = isChrome && (window.navigator.mimeTypes?.isEmpty ?? true);
    return isBrave;
  }

  /// Check if Opera is the current browser
  bool isOperaBrowser() {
    final regExp = RegExp('Opera|OPR');
    final isMatching = regExp.hasMatch(window.navigator.userAgent);

    return isMatching;
  }

  /// Create and execute an HTTP request that should be blocked by an adblocker
  Future<http.Response> createBaitRequest() {
    final url = Uri.parse(
      'https://raw.githubusercontent.com/wmcmurray/just-detect-adblock/master/baits/pagead2.googlesyndication.com',
    );

    /// NOTE : it will generate traffic only when brave shields are off tho,
    /// because the request is not actually sent when the url is being blocked
    return http.get(url);
  }

  /// NOTE : brave seems to let blocked requests return
  /// a valid HTTP status code,
  /// but the content returned is empty, so we check if
  /// we see the content that we know is in our bait file
  Future<bool> doesBaitRequestIsBlockedByBrave() async {
    final response = await createBaitRequest();

    final regExp = RegExp(r'^thistextshouldbethere(\n|)$');
    final isMatching = regExp.hasMatch(response.body);

    return response.statusCode == 200 && !isMatching;
  }

  /// NOTE : opera seems to set the HTTP status code to 0
  /// and empty content, so we check if we see the content
  /// that we know is in our bait file
  Future<bool> doesBaitRequestIsBlockedByOpera() async {
    final response = await createBaitRequest();

    final regExp = RegExp(r'^thistextshouldbethere(\n|)$');
    final isMatching = regExp.hasMatch(response.body);

    return response.statusCode == 0 && !isMatching;
  }

  bool uBlockOriginDetection() {
    // Define a JavaScript function `uBlockActive` in the global context
    js.context['uBlockActive'] = () {
      // Attempt to retrieve the `adsbygoogle` object from the
      // global JavaScript context
      final adsbygoogle = js.context['adsbygoogle'];

      // Check if the `adsbygoogle` object exists and has a `push`
      // method with non-empty content
      if (adsbygoogle != null &&
          adsbygoogle.callMethod('push', []).length > 0) {
        // If ads are present, uBlock Origin is not active
        return false;
      }
      // If no ads are detected, assume uBlock Origin is active
      return true;
    };

    // Call the `uBlockActive` JavaScript function and return its result
    return js.context.callMethod('uBlockActive');
  }

  Element createIdBaitElement() {
    final bait = document.createElement('div');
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
    final bait = document.createElement('div');
    bait.setAttribute('class', 'adsbox ad-slot');
    bait.setAttribute(
      'style',
      'position: absolute !important; left: -10000px !important;',
    );
    bait.text = '\u00a0';
    document.body?.append(bait);
    final hidden = bait.offsetHeight == 0 || bait.offsetParent == null;
    bait.remove();
    return hidden;
  }

  bool hasKnownAdblockGlobals() {
    const globals = ['canRunAds', 'adblockDetected'];
    for (final name in globals) {
      if (js.context[name] == false) {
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
    final script = ScriptElement()
      ..async = true
      ..src = 'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js'
          '?adblock_check=${DateTime.now().millisecondsSinceEpoch}';

    void finish(bool blocked) {
      if (!completer.isCompleted) {
        completer.complete(blocked);
      }
      script.remove();
    }

    script.onLoad.first.then((_) => finish(false));
    script.onError.first.then((_) => finish(true));
    Timer(timeout, () => finish(false));
    document.head?.append(script);
    return completer.future;
  }

  Future<bool> doesBaitImageGetBlocked({
    Duration timeout = const Duration(seconds: 3),
  }) {
    final completer = Completer<bool>();
    final image = ImageElement()
      ..src = 'https://googleads.g.doubleclick.net/pagead/images/ad.gif'
          '?adblock_check=${DateTime.now().millisecondsSinceEpoch}';

    void finish(bool blocked) {
      if (!completer.isCompleted) {
        completer.complete(blocked);
      }
    }

    image.onLoad.first.then((_) => finish(false));
    image.onError.first.then((_) => finish(true));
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
        await HttpRequest.request(url, method: 'HEAD').timeout(timeout);
      } on TimeoutException {
        continue;
      } catch (_) {
        return true;
      }
    }
    return false;
  }
}
