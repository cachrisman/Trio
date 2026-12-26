import SwiftUI

/// The "Glucose Bobble" contact image style: same ring, trend arrow and glucose number as the
/// HUD's `CurrentGlucoseView` bobble, reusing its `GlucoseTrendTriangle` shape. Rendered by `ContactPicture`
/// via `ImageRenderer` at `Layout.nativeSize` and scaled up from there. The watch's Glucose Bobble complication draws
/// it with `.insideRing`, its Glucose Bobble Classic complication with `.outsideRingFitted` and its Glucose Bobble
/// Small Arrow complication with `.outsideRingFittedSmallArrow`.
struct GlucoseBobbleContactView: View {
    let glucoseText: String
    let minutesAgoText: String?
    let deltaText: String?
    let glucoseColor: Color
    let rotationDegrees: Double
    /// The contact image keeps the arrow outside the ring; the Glucose Bobble complication seats it in a gap in a ring
    /// that fills the slot; the Glucose Bobble Classic and Small Arrow complications keep it outside a full ring, scaled to
    /// fit.
    var trendArrowPlacement: TrendArrowPlacement = .outsideRing
    /// `.insideRing` only: arrows drawn, 2 for a double and 3 for a triple trend.
    var trendArrowCount: Int = 1
    /// `.insideRing`, `.outsideRingFitted` and `.outsideRingFittedSmallArrow`: no arrow, for a stale reading or an unknown trend.
    var showsTrendArrow: Bool = true
    /// `.insideRing`, `.outsideRingFitted` and `.outsideRingFittedSmallArrow`: fill inside the ring, as the HUD bobble's `CircleShape` has.
    var ringFill: Color? = nil

    enum TrendArrowPlacement {
        case outsideRing
        case insideRing
        /// The HUD bobble's proportions (130-point ring, 6-point stroke, 35-point arrow outside the ring), scaled so
        /// the arrow's tip sits at the canvas edge. Used by the watch's Glucose Bobble Classic complication.
        case outsideRingFitted
        /// The contact image's ring and arrow, scaled so the arrow's tip sits at the canvas edge. Used by the watch's
        /// Glucose Bobble Small Arrow complication.
        case outsideRingFittedSmallArrow
    }

    enum Layout {
        static let nativeSize: CGFloat = 256
        static let ringDiameter: CGFloat = 184
        static let ringLineWidth: CGFloat = 9
        // Bounded by nativeSize: ringOuterRadius + triangleSize must stay under nativeSize / 2
        // (128) or the tip gets clipped by ImageRenderer, which snapshots exactly nativeSize.
        // 30 is close to that ceiling — it's as close to the HUD bobble's proportions as this
        // canvas allows without also resizing the ring.
        static let triangleSize: CGFloat = 30

        // Circle().stroke centers the stroke on the path, so the ring's outer edge sits
        // ringLineWidth / 2 past ringDiameter / 2. Offset the triangle from there, not the bare
        // radius, or it overlaps the ring.
        static var ringOuterRadius: CGFloat { ringDiameter / 2 + ringLineWidth / 2 }
        static var triangleOffset: CGFloat { ringOuterRadius + triangleSize / 2 }
        static let textWidth: CGFloat = ringDiameter * 0.74

        // Inside-ring geometry (.insideRing, the watch complication): the ring fills the canvas, keeping the
        // contact ring's width-to-diameter proportion, and the arrow keeps the HUD bobble's proportions
        // (a 35-point triangle on a 130-point ring).
        static let insideRingDiameter: CGFloat = 243
        static let insideRingLineWidth: CGFloat = 12
        static var insideRingOuterRadius: CGFloat { insideRingDiameter / 2 + insideRingLineWidth / 2 }
        static let insideArrowGapDegrees: Double = 30
        static let hudTriangleSize: CGFloat = 35
        static var insideArrowScale: CGFloat { insideRingDiameter / 130 }

