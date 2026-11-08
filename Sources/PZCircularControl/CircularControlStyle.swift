//
//  CircularControlStyle.swift
//  PZCircularControl
//
//  Created by Phil Zakharchenko on 12/23/24.
//

import SwiftUI

/// The appearance of a circular control’s track, progress stroke, and knob.
public struct CircularControlStyle {
    let track: AnyShapeStyle
    let progress: AnyShapeStyle
    let knob: AnyShapeStyle
    
    /// Pass `nil` for `shadow` to draw the progress stroke without the default glow.
    public init(
        track: some ShapeStyle = Color.secondary.opacity(0.2),
        progress: some ShapeStyle = LinearGradient(
            colors: [.blue, .purple],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        ),
        knob: some ShapeStyle = Color.circularControlKnob,
        shadow: ShadowStyle? = .drop(color: .blue.opacity(0.3), radius: 8)
    ) {
        self.track = AnyShapeStyle(track)
        self.progress = shadow.map { AnyShapeStyle(progress.shadow($0)) } ?? AnyShapeStyle(progress)
        self.knob = AnyShapeStyle(knob)
    }
}
