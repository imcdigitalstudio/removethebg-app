import 'dart:async';

import 'dart:io';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import 'credits.dart';

/// Credit packs sold through Apple. Make them in App Store Connect as Consumable,
/// with these exact ids. Credits bought in the app never expire.
class Pack {
  const Pack(this.id, this.credits, this.fallbackPrice, {this.best = false});
  final String id;
  final int credits;
  final String fallbackPrice;
  final bool best;
}

const packs = [
  Pack('com.imcdigitalstudio.removethebg.credits5', 5, r'$2.99'),
  Pack('com.imcdigitalstudio.removethebg.credits50', 50, r'$14.99', best: true),
  Pack('com.imcdigitalstudio.removethebg.credits500', 500, r'$79.99'),
  Pack('com.imcdigitalstudio.removethebg.credits1000', 1000, r'$129.99'),
];

/// Talks to the App Store. A purchase is finished only after the server has given its credits,
/// so if the internet drops, Apple hands the purchase back next time and the credits still arrive.
class Purchases {
  Purchases(this.credits, {InAppPurchase? iap}) : _iapOverride = iap;
  final Credits credits;
  final InAppPurchase? _iapOverride;
  InAppPurchase get _iap => _iapOverride ?? InAppPurchase.instance;

  StreamSubscription<List<PurchaseDetails>>? _sub;
  final Map<String, ProductDetails> products = {};
  bool ready = false;
  bool busy = false;

  /// Shown to the person: "50 credits added", or why it didn't work.
  void Function(String message, {bool good})? onMessage;
  void Function()? onChange;

  Future<void> init() async {
    if (credits.demo) {
      ready = true;
      return;
    }
    try {
      _sub ??= _iap.purchaseStream.listen(_onPurchases, onError: (_) {});
      ready = await _iap.isAvailable().timeout(const Duration(seconds: 6));
      if (!ready) return;
      final res = await _iap.queryProductDetails({for (final p in packs) p.id}).timeout(const Duration(seconds: 8));
      for (final p in res.productDetails) {
        products[p.id] = p;
      }
      await _retryUnfinished();
    } catch (_) {
      ready = false;
    }
    onChange?.call();
  }

  String price(Pack p) => products[p.id]?.price ?? p.fallbackPrice;
  bool canBuy(Pack p) => credits.demo || products.containsKey(p.id);

  Future<void> buy(Pack pack) async {
    if (credits.demo) {
      onMessage?.call('${pack.credits} credits added', good: true);
      return;
    }
    final p = products[pack.id];
    if (p == null) {
      onMessage?.call('The App Store is not ready yet. Please try again in a minute.');
      return;
    }
    try {
      busy = true;
      onChange?.call();
      final ok = await _iap.buyConsumable(purchaseParam: PurchaseParam(productDetails: p));
      if (!ok) {
        busy = false;
        onMessage?.call('Could not open the App Store.');
      }
    } catch (_) {
      busy = false;
      onMessage?.call('Could not open the App Store.');
    }
    onChange?.call();
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      final ours = packs.any((x) => x.id == p.productID);
      if (p.status == PurchaseStatus.pending) {
        onMessage?.call('Waiting for the App Store…');
        continue;
      }
      if (p.status == PurchaseStatus.error) {
        onMessage?.call('The purchase did not go through. You were not charged.');
      }
      if (ours && (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored)) {
        try {
          final c = await credits.claimApple(p.verificationData.serverVerificationData);
          onMessage?.call('${c.total} credits added. They never expire.', good: true);
          if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        } catch (e) {
          // not finished: Apple gives this purchase back on the next start, and we try again
          onMessage?.call('Your purchase went through, but we could not add the credits yet. We will try again the next time you open the app.');
        }
      } else if (p.pendingCompletePurchase) {
        await _iap.completePurchase(p);
      }
    }
    busy = false;
    onChange?.call();
  }

  /// Purchases paid for but not yet turned into credits (for example the internet dropped): try again.
  Future<void> _retryUnfinished() async {
    if (_iapOverride != null || !Platform.isIOS) return;
    try {
      final list = await SK2Transaction.unfinishedTransactions();
      for (final t in list) {
        if (!packs.any((x) => x.id == t.productId) || (t.receiptData ?? '').isEmpty) continue;
        try {
          final c = await credits.claimApple(t.receiptData!);
          await SK2Transaction.finish(int.parse(t.id));
          onMessage?.call('${c.total} credits added. They never expire.', good: true);
        } catch (_) {}
      }
    } catch (_) {}
  }

  void dispose() => _sub?.cancel();
}
