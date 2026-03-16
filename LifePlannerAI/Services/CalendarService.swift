import EventKit
import Foundation

enum CalendarPermissionState: Equatable {
    case notDetermined
    case authorized
    case denied
    case restricted
    case writeOnly
    case unknown
}

enum CalendarServiceError: LocalizedError {
    case accessDenied
    case restricted
    case unavailable

    var errorDescription: String? {
        switch self {
        case .accessDenied:
            return "Calendar access is denied. You can enable it in Settings."
        case .restricted:
            return "Calendar access is restricted on this device."
        case .unavailable:
            return "Calendar service is currently unavailable."
        }
    }
}

protocol CalendarServiceProtocol {
    func authorizationStatus() -> CalendarPermissionState
    func requestAccess() async -> CalendarPermissionState
    func fetchEvents(for date: Date) async throws -> [EKEvent]
    func fetchTodayEvents() async throws -> [EKEvent]
    func detectFreeTimeBlocks(on date: Date, events: [EKEvent], workingHours: ClosedRange<Int>) -> [FreeBlock]
    func writeScheduledTaskToCalendar(_ scheduledTask: ScheduledTask, notes: String?) async throws
}

final class EventKitCalendarService: CalendarServiceProtocol {
    private let store = EKEventStore()

    func authorizationStatus() -> CalendarPermissionState {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .notDetermined: return .notDetermined
        case .fullAccess: return .authorized
        case .writeOnly: return .writeOnly
        case .denied: return .denied
        case .restricted: return .restricted
        @unknown default: return .unknown
        }
    }

    func requestAccess() async -> CalendarPermissionState {
        let status = authorizationStatus()
        if status == .authorized || status == .writeOnly || status == .denied || status == .restricted {
            return status
        }

        do {
            _ = try await store.requestFullAccessToEvents()
            return authorizationStatus()
        } catch {
            return .denied
        }
    }

    func fetchTodayEvents() async throws -> [EKEvent] {
        try await fetchEvents(for: .now)
    }

    func fetchEvents(for date: Date) async throws -> [EKEvent] {
        let status = authorizationStatus()

        switch status {
        case .authorized:
            break
        case .notDetermined:
            let newStatus = await requestAccess()
            guard newStatus == .authorized else {
                throw permissionError(from: newStatus)
            }
        case .writeOnly, .denied, .restricted, .unknown:
            throw permissionError(from: status)
        }

        let start = Calendar.current.startOfDay(for: date)
        guard let end = Calendar.current.date(byAdding: .day, value: 1, to: start) else { return [] }

        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        return store.events(matching: predicate).sorted { $0.startDate < $1.startDate }
    }

    func detectFreeTimeBlocks(on date: Date, events: [EKEvent], workingHours: ClosedRange<Int> = 7...22) -> [FreeBlock] {
        let calendar = Calendar.current
        let dayStart = calendar.date(bySettingHour: workingHours.lowerBound, minute: 0, second: 0, of: date) ?? calendar.startOfDay(for: date)
        let dayEnd = calendar.date(bySettingHour: workingHours.upperBound, minute: 0, second: 0, of: date) ?? date

        let relevant = events
            .filter { $0.endDate > dayStart && $0.startDate < dayEnd }
            .map { (max($0.startDate, dayStart), min($0.endDate, dayEnd)) }
            .sorted { $0.0 < $1.0 }

        var mergedBusy: [(Date, Date)] = []
        for item in relevant {
            guard let last = mergedBusy.last else {
                mergedBusy.append(item)
                continue
            }
            if item.0 <= last.1 {
                mergedBusy[mergedBusy.count - 1] = (last.0, max(last.1, item.1))
            } else {
                mergedBusy.append(item)
            }
        }

        var freeBlocks: [FreeBlock] = []
        var cursor = dayStart

        for busy in mergedBusy {
            if busy.0 > cursor {
                freeBlocks.append(FreeBlock(startTime: cursor, endTime: busy.0))
            }
            cursor = max(cursor, busy.1)
            if cursor >= dayEnd { break }
        }

        if cursor < dayEnd {
            freeBlocks.append(FreeBlock(startTime: cursor, endTime: dayEnd))
        }

        return freeBlocks.filter { $0.durationMinutes >= 15 }
    }

    func writeScheduledTaskToCalendar(_ scheduledTask: ScheduledTask, notes: String? = nil) async throws {
        let status = authorizationStatus()

        if status != .authorized && status != .writeOnly {
            let requested = await requestAccess()
            guard requested == .authorized || requested == .writeOnly else {
                throw permissionError(from: requested)
            }
        }

        let event = EKEvent(eventStore: store)
        event.title = "LifePlannerAI: \(scheduledTask.task.title)"
        event.startDate = scheduledTask.startTime
        event.endDate = scheduledTask.endTime
        event.notes = notes
        event.calendar = store.defaultCalendarForNewEvents

        guard event.calendar != nil else {
            throw CalendarServiceError.unavailable
        }

        try store.save(event, span: .thisEvent, commit: true)
    }

    private func permissionError(from status: CalendarPermissionState) -> CalendarServiceError {
        switch status {
        case .restricted: return .restricted
        case .authorized, .writeOnly, .notDetermined, .unknown, .denied:
            return .accessDenied
        }
    }
}
