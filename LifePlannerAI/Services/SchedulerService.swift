import EventKit
import Foundation

struct FreeBlock: Identifiable, Hashable {
    let id = UUID()
    let startTime: Date
    let endTime: Date

    var durationMinutes: Int {
        Int(endTime.timeIntervalSince(startTime) / 60)
    }
}

struct ScheduledTask: Identifiable {
    let id = UUID()
    let task: PlannerTask
    let startTime: Date
    let endTime: Date

    var durationMinutes: Int {
        Int(endTime.timeIntervalSince(startTime) / 60)
    }
}

struct ScheduledWorkout: Identifiable {
    let id = UUID()
    let workout: WorkoutVideo
    let startTime: Date
    let endTime: Date
    let cyclePhase: MenstrualCyclePhase
}

struct DailyPlan {
    let scheduledTasks: [ScheduledTask]
    let scheduledWorkout: ScheduledWorkout?
    let freeBlocks: [FreeBlock]
}

protocol SchedulerServiceProtocol {
    func detectFreeTimeBlocks(on date: Date, events: [EKEvent]) -> [FreeBlock]
    func estimatedEnergy(morningEnergy: Int, at date: Date) -> Int

    func generateDailyPlan(
        morningEnergy: Int,
        tasks: [PlannerTask],
        events: [EKEvent],
        workouts: [WorkoutVideo],
        date: Date,
        cycleRecord: MenstrualCycleRecord?,
        habitProfile: UserHabitProfile?
    ) -> DailyPlan

    func generateDailyPlan(
        morningEnergy: Int,
        tasks: [PlannerTask],
        freeBlocks: [FreeBlock],
        workouts: [WorkoutVideo],
        date: Date,
        cycleRecord: MenstrualCycleRecord?,
        habitProfile: UserHabitProfile?
    ) -> DailyPlan

    // Backward compatible wrapper used by existing Home flow.
    func generateDailySchedule(
        morningEnergy: Int,
        tasks: [PlannerTask],
        events: [EKEvent],
        date: Date,
        habitProfile: UserHabitProfile?
    ) -> [ScheduledTask]
}

final class SchedulerService: SchedulerServiceProtocol {
    func generateDailyPlan(
        morningEnergy: Int,
        tasks: [PlannerTask],
        freeBlocks: [FreeBlock],
        workouts: [WorkoutVideo],
        date: Date = .now,
        cycleRecord: MenstrualCycleRecord?,
        habitProfile: UserHabitProfile?
    ) -> DailyPlan {
        let scheduledTasks = scheduleTasks(
            in: freeBlocks,
            morningEnergy: morningEnergy,
            tasks: tasks,
            referenceDate: date,
            habitProfile: habitProfile
        )

        let workout = scheduleWorkout(
            in: freeBlocks,
            scheduledTasks: scheduledTasks,
            morningEnergy: morningEnergy,
            workouts: workouts,
            date: date,
            cycleRecord: cycleRecord,
            habitProfile: habitProfile
        )

        let remainingFreeBlocks = calculateRemainingFreeBlocks(
            initialBlocks: freeBlocks,
            scheduledTasks: scheduledTasks,
            scheduledWorkout: workout
        )

        return DailyPlan(
            scheduledTasks: scheduledTasks,
            scheduledWorkout: workout,
            freeBlocks: remainingFreeBlocks
        )
    }

    func generateDailyPlan(
        morningEnergy: Int,
        tasks: [PlannerTask],
        events: [EKEvent],
        workouts: [WorkoutVideo],
        date: Date = .now,
        cycleRecord: MenstrualCycleRecord?,
        habitProfile: UserHabitProfile?
    ) -> DailyPlan {
        let dayFreeBlocks = detectFreeTimeBlocks(on: date, events: events)
        return generateDailyPlan(
            morningEnergy: morningEnergy,
            tasks: tasks,
            freeBlocks: dayFreeBlocks,
            workouts: workouts,
            date: date,
            cycleRecord: cycleRecord,
            habitProfile: habitProfile
        )
    }

    func generateDailySchedule(
        morningEnergy: Int,
        tasks: [PlannerTask],
        events: [EKEvent],
        date: Date = .now,
        habitProfile: UserHabitProfile?
    ) -> [ScheduledTask] {
        generateDailyPlan(
            morningEnergy: morningEnergy,
            tasks: tasks,
            events: events,
            workouts: [],
            date: date,
            cycleRecord: nil,
            habitProfile: habitProfile
        ).scheduledTasks
    }

    // MARK: - Step 1: Free blocks

