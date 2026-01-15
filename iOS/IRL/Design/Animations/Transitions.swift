import SwiftUI

// MARK: - Custom Transitions

extension AnyTransition {
    static var cardAppear: AnyTransition {
        .asymmetric(
            insertion: .modifier(
                active: CardTransitionModifier(offset: 30, opacity: 0, scale: 0.95),
                identity: CardTransitionModifier(offset: 0, opacity: 1, scale: 1)
            ),
            removal: .modifier(
                active: CardTransitionModifier(offset: -20, opacity: 0, scale: 0.95),
                identity: CardTransitionModifier(offset: 0, opacity: 1, scale: 1)
            )
        )
    }

    static var slideUp: AnyTransition {
        .asymmetric(
            insertion: .modifier(
                active: SlideModifier(offset: 50, opacity: 0),
                identity: SlideModifier(offset: 0, opacity: 1)
            ),
            removal: .modifier(
                active: SlideModifier(offset: -20, opacity: 0),
                identity: SlideModifier(offset: 0, opacity: 1)
            )
        )
    }

    static var fadeScale: AnyTransition {
        .asymmetric(
            insertion: .scale(scale: 0.9).combined(with: .opacity),
            removal: .scale(scale: 1.05).combined(with: .opacity)
        )
    }

    static var blur: AnyTransition {
        .modifier(
            active: BlurModifier(blur: 10, opacity: 0),
            identity: BlurModifier(blur: 0, opacity: 1)
        )
    }
}

// MARK: - Transition Modifiers

struct CardTransitionModifier: ViewModifier {
    let offset: CGFloat
    let opacity: Double
    let scale: CGFloat

    func body(content: Content) -> some View {
        content
            .offset(y: offset)
            .opacity(opacity)
            .scaleEffect(scale)
    }
}

struct SlideModifier: ViewModifier {
    let offset: CGFloat
    let opacity: Double

    func body(content: Content) -> some View {
        content
            .offset(y: offset)
            .opacity(opacity)
    }
}

struct BlurModifier: ViewModifier {
    let blur: CGFloat
    let opacity: Double

    func body(content: Content) -> some View {
        content
            .blur(radius: blur)
            .opacity(opacity)
    }
}

// MARK: - Shimmer Effect

struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .overlay {
                GeometryReader { geometry in
                    LinearGradient(
                        colors: [
                            .clear,
                            Color.white.opacity(0.1),
                            .clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geometry.size.width * 2)
                    .offset(x: -geometry.size.width + phase * geometry.size.width * 3)
                }
                .mask(content)
            }
            .onAppear {
                withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
    }
}

extension View {
    func shimmer() -> some View {
        modifier(ShimmerModifier())
    }
}

// MARK: - Pulse Animation

struct PulseModifier: ViewModifier {
    let isActive: Bool

    @State private var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .onChange(of: isActive) { _, active in
                if active {
                    withAnimation(Theme.Animations.pulse) {
                        scale = 1.05
                    }
                } else {
                    withAnimation(Theme.Animations.quick) {
                        scale = 1
                    }
                }
            }
    }
}

extension View {
    func pulse(when isActive: Bool) -> some View {
        modifier(PulseModifier(isActive: isActive))
    }
}

// MARK: - Spring Appear

struct SpringAppearModifier: ViewModifier {
    @State private var hasAppeared = false
    let delay: Double

    func body(content: Content) -> some View {
        content
            .opacity(hasAppeared ? 1 : 0)
            .scaleEffect(hasAppeared ? 1 : 0.8)
            .offset(y: hasAppeared ? 0 : 20)
            .onAppear {
                withAnimation(Theme.Animations.enter.delay(delay)) {
                    hasAppeared = true
                }
            }
    }
}

extension View {
    func springAppear(delay: Double = 0) -> some View {
        modifier(SpringAppearModifier(delay: delay))
    }
}

// MARK: - Glow Effect

struct GlowModifier: ViewModifier {
    let color: Color
    let radius: CGFloat
    let isActive: Bool

    func body(content: Content) -> some View {
        content
            .shadow(color: isActive ? color : .clear, radius: radius)
            .animation(Theme.Animations.smooth, value: isActive)
    }
}

extension View {
    func glow(_ color: Color = Theme.Colors.accent, radius: CGFloat = 10, when isActive: Bool = true) -> some View {
        modifier(GlowModifier(color: color, radius: radius, isActive: isActive))
    }
}

// MARK: - Haptic Feedback Modifier

struct HapticModifier: ViewModifier {
    let style: UIImpactFeedbackGenerator.FeedbackStyle

    func body(content: Content) -> some View {
        content
            .simultaneousGesture(
                TapGesture()
                    .onEnded { _ in
                        UIImpactFeedbackGenerator(style: style).impactOccurred()
                    }
            )
    }
}

extension View {
    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) -> some View {
        modifier(HapticModifier(style: style))
    }
}

// MARK: - Count Animation

struct AnimatedNumberModifier: ViewModifier, Animatable {
    var number: Int

    var animatableData: Double {
        get { Double(number) }
        set { number = Int(newValue) }
    }

    func body(content: Content) -> some View {
        Text("\(number)")
    }
}

// MARK: - Breathing Animation

struct BreathingModifier: ViewModifier {
    @State private var isBreathing = false

    func body(content: Content) -> some View {
        content
            .opacity(isBreathing ? 1 : 0.6)
            .scaleEffect(isBreathing ? 1.02 : 1)
            .onAppear {
                withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                    isBreathing = true
                }
            }
    }
}

extension View {
    func breathing() -> some View {
        modifier(BreathingModifier())
    }
}
