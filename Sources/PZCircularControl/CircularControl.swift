//
//  CircularControl.swift
//  PZCircularControl
//
//  Created by Phil Zakharchenko on 12/6/19.
//

import SwiftUI

/// A circular progress control that supports rich customization of appearance and behavior.
///
/// `CircularControl` can be either static or interactive.
/// Supply a style to configure the track, progress stroke, and knob, and an optional custom label for the center.
public struct CircularControl<Label: View>: View {
    private let progress: Double
    private let isEditable: Bool
    private let strokeWidth: CGFloat
    private let style: CircularControlStyle
    private let label: Label
    private let onProgressChange: ((Double) -> Void)?
    
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.circularControlAllowsWrapping) private var allowsWrapping
    @Environment(\.circularControlKnobScale) private var knobScale
    @Environment(\.circularControlProgressAnimation) private var progressAnimation

    @State private var displayedProgress: Double?
    @State private var previousTouch: Double?
#if os(iOS)
    @State private var lightImpacts = 0
#endif

    private var currentProgress: Double { displayedProgress ?? progress }
    private var ringProgress: Double { displayedProgress ?? (progressAnimation == nil ? progress : 0) }

    /// Creates a circular control with the specified configuration.
    ///
    /// - Parameters:
    ///   - progress: The current progress value, between 0 and 1.
    ///   - isEditable: Whether the control responds to user interaction. Defaults to `false`.
    ///   - strokeWidth: The width of the progress track. Defaults to 20.
    ///   - style: The visual style configuration for the control.
    ///   - onProgressChange: A closure called when the progress value changes through user interaction.
    ///   - label: A view builder that creates the label view displayed in the center of the control.
    public init(
        progress: Double,
        isEditable: Bool = false,
        strokeWidth: CGFloat = .defaultStrokeWidth,
        style: CircularControlStyle = .init(),
        onProgressChange: ((Double) -> Void)? = nil,
        @ViewBuilder label: () -> Label
    ) {
        self.progress = progress.clamped(to: 0...1)
        self.isEditable = isEditable
        self.strokeWidth = strokeWidth
        self.style = style
        self.onProgressChange = onProgressChange
        self.label = label()
    }
    
    /// Creates an editable circular control bound to a progress value.
    ///
    /// This initializer creates an interactive control that automatically updates the bound progress value
    /// when the user interacts with it. The control is always editable when created with this initializer.
    ///
    /// - Parameters:
    ///   - progress: A binding to the progress value, which will be clamped between 0 and 1.
    ///   - strokeWidth: The width of the progress track. Defaults to 20.
    ///   - style: The visual style configuration for the control.
    ///   - label: A view builder that creates the label view displayed in the center of the control.
    public init(
        progress: Binding<Double>,
        strokeWidth: CGFloat = .defaultStrokeWidth,
        style: CircularControlStyle = .init(),
        @ViewBuilder label: () -> Label
    ) {
        self.init(
            progress: progress.wrappedValue,
            isEditable: true,
            strokeWidth: strokeWidth,
            style: style,
            onProgressChange: { progress.wrappedValue = $0 },
            label: label
        )
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            ZStack {
                Circle()
                    .stroke(style.track, lineWidth: strokeWidth)
                Circle()
                    .trim(from: 0, to: ringProgress)
                    .stroke(style.progress, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                if isEditable {
                    let diameter = strokeWidth * knobScale
                    Knob(style: style.knob, isDragging: previousTouch != nil)
                        .frame(width: diameter, height: diameter)
                        .position(knobPosition(in: size))
                        .animation(nil, value: ringProgress)
                }
            }
#if os(tvOS)
            .focusable(isEditable && isEnabled)
            .onMoveCommand(perform: moveKnob)
#else
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { handleDrag(at: $0.location, in: size) }
                    .onEnded {
                        handleDrag(at: $0.location, in: size)
                        previousTouch = nil
                    },
                isEnabled: isEditable && isEnabled
            )
#endif
        }
        .aspectRatio(1, contentMode: .fit)
        .padding(strokeWidth / 2)
        .overlay {
            label.environment(\.circularControlProgress, currentProgress)
        }
        .onChange(of: progress, initial: true) { oldValue, newValue in
            // Reappearing with the same input must not discard an unbound edit.
            guard displayedProgress == nil || oldValue != newValue else { return }
            guard displayedProgress != newValue else { return }
            withAnimation(previousTouch == nil ? progressAnimation : nil) {
                displayedProgress = newValue
            }
        }
#if os(iOS)
        .sensoryFeedback(.selection, trigger: previousTouch != nil) { _, isDragging in isDragging }
        .sensoryFeedback(.impact(weight: .light), trigger: lightImpacts)
#endif
    }

    private func knobPosition(in size: CGSize) -> CGPoint {
        let angle = ringProgress * 2 * .pi
        let radius = min(size.width, size.height) / 2
        return CGPoint(
            x: size.width / 2 + radius * sin(angle),
            y: size.height / 2 - radius * cos(angle)
        )
    }

#if os(tvOS)
    private func moveKnob(_ direction: MoveCommandDirection) {
        guard isEditable && isEnabled else { return }
        let step = 0.05
        let next: Double
        switch direction {
        case .left:
            next = allowsWrapping && currentProgress == 0 ? 1 : max(0, currentProgress - step)
        case .right:
            next = allowsWrapping && currentProgress == 1 ? 0 : min(1, currentProgress + step)
        default:
            return
        }
        updateProgress(next)
    }
#else
    private func handleDrag(at location: CGPoint, in size: CGSize) {
        let angle = atan2(location.y - size.height / 2, location.x - size.width / 2)
        let fraction = (angle + .pi / 2) / (2 * .pi)
        let touch = fraction < 0 ? fraction + 1 : fraction
        let next = dragProgress(at: touch)
#if os(iOS)
        let distance = abs(next - currentProgress)
        let movement = allowsWrapping && previousTouch != nil ? min(distance, 1 - distance) : distance
        if movement > 0.05 { lightImpacts += 1 }
#endif
        previousTouch = touch
        updateProgress(next)
    }

    private func dragProgress(at touch: Double) -> Double {
        if allowsWrapping { return touch }
        guard let previousTouch else { return currentProgress }

        // Use the shorter arc when the finger crosses twelve o'clock.
        var delta = touch - previousTouch
        if delta > 0.5 { delta -= 1 }
        if delta < -0.5 { delta += 1 }
        return (currentProgress + delta).clamped(to: 0...1)
    }
#endif

    private func updateProgress(_ value: Double) {
        displayedProgress = value
        onProgressChange?(value)
    }
}

extension CGFloat {
    @usableFromInline
    static let defaultStrokeWidth: CGFloat = 20
}

// MARK: - Xcode Previews

#Preview {
    VStack {
        CircularControl(
            progress: 0.7,
            isEditable: true,
            style: .init(
                track: Color.indigo.opacity(0.2),
                progress: LinearGradient(
                    colors: [.indigo, .purple],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                shadow: .drop(color: .purple.opacity(0.3), radius: 10)
            )
        ) { progress in
            print("Progress changed to: \(progress)")
        }
        .circularControlAllowsWrapping(false)
        
        CircularControl(
            progress: 0.4,
            strokeWidth: 25,
            style: .init(
                track: Color.orange.opacity(0.2),
                progress: Color.orange
            )
        ) {
            VStack {
                Image(systemName: "star.fill")
                    .font(.title)
                Text("40%")
                    .font(.headline)
            }
            .foregroundStyle(.orange)
        }
    }
    .padding()
}