    func detectFreeTimeBlocks(on date: Date, events: [EKEvent]) -> [FreeBlock] {
        let calendar = Calendar.current
        let dayStart = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: date) ?? calendar.startOfDay(for: date)
        let dayEnd = calendar.date(bySettingHour: 22, minute: 0, second: 0, of: date) ?? date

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

    // MARK: - Step 2: Energy model

    func estimatedEnergy(morningEnergy: Int, at date: Date) -> Int {
        let boundedMorningEnergy = max(1, min(morningEnergy, 5))
        let hour = Calendar.current.component(.hour, from: date)

        let decay: Int
        switch hour {
        case 8..<11: decay = 0
        case 11..<14: decay = 1
        case 14..<17: decay = 2
        case 17..<20: decay = 3
        default: decay = 4
        }

        return max(1, boundedMorningEnergy - decay)
    }

    // MARK: - Step 3/4: Task scoring + matching

    private func scheduleTasks(
        in freeBlocks: [FreeBlock],
        morningEnergy: Int,
        tasks: [PlannerTask],
        referenceDate: Date,
        habitProfile: UserHabitProfile?
    ) -> [ScheduledTask] {
        var unscheduled = tasks.filter { !$0.isCompleted }
        var scheduled: [ScheduledTask] = []

        for block in freeBlocks {
            let blockEnergy = estimatedEnergy(morningEnergy: morningEnergy, at: block.startTime)
            let eligible = unscheduled
                .filter { $0.estimatedDurationMinutes <= block.durationMinutes }
                .filter { $0.energyRequired <= blockEnergy }

            guard !eligible.isEmpty else { continue }

            let scored = eligible
                .map { ($0, taskPriorityScore(task: $0, referenceDate: referenceDate, slotStart: block.startTime, habitProfile: habitProfile)) }
                .sorted { $0.1 > $1.1 }

            guard let best = scored.first?.0 else { continue }
            unscheduled.removeAll(where: { $0.persistentModelID == best.persistentModelID })

            let taskEnd = min(
                block.endTime,
                Calendar.current.date(byAdding: .minute, value: best.estimatedDurationMinutes, to: block.startTime) ?? block.endTime
            )

            scheduled.append(
                ScheduledTask(task: best, startTime: block.startTime, endTime: taskEnd)
            )
        }

        return scheduled.sorted { $0.startTime < $1.startTime }
    }

    private func taskPriorityScore(
        task: PlannerTask,
        referenceDate: Date,
        slotStart: Date,
        habitProfile: UserHabitProfile?
    ) -> Double {
        let priorityValue = Double(task.priority)
        let deadlineUrgency = deadlineUrgencyScore(task: task, referenceDate: referenceDate)
        let milestoneWeight = milestoneWeightScore(task: task, referenceDate: referenceDate)
        let habitPreferenceWeight = habitPreferenceScore(task: task, slotStart: slotStart, habitProfile: habitProfile)

        // Requested formula style:
        // (priority * 3) + (deadlineUrgency * 2) + milestoneWeight + habitPreferenceWeight
        return (priorityValue * 3.0) + (deadlineUrgency * 2.0) + milestoneWeight + habitPreferenceWeight
    }

    private func deadlineUrgencyScore(task: PlannerTask, referenceDate: Date) -> Double {
        guard let deadline = task.deadline else { return 0 }
        let days = Calendar.current.dateComponents([.day], from: referenceDate, to: deadline).day ?? 999
        switch days {
        case ..<0: return 6
        case 0: return 5
        case 1: return 4
        case 2...3: return 3
        case 4...7: return 2
        default: return 0
        }
    }

    private func milestoneWeightScore(task: PlannerTask, referenceDate: Date) -> Double {
        guard let milestone = task.relatedMilestone else { return 0 }
        let days = Calendar.current.dateComponents([.day], from: referenceDate, to: milestone.deadline).day ?? 999
        switch days {
        case ..<0: return 5
        case 0...2: return 4
        case 3...7: return 3
        default: return 2
        }
    }

    private func habitPreferenceScore(task: PlannerTask, slotStart: Date, habitProfile: UserHabitProfile?) -> Double {
        guard let habitProfile else { return 0 }

        let hour = Calendar.current.component(.hour, from: slotStart)

        let focusMatch = habitProfile.preferredFocusHours.contains(hour) ? 2.0 : 0.0
        let categoryHours = habitProfile.categoryTimePreference[task.category] ?? []
        let categoryMatch = categoryHours.contains(hour) ? 2.0 : 0.0

        // Deep-work heuristic: high-energy tasks should be morning when possible.
        let deepWorkMorningBonus = (task.energyRequired >= 4 && hour < 12) ? 1.5 : 0.0

        return focusMatch + categoryMatch + deepWorkMorningBonus
    }

