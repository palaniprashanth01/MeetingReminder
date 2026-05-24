import Foundation

@MainActor
final class CalendarPoller {
    var onMeetingSoon: ((CalendarEvent, Int) -> Void)?
    var onNextEventChanged: ((CalendarEvent?) -> Void)?
    var alertMinutesBefore: Int = 5
    var maxAlertsPerEvent: Int = 1
    var repeatInterval: TimeInterval = 60

    private let service: any CalendarSourceProvider
    private var timer: Timer?
    private let pollInterval: TimeInterval = 30
    private let lookAhead: TimeInterval = 12 * 60 * 60
    // Persists across poll cycles so each meeting only fires the selected number of times.
    private var notifications: [String: NotificationState] = [:]

    private struct NotificationState {
        var count: Int
        var lastShownAt: Date
    }

    init(service: any CalendarSourceProvider) {
        self.service = service
    }

    func start() {
        poll()
        timer = Timer.scheduledTimer(withTimeInterval: pollInterval, repeats: true) { _ in
            DispatchQueue.main.async { [weak self] in self?.poll() }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: Private

    private func poll() {
        Task {
            guard let events = try? await service.fetchUpcomingEvents(lookAhead: lookAhead) else { return }

            let now = Date()
            let upcomingEvents = events
                .filter { $0.startDate > now }
                .sorted { $0.startDate < $1.startDate }
            onNextEventChanged?(upcomingEvents.first)

            for event in upcomingEvents {
                let secondsUntilStart = event.startDate.timeIntervalSince(now)
                let minutes = Int(secondsUntilStart / 60)
                let alertTime = event.startDate.addingTimeInterval(TimeInterval(-alertMinutesBefore * 60))
                let secondsSinceAlertTime = now.timeIntervalSince(alertTime)
                let state = notifications[event.id]

                guard secondsSinceAlertTime >= 0,
                      secondsUntilStart > 0,
                      secondsSinceAlertTime <= TimeInterval(max(alertMinutesBefore, 1) * 60),
                      (state?.count ?? 0) < maxAlertsPerEvent else { continue }

                if let state, now.timeIntervalSince(state.lastShownAt) < repeatInterval {
                    continue
                }

                notifications[event.id] = NotificationState(
                    count: (state?.count ?? 0) + 1,
                    lastShownAt: now
                )
                onMeetingSoon?(event, minutes)
            }
        }
    }
}
