import SwiftUI
import StoreKit

// MARK: - Premium View

struct PremiumView: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router

    @State private var selectedProduct: PremiumProduct?
    @State private var isPurchasing = false
    @State private var hasAppeared = false

    private let features: [PremiumFeature] = [
        PremiumFeature(
            icon: "clock.fill",
            title: "Delayed Send",
            description: "Send signals at the perfect moment. Choose 5, 15, or 30 minute delays."
        ),
        PremiumFeature(
            icon: "star.fill",
            title: "Priority Visibility",
            description: "Stand out in crowded places. Be seen first for 30 minutes."
        ),
        PremiumFeature(
            icon: "bolt.fill",
            title: "Unlimited Signals",
            description: "No daily limits. Send as many signals as you want."
        )
    ]

    private let products: [PremiumProduct] = [
        PremiumProduct(id: "credits_5", name: "5 Credits", price: 4.99, credits: 5),
        PremiumProduct(id: "credits_15", name: "15 Credits", price: 9.99, credits: 15, isPopular: true),
        PremiumProduct(id: "credits_50", name: "50 Credits", price: 24.99, credits: 50)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [
                        Theme.Colors.background,
                        Theme.Colors.premium.opacity(0.1),
                        Theme.Colors.background
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: Theme.Spacing.xl) {
                        // Hero
                        PremiumHero()
                            .springAppear(delay: 0)

                        // Features
                        VStack(spacing: Theme.Spacing.md) {
                            ForEach(Array(features.enumerated()), id: \.offset) { index, feature in
                                PremiumFeatureRow(feature: feature)
                                    .springAppear(delay: 0.1 + Double(index) * 0.1)
                            }
                        }
                        .padding(.horizontal, Theme.Spacing.md)

                        // Products
                        VStack(spacing: Theme.Spacing.md) {
                            Text("Choose your pack")
                                .font(Theme.Typography.headline)
                                .foregroundStyle(Theme.Colors.textPrimary)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            ForEach(products) { product in
                                PremiumProductCard(
                                    product: product,
                                    isSelected: selectedProduct?.id == product.id
                                ) {
                                    Theme.Haptics.selection()
                                    withAnimation(Theme.Animations.quick) {
                                        selectedProduct = product
                                    }
                                }
                                .springAppear(delay: 0.4)
                            }
                        }
                        .padding(.horizontal, Theme.Spacing.md)

                        // Info
                        Text("Credits never expire. Use them for delayed sends or priority visibility.")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.textTertiary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, Theme.Spacing.xl)
                    }
                    .padding(.vertical, Theme.Spacing.lg)
                }
            }
            .safeAreaInset(edge: .bottom) {
                // Purchase button
                VStack(spacing: Theme.Spacing.sm) {
                    PremiumButton(
                        selectedProduct != nil
                            ? "Get \(selectedProduct!.name)"
                            : "Select a pack",
                        subtitle: selectedProduct.map { "$\(String(format: "%.2f", $0.price))" },
                        action: purchase
                    )
                    .disabled(selectedProduct == nil || isPurchasing)
                    .opacity(selectedProduct == nil ? 0.6 : 1)

                    Button("Restore Purchases") {
                        restorePurchases()
                    }
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
                }
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.vertical, Theme.Spacing.md)
                .background(Theme.Colors.background)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        router.dismissFullScreen()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                }
            }
        }
    }

    private func purchase() {
        guard let product = selectedProduct else { return }

        isPurchasing = true
        Theme.Haptics.medium()

        Task {
            do {
                // In production, use StoreKit to process purchase
                // For now, simulate success
                try await Task.sleep(for: .seconds(1.5))

                await MainActor.run {
                    appState.isPremium = true
                    Theme.Haptics.success()
                    router.dismissFullScreen()
                }
            } catch {
                await MainActor.run {
                    isPurchasing = false
                    Theme.Haptics.error()
                }
            }
        }
    }

    private func restorePurchases() {
        Theme.Haptics.light()
        // Restore via StoreKit
    }
}

// MARK: - Premium Hero

struct PremiumHero: View {
    @State private var glowScale: CGFloat = 1

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            // Icon with glow
            ZStack {
                // Animated glow
                Circle()
                    .fill(Theme.Colors.premium.opacity(0.3))
                    .frame(width: 120, height: 120)
                    .scaleEffect(glowScale)
                    .blur(radius: 30)

                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Theme.Colors.premium, Theme.Colors.premium.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                    .overlay {
                        Image(systemName: "sparkles")
                            .font(.system(size: 36, weight: .semibold))
                            .foregroundStyle(.white)
                    }
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                    glowScale = 1.2
                }
            }

            // Title
            VStack(spacing: Theme.Spacing.xs) {
                Text("Go Premium")
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("Stand out. Send smarter.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
        }
    }
}

// MARK: - Premium Feature Model

struct PremiumFeature {
    let icon: String
    let title: String
    let description: String
}

// MARK: - Premium Feature Row

struct PremiumFeatureRow: View {
    let feature: PremiumFeature

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            // Icon
            ZStack {
                Circle()
                    .fill(Theme.Colors.premiumGlow)
                    .frame(width: 44, height: 44)

                Image(systemName: feature.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.Colors.premium)
            }

            // Text
            VStack(alignment: .leading, spacing: 2) {
                Text(feature.title)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(feature.description)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
    }
}

// MARK: - Premium Product Model

struct PremiumProduct: Identifiable {
    let id: String
    let name: String
    let price: Double
    let credits: Int
    var isPopular: Bool = false
}

// MARK: - Premium Product Card

struct PremiumProductCard: View {
    let product: PremiumProduct
    let isSelected: Bool
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.md) {
                // Credits count
                VStack(spacing: 0) {
                    Text("\(product.credits)")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)
                    Text("credits")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                .frame(width: 70)

                Divider()
                    .frame(height: 40)
                    .background(Theme.Colors.textTertiary.opacity(0.2))

                // Name
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Theme.Spacing.xs) {
                        Text(product.name)
                            .font(Theme.Typography.headline)
                            .foregroundStyle(Theme.Colors.textPrimary)

                        if product.isPopular {
                            Text("Popular")
                                .font(Theme.Typography.caption2)
                                .foregroundStyle(.white)
                                .padding(.horizontal, Theme.Spacing.xs)
                                .padding(.vertical, 2)
                                .background(Theme.Colors.premium)
                                .clipShape(Capsule())
                        }
                    }

                    Text("$\(String(format: "%.2f", product.price / Double(product.credits)))/credit")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }

                Spacer()

                // Price
                Text("$\(String(format: "%.2f", product.price))")
                    .font(Theme.Typography.title3)
                    .foregroundStyle(Theme.Colors.textPrimary)

                // Selection
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isSelected ? Theme.Colors.premium : Theme.Colors.textTertiary)
            }
            .padding(Theme.Spacing.md)
            .background(isSelected ? Theme.Colors.premiumGlow.opacity(0.3) : Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .stroke(isSelected ? Theme.Colors.premium.opacity(0.5) : Theme.Colors.textTertiary.opacity(0.1), lineWidth: 1)
            }
            .scaleEffect(isPressed ? 0.98 : 1)
        }
        .buttonStyle(PressableButtonStyle(isPressed: $isPressed))
    }
}

// MARK: - Preview

#Preview {
    PremiumView()
        .environment(AppState())
        .environment(Router())
}
