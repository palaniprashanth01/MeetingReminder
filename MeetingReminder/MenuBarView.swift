import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject var controller: AppController

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if controller.hasAppleAccess {
                Label("Calendar connected", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                Button {
                    controller.requestAppleAccess()
                } label: {
                    Label("Grant Calendar access", systemImage: "calendar")
                        .font(.system(size: 14, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
                .controlSize(.large)
            }

            Divider()

            Text(controller.nextMeetingText)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            // Speed picker — how long the plane takes to cross the screen
            VStack(alignment: .leading, spacing: 4) {
                Text("Plane speed")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Picker("Plane speed", selection: $controller.flightDuration) {
                    Text("Slow").tag(AppController.slowSpeed)
                    Text("Normal").tag(AppController.normalSpeed)
                    Text("Fast").tag(AppController.fastSpeed)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                Text("Remind before")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Picker("Remind before", selection: $controller.reminderMinutesBefore) {
                    Text("1m").tag(1)
                    Text("3m").tag(3)
                    Text("5m").tag(5)
                    Text("10m").tag(10)
                    Text("15m").tag(15)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text("Reminder repeats")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Stepper(value: $controller.reminderRepeatCount, in: 1...5) {
                    Text("\(controller.reminderRepeatCount) time\(controller.reminderRepeatCount == 1 ? "" : "s")")
                        .font(.system(size: 13, weight: .medium))
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Repeat spacing")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Picker("Repeat spacing", selection: $controller.repeatInterval) {
                    Text("30s").tag(30.0)
                    Text("1m").tag(60.0)
                    Text("2m").tag(120.0)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                Text("Banner position")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Picker("Banner position", selection: $controller.bannerPosition) {
                    ForEach(BannerPosition.allCases) { position in
                        Text(position.label).tag(position)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Divider()

            Toggle(isOn: $controller.soundEnabled) {
                Label("Sound", systemImage: controller.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
            }
            .toggleStyle(.switch)

            Toggle(isOn: $controller.launchAtLoginEnabled) {
                Label("Launch at login", systemImage: "poweron")
            }
            .toggleStyle(.switch)

            Divider()

            Button {
                controller.testAirplane()
            } label: {
                Label("Test airplane", systemImage: "airplane")
            }
            .buttonStyle(MenuActionButtonStyle(tint: .blue))

            Divider()

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Label("Quit MeetingReminder", systemImage: "power")
            }
            .buttonStyle(MenuActionButtonStyle(tint: .red))
        }
        .padding(14)
        .frame(width: 280)
    }
}

private struct MenuActionButtonStyle: ButtonStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 9)
            .padding(.horizontal, 10)
            .foregroundStyle(configuration.isPressed ? .white : .primary)
            .background(
                RoundedRectangle(cornerRadius: 7)
                    .fill(configuration.isPressed ? tint : tint.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7)
                    .stroke(tint.opacity(configuration.isPressed ? 0.9 : 0.25), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}
