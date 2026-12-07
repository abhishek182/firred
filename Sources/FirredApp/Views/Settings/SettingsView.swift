import SwiftUI
import FirredCore

public struct SettingsView: View {
    @Environment(\.colorScheme) var colorScheme
    @Environment(AppStore.self) private var store

    public init() {}

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Settings & Preferences")
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(theme.textPrimary)
                    Text("Local encrypted vault parameters and security options")
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }

                // APPEARANCE & THEME
                VStack(alignment: .leading, spacing: 12) {
                    Text("APPEARANCE MODE")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)

                    HStack(spacing: 12) {
                        ThemeOptionButton(
                            title: "System",
                            icon: "circle.lefthalf.filled",
                            isSelected: store.appTheme == .system
                        ) {
                            store.appTheme = .system
                        }
                        ThemeOptionButton(
                            title: "Dark Obsidian",
                            icon: "moon.fill",
                            isSelected: store.appTheme == .dark
                        ) {
                            store.appTheme = .dark
                        }
                        ThemeOptionButton(
                            title: "Light Titanium",
                            icon: "sun.max.fill",
                            isSelected: store.appTheme == .light
                        ) {
                            store.appTheme = .light
                        }
                    }
                }
                .padding(20)
                .tactile3DCard()

                // MONTHLY CHECK-IN REMINDER
                VStack(alignment: .leading, spacing: 12) {
                    Text("MONTHLY CHECK-IN REMINDER")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)

                    Toggle(
                        "Remind me monthly to upload savings bank statements",
                        isOn: Binding(
                            get: { store.profile.isMonthlyReminderEnabled },
                            set: { newValue in
                                var updated = store.profile
                                updated.isMonthlyReminderEnabled = newValue
                                store.updateProfile(updated)
                                Task {
                                    await ReminderService.shared.syncMonthlyReminder(
                                        enabled: updated.isMonthlyReminderEnabled,
                                        dayOfMonth: updated.monthlyCheckInDay
                                    )
                                }
                            }
                        )
                    )

                    if store.profile.isMonthlyReminderEnabled {
                        Stepper(
                            "Reminder Day of Month: \(store.profile.monthlyCheckInDay) (10:00 AM local)",
                            value: Binding(
                                get: { store.profile.monthlyCheckInDay },
                                set: { newDay in
                                    var updated = store.profile
                                    updated.monthlyCheckInDay = newDay
                                    store.updateProfile(updated)
                                    Task {
                                        await ReminderService.shared.syncMonthlyReminder(
                                            enabled: updated.isMonthlyReminderEnabled,
                                            dayOfMonth: updated.monthlyCheckInDay
                                        )
                                    }
                                }
                            ),
                            in: 1...28
                        )
                        .font(.caption)
                    }
                }
                .padding(20)
                .tactile3DCard()

                // MONTHLY CHECK-IN REMINDER
                VStack(alignment: .leading, spacing: 12) {
                    Text("MONTHLY CASHFLOW CHECK-IN REMINDER")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)

                    Toggle("Remind me to upload savings bank statements every month", isOn: Binding(
                        get: { store.profile.isMonthlyReminderEnabled },
                        set: { newVal in
                            var updated = store.profile
                            updated.isMonthlyReminderEnabled = newVal
                            store.updateProfile(updated)
                            Task {
                                await ReminderService.shared.syncMonthlyReminder(
                                    enabled: updated.isMonthlyReminderEnabled,
                                    dayOfMonth: updated.monthlyCheckInDay
                                )
                            }
                        }
                    ))
                    .font(.system(size: 13, weight: .medium))

                    if store.profile.isMonthlyReminderEnabled {
                        HStack {
                            Text("Day of month:")
                                .font(.caption)
                                .foregroundStyle(theme.textSecondary)
                            Picker("", selection: Binding(
                                get: { store.profile.monthlyCheckInDay },
                                set: { newDay in
                                    var updated = store.profile
                                    updated.monthlyCheckInDay = newDay
                                    store.updateProfile(updated)
                                    Task {
                                        await ReminderService.shared.syncMonthlyReminder(
                                            enabled: updated.isMonthlyReminderEnabled,
                                            dayOfMonth: updated.monthlyCheckInDay
                                        )
                                    }
                                }
                            )) {
                                ForEach(1...28, id: \.self) { day in
                                    Text("Day \(day)").tag(day)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 110)

                            Text("(at 10:00 AM local notification)")
                                .font(.caption2)
                                .foregroundStyle(theme.textSecondary)
                        }
                    }
                }
                .padding(20)
                .tactile3DCard()

                // LOCAL STORAGE LOCATION
                VStack(alignment: .leading, spacing: 12) {
                    Text("LOCAL STORAGE LOCATION")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)

                    Text("~/Library/Application Support/Firred/firred.store")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(theme.textPrimary)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .insetPanel()

                    HStack(spacing: 12) {
                        Button(action: {}) {
                            HStack(spacing: 6) {
                                Image(systemName: "square.and.arrow.up")
                                Text("Export Encrypted Backup JSON")
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(theme.textPrimary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .tactile3DCard()

                        Button(action: {
                            store.resetAllData()
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.counterclockwise")
                                Text("Reset Data & Rerun Onboarding")
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(ThemeTokens.roseAccent)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .tactile3DCard()
                    }
                }
                .padding(20)
                .tactile3DCard()
            }
            .padding(28)
        }
    }
}

public struct ThemeOptionButton: View {
    public let title: String
    public let icon: String
    public let isSelected: Bool
    public let action: () -> Void
    @Environment(\.colorScheme) var colorScheme

    public init(title: String, icon: String, isSelected: Bool, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.system(size: 11, weight: isSelected ? .bold : .medium))
            .foregroundStyle(isSelected ? Color.amber : theme.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .insetPanel()
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.amber : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }
}
