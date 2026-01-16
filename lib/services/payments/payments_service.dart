import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Payments service provider
final paymentsServiceProvider = Provider<PaymentsService>((ref) {
  return PaymentsService();
});

/// User credits provider
final userCreditsProvider = StateProvider<int>((ref) => 0);

/// Premium status provider
final isPremiumProvider = Provider<bool>((ref) {
  final credits = ref.watch(userCreditsProvider);
  return credits > 0;
});

/// Product IDs
class ProductIds {
  static const String credits5 = 'irl_credits_5';
  static const String credits15 = 'irl_credits_15';
  static const String credits30 = 'irl_credits_30';

  static const List<String> all = [credits5, credits15, credits30];
}

/// Premium feature types
enum PremiumFeature {
  delayedSend,
  priorityVisibility,
}

/// Credit costs for features
class FeatureCosts {
  static const int delayedSend = 1;
  static const int priorityVisibility15Min = 2;
  static const int priorityVisibility30Min = 3;

  static int getCost(PremiumFeature feature, {int? duration}) {
    switch (feature) {
      case PremiumFeature.delayedSend:
        return delayedSend;
      case PremiumFeature.priorityVisibility:
        if (duration != null && duration >= 30) {
          return priorityVisibility30Min;
        }
        return priorityVisibility15Min;
    }
  }
}

/// Product model
class Product {
  final String id;
  final String title;
  final String description;
  final int credits;
  final String price;
  final double priceValue;

  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.credits,
    required this.price,
    required this.priceValue,
  });
}

/// Available products
class Products {
  static const List<Product> all = [
    Product(
      id: ProductIds.credits5,
      title: '5 Credits',
      description: 'Try premium features',
      credits: 5,
      price: '\$2.99',
      priceValue: 2.99,
    ),
    Product(
      id: ProductIds.credits15,
      title: '15 Credits',
      description: 'Most popular',
      credits: 15,
      price: '\$6.99',
      priceValue: 6.99,
    ),
    Product(
      id: ProductIds.credits30,
      title: '30 Credits',
      description: 'Best value',
      credits: 30,
      price: '\$11.99',
      priceValue: 11.99,
    ),
  ];

  static Product? getById(String id) {
    try {
      return all.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }
}

/// Payments service
class PaymentsService {
  /// Initialize payment service
  Future<void> initialize() async {
    // TODO: Initialize in-app purchase SDK
    // For now, this is a stub
  }

  /// Get available products
  Future<List<Product>> getProducts() async {
    // TODO: Fetch products from store
    // For now, return mock data
    await Future.delayed(const Duration(milliseconds: 300));
    return Products.all;
  }

  /// Purchase product
  Future<PurchaseResult> purchase(String productId) async {
    // TODO: Implement actual purchase flow
    // For now, simulate successful purchase
    await Future.delayed(const Duration(seconds: 1));

    final product = Products.getById(productId);
    if (product == null) {
      return PurchaseResult(
        success: false,
        error: 'Product not found',
      );
    }

    return PurchaseResult(
      success: true,
      creditsAdded: product.credits,
    );
  }

  /// Restore purchases
  Future<RestoreResult> restorePurchases() async {
    // TODO: Implement restore
    await Future.delayed(const Duration(seconds: 1));
    return const RestoreResult(
      success: true,
      creditsRestored: 0,
    );
  }

  /// Use credits for a feature
  Future<bool> useCredits(int amount) async {
    // This would be validated server-side in production
    return true;
  }

  /// Check if user can afford feature
  bool canAfford(int credits, int cost) {
    return credits >= cost;
  }
}

/// Purchase result
class PurchaseResult {
  final bool success;
  final int? creditsAdded;
  final String? error;

  const PurchaseResult({
    required this.success,
    this.creditsAdded,
    this.error,
  });
}

/// Restore result
class RestoreResult {
  final bool success;
  final int creditsRestored;
  final String? error;

  const RestoreResult({
    required this.success,
    this.creditsRestored = 0,
    this.error,
  });
}

/// Credits controller
class CreditsController extends StateNotifier<int> {
  final PaymentsService _paymentsService;

  CreditsController(this._paymentsService, int initialCredits)
      : super(initialCredits);

  Future<bool> useCredits(int amount) async {
    if (state < amount) return false;

    final success = await _paymentsService.useCredits(amount);
    if (success) {
      state = state - amount;
    }
    return success;
  }

  void addCredits(int amount) {
    state = state + amount;
  }

  Future<PurchaseResult> purchase(String productId) async {
    final result = await _paymentsService.purchase(productId);
    if (result.success && result.creditsAdded != null) {
      state = state + result.creditsAdded!;
    }
    return result;
  }

  Future<RestoreResult> restore() async {
    final result = await _paymentsService.restorePurchases();
    if (result.success && result.creditsRestored > 0) {
      state = state + result.creditsRestored;
    }
    return result;
  }
}