    // MARK: - Step 5: Workout scheduling

    private func scheduleWorkout(
        in freeBlocks: [FreeBlock],
        scheduledTasks: [ScheduledTask],
        morningEnergy: Int,
        workouts: [WorkoutVideo],
        date: Date,
        cycleRecord: MenstrualCycleRecord?,
        habitProfile: UserHabitProfile?
    ) -> ScheduledWorkout? {
        guard !workouts.isEmpty else { return nil }

        let phase = cycleRecord?.phase(on: date) ?? .follicular
        let candidateBlocks = calculateRemainingFreeBlocks(initialBlocks: freeBlocks, scheduledTasks: scheduledTasks, scheduledWorkout: nil)

        var bestCandidate: (ScheduledWorkout, Double)?

        for block in candidateBlocks {
            let blockEnergy = estimatedEnergy(morningEnergy: morningEnergy, at: block.startTime)

            for workout in workouts where workout.durationMinutes <= block.durationMinutes {
                guard workout.energyRequired <= blockEnergy else { continue }

                let score = workoutScore(
                    workout: workout,
                    slotStart: block.startTime,
                    estimatedEnergy: blockEnergy,
                    cyclePhase: phase,
                    habitProfile: habitProfile
                )

                let end = min(
                    block.endTime,
                    Calendar.current.date(byAdding: .minute, value: workout.durationMinutes, to: block.startTime) ?? block.endTime
                )

                let session = ScheduledWorkout(
                    workout: workout,
                    startTime: block.startTime,
                    endTime: end,
                    cyclePhase: phase
                )

                if let existing = bestCandidate {
                    if score > existing.1 { bestCandidate = (session, score) }
                } else {
                    bestCandidate = (session, score)
                }
            }
        }

        return bestCandidate?.0
    }

    private func workoutScore(
        workout: WorkoutVideo,
        slotStart: Date,
        estimatedEnergy: Int,
        cyclePhase: MenstrualCyclePhase,
        habitProfile: UserHabitProfile?
    ) -> Double {
        let intensityTarget: Int
        switch cyclePhase {
        case .menstrual:
            intensityTarget = 2
        case .follicular:
            intensityTarget = 4
        case .ovulation:
            intensityTarget = 5
        case .luteal:
            intensityTarget = 3
        }

        let intensityFit = Double(max(0, 5 - abs(workout.difficultyLevel - intensityTarget))) * 2.0
        let energyFit = Double(max(0, 5 - abs(workout.energyRequired - estimatedEnergy))) * 1.5

        let adaptiveBonus: Double = {
            guard let habitProfile else { return 0 }
            let hour = Calendar.current.component(.hour, from: slotStart)
            return habitProfile.preferredWorkoutHours.contains(hour) ? 2.0 : 0.0
        }()

        return intensityFit + energyFit + adaptiveBonus
    }

    // MARK: - Remaining free time

    private func calculateRemainingFreeBlocks(
        initialBlocks: [FreeBlock],
        scheduledTasks: [ScheduledTask],
        scheduledWorkout: ScheduledWorkout?
    ) -> [FreeBlock] {
        let occupied: [(Date, Date)] = {
            var items = scheduledTasks.map { ($0.startTime, $0.endTime) }
            if let workout = scheduledWorkout {
                items.append((workout.startTime, workout.endTime))
            }
            return items.sorted { $0.0 < $1.0 }
        }()

        guard !occupied.isEmpty else { return initialBlocks }

        var result: [FreeBlock] = []

        for block in initialBlocks {
            var segments: [(Date, Date)] = [(block.startTime, block.endTime)]

            for (occStart, occEnd) in occupied {
                var next: [(Date, Date)] = []
                for (segStart, segEnd) in segments {
                    if occEnd <= segStart || occStart >= segEnd {
                        next.append((segStart, segEnd))
                        continue
                    }
                    if occStart > segStart {
                        next.append((segStart, occStart))
                    }
                    if occEnd < segEnd {
                        next.append((occEnd, segEnd))
                    }
                }
                segments = next
                if segments.isEmpty { break }
            }

            result.append(contentsOf: segments.map { FreeBlock(startTime: $0.0, endTime: $0.1) })
        }

        return result.filter { $0.durationMinutes >= 15 }.sorted { $0.startTime < $1.startTime }
    }
}
