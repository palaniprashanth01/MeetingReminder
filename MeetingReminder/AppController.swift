import Foundation
import AppKit
import Combine
import ServiceManagement

enum BannerPosition: String, CaseIterable, Identifiable {
    case top
    case middle
    case bottom

    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

// Central coordinator: owns the Apple Calendar service + poller, and triggers the airplane.
@MainActor
final class AppController: ObservableObject {
    @Published var hasAppleAccess: Bool = false
    @Published var nextMeetingText: String = "No upcoming meetings"
    @Published var flightDuration: Double {
        didSet { UserDefaults.standard.set(flightDuration, forKey: "flightDuration") }
    }
    @Published var reminderMinutesBefore: Int {
        didSet {
            reminderMinutesBefore = min(max(reminderMinutesBefore, 1), 15)
            UserDefaults.standard.set(reminderMinutesBefore, forKey: "reminderMinutesBefore")
            poller?.alertMinutesBefore = reminderMinutesBefore
        }
    }
    @Published var reminderRepeatCount: Int {
        didSet {
            reminderRepeatCount = min(max(reminderRepeatCount, 1), 5)
            UserDefaults.standard.set(reminderRepeatCount, forKey: "reminderRepeatCount")
            poller?.maxAlertsPerEvent = reminderRepeatCount
        }
    }
    @Published var repeatInterval: Double {
        didSet {
            repeatInterval = min(max(repeatInterval, 30), 120)
            UserDefaults.standard.set(repeatInterval, forKey: "repeatInterval")
            poller?.repeatInterval = repeatInterval
        }
    }
    @Published var bannerPosition: BannerPosition {
        didSet { UserDefaults.standard.set(bannerPosition.rawValue, forKey: "bannerPosition") }
    }
    @Published var soundEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: "soundEnabled") }
    }
    @Published var launchAtLoginEnabled: Bool = SMAppService.mainApp.status == .enabled {
        didSet { setLaunchAtLogin(launchAtLoginEnabled) }
    }

    /// Preset speeds (seconds for the plane to cross the screen).
    static let slowSpeed:   Double = 34
    static let normalSpeed: Double = 24
    static let fastSpeed:   Double = 16

    private let appleService = AppleCalendarService()
    private var poller: CalendarPoller?
    private var overlayWindows: [AirplaneOverlayWindow] = []

    init() {
        let saved = UserDefaults.standard.double(forKey: "flightDuration")
        self.flightDuration = saved > 0 ? saved : Self.normalSpeed
        let savedMinutes = UserDefaults.standard.integer(forKey: "reminderMinutesBefore")
        self.reminderMinutesBefore = savedMinutes > 0 ? min(savedMinutes, 15) : 5
        let savedRepeatCount = UserDefaults.standard.integer(forKey: "reminderRepeatCount")
        self.reminderRepeatCount = savedRepeatCount > 0 ? min(savedRepeatCount, 5) : 1
        let savedRepeatInterval = UserDefaults.standard.double(forKey: "repeatInterval")
        self.repeatInterval = savedRepeatInterval > 0 ? min(max(savedRepeatInterval, 30), 120) : 60
        let savedPosition = UserDefaults.standard.string(forKey: "bannerPosition")
        self.bannerPosition = BannerPosition(rawValue: savedPosition ?? "") ?? .middle
        if UserDefaults.standard.object(forKey: "soundEnabled") == nil {
            self.soundEnabled = false
        } else {
            self.soundEnabled = UserDefaults.standard.bool(forKey: "soundEnabled")
        }

        hasAppleAccess = appleService.hasAccess
        startPollingIfReady()
    }

    // MARK: Public

    func requestAppleAccess() {
        Task {
            let granted = await appleService.requestAccess()
            await MainActor.run {
                self.hasAppleAccess = granted
                self.startPollingIfReady()
            }
        }
    }

    /// Manual trigger — shows the airplane immediately with a fake meeting.
    func testAirplane() {
        let fake = CalendarEvent(
            id:        UUID().uuidString,
            title:     "Test Meeting",
            startDate: Date().addingTimeInterval(TimeInterval(reminderMinutesBefore * 60)),
            endDate:   Date().addingTimeInterval(1800)
        )
        showAirplane(for: fake, minutesUntil: reminderMinutesBefore)
    }

    // MARK: Private

    private func startPollingIfReady() {
        poller?.stop()
        poller = nil
        guard hasAppleAccess else { return }

        let p = CalendarPoller(service: appleService)
        p.maxAlertsPerEvent = reminderRepeatCount
        p.alertMinutesBefore = reminderMinutesBefore
        p.repeatInterval = repeatInterval
        p.onMeetingSoon = { [weak self] event, minutes in
            self?.showAirplane(for: event, minutesUntil: minutes)
        }
        p.onNextEventChanged = { [weak self] event in
            self?.updateNextMeeting(event)
        }
        p.start()
        poller = p
    }

    private func showAirplane(for event: CalendarEvent, minutesUntil: Int) {
        let duration = flightDuration
        let position = bannerPosition
        let shouldPlaySound = soundEnabled
        DispatchQueue.main.async {
            if shouldPlaySound {
                NSSound(named: "Glass")?.play()
            }
            let window = AirplaneOverlayWindow(
                meetingTitle:   event.title,
                minutesUntil:   minutesUntil,
                flightDuration: duration,
                bannerPosition: position
            )
            window.makeKeyAndOrderFront(nil)
            self.overlayWindows.append(window)

            // Release shortly after the animation finishes (fade-out is 0.6s)
            DispatchQueue.main.asyncAfter(deadline: .now() + duration + 1.5) {
                self.overlayWindows.removeAll { $0 === window }
                window.close()
            }
        }
    }

    private func updateNextMeeting(_ event: CalendarEvent?) {
        guard let event else {
            nextMeetingText = "No upcoming meetings"
            return
        }

        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        nextMeetingText = "Next: \(event.title) at \(formatter.string(from: event.startDate))"
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLoginEnabled = SMAppService.mainApp.status == .enabled
        }
    }
}