        // Fitted-outside-ring geometry (.outsideRingFitted, the Classic watch complication): the HUD bobble's points
        // scaled so the arrow's tip reaches the canvas edge. In HUD points the tip is 87.5 from the centre (offset 85,
        // plus 2.5 because the rotated triangle's tip sits 2.5 right of its frame's centre). 126 instead of 128 leaves
        // 2 canvas points so the slot's circular mask doesn't shave the tip.
        static let fittedScale: CGFloat = 126 / 87.5
        static var fittedRingDiameter: CGFloat { 130 * fittedScale }
        static var fittedRingLineWidth: CGFloat { 6 * fittedScale }
        static var fittedTriangleOffset: CGFloat { 85 * fittedScale }

        // Fitted-outside-ring geometry (.outsideRingFittedSmallArrow, the Small Arrow watch complication): the contact image's ring
        // and arrow (a 184-point ring, a 9-point stroke and a 30-point arrow, whose arrow is shorter relative to its
        // ring than the HUD's 35 on 130), scaled so the tip reaches 126 of the canvas's 128, leaving 2 points so the
        // slot's circular mask doesn't shave the tip. At the contact image's 30-point frame the tip sits at the frame's
        // centre, so in the contact image's units the tip is at triangleOffset, 111.5 from the centre.
        static let smallArrowScale: CGFloat = 126 / 111.5
        static var smallArrowRingDiameter: CGFloat { ringDiameter * smallArrowScale }
        static var smallArrowRingLineWidth: CGFloat { ringLineWidth * smallArrowScale }
        static var smallArrowTriangleOffset: CGFloat { triangleOffset * smallArrowScale }
    }

    private var triangleColor: Color {
        Color(red: 0.262745098, green: 0.7333333333, blue: 0.9137254902)
    }

    static let trioRingGradient: AngularGradient = .init(colors: [
        Color(red: 0.7215686275, green: 0.3411764706, blue: 1),
        Color(red: 0.6235294118, green: 0.4235294118, blue: 0.9803921569),
        Color(red: 0.4862745098, green: 0.5450980392, blue: 0.9529411765),
        Color(red: 0.3411764706, green: 0.6666666667, blue: 0.9254901961),
        Color(red: 0.262745098, green: 0.7333333333, blue: 0.9137254902),
        Color(red: 0.7215686275, green: 0.3411764706, blue: 1)
    ], center: .center, startAngle: .degrees(270), endAngle: .degrees(-90))

    var body: some View {
        switch trendArrowPlacement {
        case .outsideRing: outsideRingBody
        case .insideRing: insideRingBody
        case .outsideRingFitted: outsideRingFittedBody(.hud)
        case .outsideRingFittedSmallArrow: outsideRingFittedBody(.smallArrow)
        }
    }

