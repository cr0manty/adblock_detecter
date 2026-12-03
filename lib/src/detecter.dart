import 'dart:async';

import 'package:adblock_detecter/src/helper.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:web/web.dart';

class AdBlockDetecter {
  final _helper = Helper();
  static void registerWith(Registrar registrar) {}

  Future<bool> get detectAnyAdblocker async {
    if (detectDomAdblocker) {
      return true;
    }
    if (await detectBraveShields) {
      return true;
    }

    if (await detectOperaAdblocker) {
      return true;
    }

    if (detectIdBait ||
        detectInjectedStyles ||
        detectKnownGlobals ||
        detectInjectedElements) {
      return true;
    }

    if (await detectBaitScript) {
      return true;
    }

    if (await detectBaitImage) {
      return true;
    }

    if (await detectBaitFetch) {
      return true;
    }

    return false;
  }

  bool get detectIdBait => _helper.doesIdBaitGetBlocked();

  bool get detectInjectedStyles => _helper.doesInjectedStyleHideBait();

  bool get detectKnownGlobals => _helper.hasKnownAdblockGlobals();

  bool get detectInjectedElements => _helper.hasAdblockInjectedElements();

  Future<bool> get detectBaitScript => _helper.doesBaitScriptGetBlocked();

  Future<bool> get detectBaitImage => _helper.doesBaitImageGetBlocked();

  Future<bool> get detectBaitFetch => _helper.doesBaitFetchGetBlocked();
  bool get detectDomAdblocker {
    if (document.body?.getAttribute('abp') != null) {
      return true;
    }
    final bait = _helper.createBaitElement();
    document.body?.append(bait);
    final detected = _helper.doesElementIsBlocked(bait);
    bait.remove();

    return detected;
  }

  Future<bool> get detectBraveShields {
    final isBrave = _helper.isBraveBrowser();

    if (isBrave) {
      return _helper.doesBaitRequestIsBlockedByBrave();
    }

    return Future.value(false);
  }

  Future<bool> get detectOperaAdblocker {
    final isOpera = _helper.isOperaBrowser();

    if (isOpera) {
      return _helper.doesBaitRequestIsBlockedByOpera();
    }

    return Future.value(false);
  }

  bool get uBlockOriginDetection {
    return _helper.uBlockOriginDetection();
  }
}
