//
//  DefaultCircularControlLabel.swift
//  PZCircularControl
//
//  Created by Phil Zakharchenko on 12/6/19.
//

import SwiftUI

public struct DefaultCircularControlLabel: View {
    @usableFromInline
    static let defaultFormat = FloatingPointFormatStyle<Double>.Percent()
        .precision(.fractionLength(0))
        .rounded(rule: .towardZero)

    let format: any FormatStyle<Double, String>

    @Environment(\.circularControlProgress) private var progress

    public var body: some View {
        ViewThatFits {
            Text(progress, format: format)
                .font(.system(.title, weight: .semibold).monospacedDigit())
                .fixedSize()
                .foregroundStyle(.primary)
                .animation(.snappy, value: progress)
                .contentTransition(.numericText())

            Text("")
        }
    }
}

// MARK: - Default Label Convenience Initializer

extension CircularControl where Label == DefaultCircularControlLabel {
    /// Creates a circular control with a default progress label.
    ///
    /// This convenience initializer configures the control with a built-in label that formats
    /// the progress value according to the specified format.
    ///
    /// - Parameters:
    ///   - progress: The current progress value, between 0 and 1.
    ///   - isEditable: Whether the control responds to user interaction. Defaults to false.
    ///   - strokeWidth: The width of the progress track. Defaults to 20.
    ///   - style: The visual style configuration for the control.
    ///   - format: The format to use for displaying the progress value. Defaults to percentage.
    ///   - onProgressChange: A closure called when the progress value changes through user interaction.
    public init(
        progress: Double,
        isEditable: Bool = false,
        strokeWidth: CGFloat = .defaultStrokeWidth,
        style: CircularControlStyle = .init(),
        format: any FormatStyle<Double, String> = DefaultCircularControlLabel.defaultFormat,
        onProgressChange: ((Double) -> Void)? = nil
    ) {
        self.init(
            progress: progress,
            isEditable: isEditable,
            strokeWidth: strokeWidth,
            style: style,
            onProgressChange: onProgressChange
        ) {
            DefaultCircularControlLabel(format: format)
        }
    }

    /// Creates an editable circular control with a default percentage label bound to a progress value.
    ///
    /// This convenience initializer creates an interactive control with a built-in label that formats
    /// the progress value according to the specified format. The control is always editable when created
    /// with this initializer.
    ///
    /// - Parameters:
    ///   - progress: A binding to the progress value, which will be clamped between 0 and 1.
    ///   - strokeWidth: The width of the progress track. Defaults to 20.
    ///   - style: The visual style configuration for the control.
    ///   - format: The format to use for displaying the progress value. Defaults to percentage.
    public init(
        progress: Binding<Double>,
        strokeWidth: CGFloat = .defaultStrokeWidth,
        style: CircularControlStyle = .init(),
        format: any FormatStyle<Double, String> = DefaultCircularControlLabel.defaultFormat
    ) {
        self.init(
            progress: progress,
            strokeWidth: strokeWidth,
            style: style
        ) {
            DefaultCircularControlLabel(format: format)
        }
    }
}