    private var outsideRingBody: some View {
        ZStack {
            // Must be a ZStack, not a Group: a modifier on a Group applies to each child
            // separately, so rotationEffect would spin the triangle around its own offset
            // instead of orbiting it around the ring.
            ZStack {
                Circle()
                    .stroke(Self.trioRingGradient, lineWidth: Layout.ringLineWidth)
                    .frame(width: Layout.ringDiameter, height: Layout.ringDiameter)

                GlucoseTrendTriangle()
                    .fill(triangleColor)
                    .frame(width: Layout.triangleSize, height: Layout.triangleSize)
                    .rotationEffect(.degrees(90))
                    .offset(x: Layout.triangleOffset)
                    // fork — the phone contact image hides its arrow for no reading or an unknown trend (TRIO-151).
                    .opacity(showsTrendArrow ? 1 : 0)
            }
            .rotationEffect(.degrees(rotationDegrees))

            VStack(spacing: 4) {
                Text(glucoseText)
                    .font(.system(size: 66, weight: .bold, design: .rounded))
                    .foregroundStyle(glucoseColor)
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)

                if minutesAgoText != nil || deltaText != nil {
                    HStack(spacing: 8) {
                        if let minutesAgoText {
                            Text(minutesAgoText)
                        }
                        if let deltaText {
                            Text(deltaText)
                        }
                    }
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                }
            }
            .frame(width: Layout.textWidth)
        }
        .frame(width: Layout.nativeSize, height: Layout.nativeSize)
    }

    private var insideRingBody: some View {
        let halfGap = showsTrendArrow ? Layout.insideArrowGapDegrees / 2 / 360 : 0
        return ZStack {
            if let ringFill {
                Circle()
                    .fill(ringFill)
                    .frame(width: Layout.insideRingDiameter, height: Layout.insideRingDiameter)
            }

            // A ZStack, as in outsideRingBody, so the arrows orbit with the ring's gap.
            ZStack {
                Circle()
                    .trim(from: halfGap, to: 1 - halfGap)
                    .stroke(Self.trioRingGradient, style: StrokeStyle(lineWidth: Layout.insideRingLineWidth, lineCap: .round))
                    .frame(width: Layout.insideRingDiameter, height: Layout.insideRingDiameter)

                if showsTrendArrow {
                    ForEach(0 ..< max(1, min(trendArrowCount, 3)), id: \.self) { index in
                        insideRingArrow(index: index)
                    }
                }
            }
            .rotationEffect(.degrees(rotationDegrees))

            VStack(spacing: -20) {
                Text(glucoseText)
                    .font(.system(size: 104, weight: .bold, design: .rounded))
                    .foregroundStyle(glucoseColor)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)

                if let insideRingSecondLine {
                    Text(insideRingSecondLine)
                        .font(.system(size: 54, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .frame(maxWidth: 140)
                }
            }
            .frame(width: 170)
        }
        .frame(width: Layout.nativeSize, height: Layout.nativeSize)
    }

    /// The sizes `outsideRingFittedBody` draws with, in canvas points.
    private struct FittedGeometry {
        let ringDiameter: CGFloat
        let ringLineWidth: CGFloat
        let triangleNativeSize: CGFloat
        let arrowScale: CGFloat
        let triangleOffset: CGFloat
        let glucoseFontSize: CGFloat
        let glucoseMaxWidth: CGFloat
        let lineFontSize: CGFloat
        let lineMaxWidth: CGFloat
        /// The second line's size when the reading age is not shown.
        let deltaOnlyFontSize: CGFloat
        let deltaOnlyMaxWidth: CGFloat

        static let hud = FittedGeometry(
            ringDiameter: Layout.fittedRingDiameter,
            ringLineWidth: Layout.fittedRingLineWidth,
            triangleNativeSize: 35,
            arrowScale: Layout.fittedScale,
            triangleOffset: Layout.fittedTriangleOffset,
            glucoseFontSize: 72,
            glucoseMaxWidth: 136,
            lineFontSize: 36,
            lineMaxWidth: 120,
            deltaOnlyFontSize: 36,
            deltaOnlyMaxWidth: 120
        )

        static let smallArrow = FittedGeometry(
            ringDiameter: Layout.smallArrowRingDiameter,
            ringLineWidth: Layout.smallArrowRingLineWidth,
            triangleNativeSize: Layout.triangleSize,
            arrowScale: Layout.smallArrowScale,
            triangleOffset: Layout.smallArrowTriangleOffset,
            glucoseFontSize: 82,
            glucoseMaxWidth: 164,
            lineFontSize: 39,
            lineMaxWidth: 130,
            deltaOnlyFontSize: 50,
            deltaOnlyMaxWidth: 140
        )
    }

    private func outsideRingFittedBody(_ geometry: FittedGeometry) -> some View {
        ZStack {
            if let ringFill {
                Circle()
                    .fill(ringFill)
                    .frame(width: geometry.ringDiameter, height: geometry.ringDiameter)
            }

            // A ZStack, as in outsideRingBody, so the arrow orbits the ring.
            ZStack {
                // One arrow for every trend, as the HUD draws; the ring goes on top so the arrow's base sits under it.
                if showsTrendArrow {
                    // GlucoseTrendTriangle places its tip 15 points from the frame's edge regardless of the frame's
                    // size, so the arrow is drawn at its native size and scaled, as insideRingArrow does.
                    GlucoseTrendTriangle()
                        .fill(triangleColor)
                        .frame(width: geometry.triangleNativeSize, height: geometry.triangleNativeSize)
                        .rotationEffect(.degrees(90))
                        .scaleEffect(geometry.arrowScale)
                        .offset(x: geometry.triangleOffset)
                }

                Circle()
                    .stroke(Self.trioRingGradient, lineWidth: geometry.ringLineWidth)
                    .frame(width: geometry.ringDiameter, height: geometry.ringDiameter)
            }
            .rotationEffect(.degrees(rotationDegrees))

            VStack(spacing: 0) {
                Text(glucoseText)
                    .font(.system(size: geometry.glucoseFontSize, weight: .bold, design: .rounded))
                    .foregroundStyle(glucoseColor)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .frame(maxWidth: geometry.glucoseMaxWidth)

                let secondLineParts = [minutesAgoText, deltaText].compactMap { $0 }
                if !secondLineParts.isEmpty {
                    // One Text, so age and delta shrink together; the en space stands in for the HUD's spacing.
                    let deltaOnly = minutesAgoText == nil
                    Text(secondLineParts.joined(separator: "\u{2002}"))
                        .font(.system(size: deltaOnly ? geometry.deltaOnlyFontSize : geometry.lineFontSize, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .frame(maxWidth: deltaOnly ? geometry.deltaOnlyMaxWidth : geometry.lineMaxWidth)
                }
            }
        }
        .frame(width: Layout.nativeSize, height: Layout.nativeSize)
    }

    private var insideRingSecondLine: String? {
        let parts = [minutesAgoText, deltaText].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    /// The HUD's 35-point triangle scaled to this ring, tip on the ring's outer edge; each further arrow of a double
    /// or triple trend sits half an arrow further in, outlined so the arrows stay apart.
    private func insideRingArrow(index: Int) -> some View {
        let scale = Layout.insideArrowScale
        // Rotated 90°, GlucoseTrendTriangle's tip sits 2.5 points right of its frame's centre and its base 17.5 left.
        let tipFromCentre = 2.5 * scale
        let step = (Layout.hudTriangleSize - 15) / 2 * scale
        let centreOffset = Layout.insideRingOuterRadius - tipFromCentre - CGFloat(index) * step
        return GlucoseTrendTriangle()
            .fill(triangleColor)
            .overlay {
                GlucoseTrendTriangle()
                    .stroke(ringFill ?? .black, lineWidth: 2)
            }
            .frame(width: Layout.hudTriangleSize, height: Layout.hudTriangleSize)
            .rotationEffect(.degrees(90))
            .scaleEffect(scale)
            .offset(x: centreOffset)
    }
}

/// The circular glucose complication's number and line, sized to sit inside a thin ring in Trio's gradient.
struct GlucoseGradientRingView: View {
    /// The circular complication slot's side on an Apple Watch Ultra, in points; everything below is drawn at this size
    /// and scaled to the slot.
    private static let referenceSide: CGFloat = 45.25

    let glucoseText: String
    let lineText: String
    let glucoseColor: Color
    let lineColor: Color

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let scale = side / Self.referenceSide
            ZStack {
                Circle()
                    .strokeBorder(GlucoseBobbleContactView.trioRingGradient, lineWidth: 2 * scale)

                VStack(spacing: -2 * scale) {
                    Text(glucoseText)
                        .font(.system(size: 18 * scale, weight: .bold))
                        .foregroundStyle(glucoseColor)
                    Text(lineText)
                        .font(.system(size: 10 * scale, weight: .medium))
                        .foregroundStyle(lineColor)
                        .frame(maxWidth: 30.5 * scale)
                }
                .fontDesign(.rounded)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: 36 * scale)
            }
            .frame(width: side, height: side)
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

extension GlucoseBobbleContactView {
    // Keyed on raw direction strings so targets without the phone's BloodGlucose model can share it.
    static func rotationDegrees(forTrend trend: String?) -> Double {
        trendRotationDegrees(forTrend: trend) ?? 0
    }

    static func trendRotationDegrees(forTrend trend: String?) -> Double? {
        switch trend {
        case "DoubleUp",
             "SingleUp",
             "TripleUp":
            return -90
        case "FortyFiveUp":
            return -45
        case "Flat":
            return 0
        case "FortyFiveDown":
            return 45
        case "DoubleDown",
             "SingleDown",
             "TripleDown":
            return 90
        default:
            return nil
        }
    }
}
