import SwiftUI
import FirredCore

/// Header displaying progress indicator steps and current step title/subtitle.
public struct StepHeaderView: View {
    public let currentStep: OnboardingStep

    public init(currentStep: OnboardingStep) {
        self.currentStep = currentStep
    }

    public var body: some View {

        VStack(spacing: 12) {
            // Step Pill Indicator
            HStack(spacing: 8) {
                ForEach(OnboardingStep.allCases) { step in
                    HStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(circleColor(for: step))
                                .frame(width: 22, height: 22)
                            if step.rawValue < currentStep.rawValue {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                            } else {
                                Text("\(step.rawValue)")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(step == currentStep ? .white : Color.secondary)
                            }
                        }

                        Text(step.title)
                            .font(.system(size: 11, weight: step == currentStep ? .bold : .medium))
                            .foregroundStyle(step == currentStep ? Color.primary : Color.secondary)
                    }

                    if step.rawValue < OnboardingStep.allCases.count {
                        Rectangle()
                            .fill(step.rawValue < currentStep.rawValue ? Color.accentColor : Color(nsColor: .separatorColor))
                            .frame(height: 2)
                            .frame(maxWidth: 40)
                    }
                }
            }

            VStack(spacing: 4) {
                Text(currentStep.title)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color.primary)
                Text(currentStep.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    private func circleColor(for step: OnboardingStep) -> Color {
        if step.rawValue < currentStep.rawValue {
            return StatusTone.positive.color
        } else if step == currentStep {
            return Color.accentColor
        } else {
            return Color.secondary.opacity(0.2)
        }
    }
}
