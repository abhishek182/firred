import SwiftUI
import FirredCore

/// Animated extraction progress indicator during statement parsing.
public struct ExtractionProgressView: View {
    public let progress: Double
    public let statusText: String

    public init(progress: Double, statusText: String) {
        self.progress = progress
        self.statusText = statusText
    }

    public var body: some View {

        VStack(spacing: 16) {
            // Animated icon
            ZStack {
                Circle()
                    .stroke(Color(nsColor: .separatorColor), lineWidth: 3)
                    .frame(width: 56, height: 56)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        Color.accentColor,
                        style: StrokeStyle(lineWidth: 3, lineCap: .round)
                    )
                    .frame(width: 56, height: 56)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.3), value: progress)

                Image(systemName: progress < 1.0 ? "doc.text.magnifyingglass" : "checkmark.circle.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(progress < 1.0 ? Color.accentColor : StatusTone.positive.color)
            }

            // Progress percentage
            Text("\(Int(progress * 100))%")
                .font(.system(size: 24, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.primary)
                .contentTransition(.numericText())
                .animation(.easeInOut, value: Int(progress * 100))

            // Status text
            Text(statusText)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.secondary)
                .multilineTextAlignment(.center)

            // Pipeline stage indicator
            HStack(spacing: 12) {
                PipelineStageView(
                    label: "Parse",
                    isActive: progress > 0 && progress < 0.5,
                    isComplete: progress >= 0.5
                )
                Image(systemName: "arrow.right")
                    .font(.system(size: 9))
                    .foregroundStyle(Color.secondary)

                PipelineStageView(
                    label: "Gemma AI",
                    isActive: progress >= 0.5 && progress < 0.85,
                    isComplete: progress >= 0.85
                )
                Image(systemName: "arrow.right")
                    .font(.system(size: 9))
                    .foregroundStyle(Color.secondary)

                PipelineStageView(
                    label: "Classify",
                    isActive: progress >= 0.85 && progress < 1.0,
                    isComplete: progress >= 1.0
                )
            }
        }
        .frame(maxWidth: .infinity)
        .padding(32)
    }
}

struct PipelineStageView: View {
    let label: String
    let isActive: Bool
    let isComplete: Bool

    var body: some View {

        HStack(spacing: 4) {
            Circle()
                .fill(isComplete ? StatusTone.positive.color : (isActive ? Color.accentColor : Color(nsColor: .separatorColor)))
                .frame(width: 6, height: 6)

            Text(label)
                .font(.system(size: 10, weight: isActive || isComplete ? .bold : .medium))
                .foregroundStyle(isComplete ? StatusTone.positive.color : (isActive ? Color.accentColor : Color.secondary))
        }
    }
}
