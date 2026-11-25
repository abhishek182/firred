import SwiftUI
import FirredCore

/// Header displaying progress indicator steps and current step title/subtitle.
public struct StepHeaderView: View {
    public let currentStep: OnboardingStep
    @Environment(\.colorScheme) var colorScheme

    public init(currentStep: OnboardingStep) {
        self.currentStep = currentStep
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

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
                                    .foregroundStyle(step == currentStep ? .white : theme.textSecondary)
                            }
                        }

                        Text(step.title)
                            .font(.system(size: 11, weight: step == currentStep ? .bold : .medium))
                            .foregroundStyle(step == currentStep ? theme.textPrimary : theme.textSecondary)
                    }

                    if step.rawValue < OnboardingStep.allCases.count {
                        Rectangle()
                            .fill(step.rawValue < currentStep.rawValue ? Color.amber : theme.cardBorder)
                            .frame(height: 2)
                            .frame(maxWidth: 40)
                    }
                }
            }

            VStack(spacing: 4) {
                Text(currentStep.title)
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(theme.textPrimary)
                Text(currentStep.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(theme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    private func circleColor(for step: OnboardingStep) -> Color {
        if step.rawValue < currentStep.rawValue {
            return Color.emerald
        } else if step == currentStep {
            return Color.amber
        } else {
            return Color.secondary.opacity(0.2)
        }
    }
}
