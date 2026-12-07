import SwiftUI
import FirredCore

/// Non-dismissable 880 × 640 sheet presenting the three-step onboarding wizard.
public struct OnboardingWizardView: View {
    @Environment(AppStore.self) private var appStore
    @State private var onboardingStore = OnboardingStore()

    public init() {}

    public var body: some View {

        VStack(spacing: 0) {
            // Logo Header
            HStack(spacing: 8) {
                Text("F")
                    .font(.system(size: 14, weight: .bold))
                    .frame(width: 28, height: 28)
                    .background(Color.accentColor)
                    .foregroundStyle(.black)
                    .cornerRadius(8)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Firred")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.primary)
                    Text("Private Decumulation Intelligence")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.secondary)
                }
                Spacer()
                // Air-gapped badge
                HStack(spacing: 4) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 9))
                    Text("100% Local · Zero Telemetry")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundStyle(StatusTone.positive.color)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(StatusTone.positive.color.opacity(0.1))
                .cornerRadius(6)
            }
            .padding(.horizontal, 28)
            .padding(.top, 20)
            .padding(.bottom, 12)

            Divider()
                .opacity(0.3)

            // Step Header
            StepHeaderView(currentStep: onboardingStore.currentStep)
                .padding(.horizontal, 28)
                .padding(.vertical, 12)

            // Step Content
            ScrollView {
                VStack {
                    switch onboardingStore.currentStep {
                    case .profile:
                        OnboardingStep1View(store: onboardingStore)
                    case .spending:
                        OnboardingStep2View(store: onboardingStore)
                    case .statements:
                        OnboardingStep3View(store: onboardingStore)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 8)
            }
            .frame(maxHeight: .infinity)

            Divider()
                .opacity(0.3)

            // Footer Navigation
            HStack {
                // Back button (not on step 1)
                if onboardingStore.currentStep != .profile {
                    Button(action: { onboardingStore.previousStep() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.primary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.05)))
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                if onboardingStore.currentStep == .statements {
                    // Skip for now
                    Button(action: {
                        onboardingStore.skipStatementsAndFinish(appStore: appStore)
                    }) {
                        Text("Skip for now")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.secondary)
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 12)
                    .disabled(onboardingStore.extractionPhase == .extracting)

                    // Finish
                    Button(action: {
                        Task {
                            await onboardingStore.finishOnboarding(appStore: appStore)
                        }
                    }) {
                        HStack(spacing: 4) {
                            if onboardingStore.extractionPhase == .extracting {
                                ProgressView()
                                    .controlSize(.small)
                                Text("Extracting…")
                            } else if onboardingStore.hasUnextractedFiles {
                                Image(systemName: "sparkles")
                                Text("Extract & Complete")
                            } else {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Complete Setup")
                            }
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Color.accentColor
                        )
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    .disabled(onboardingStore.extractionPhase == .extracting)
                } else {
                    // Next
                    Button(action: { onboardingStore.nextStep() }) {
                        HStack(spacing: 4) {
                            Text("Continue")
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            onboardingStore.canProceed()
                                ? Color.accentColor
                                : Color.secondary.opacity(0.3)
                        )
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    .disabled(!onboardingStore.canProceed())
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 14)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .frame(width: 880, height: 640)
    }
}
