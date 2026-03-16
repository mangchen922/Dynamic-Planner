# LifePlannerAI (MVP scaffold)

SwiftUI + SwiftData MVP foundation for an adaptive daily planner.

## Implemented in this scaffold

- Data models for tasks, milestones, morning energy, habits, health metrics, workout videos, cycle tracking, and `TaskTimeLog` for actual time tracking.
- Task management UI (add/edit/delete/complete) using SwiftData.
- Home screen morning energy input.
- CalendarService handles permission states, fetches events, detects free time blocks, and supports optional write-back of accepted tasks to Apple Calendar.
- Scheduler service structure:
  - reads EventKit events,
  - detects free blocks,
  - ranks tasks,
  - maps tasks into available blocks as `ScheduledTask` (task/startTime/endTime),
  - scores tasks by priority/deadline/milestone/habit preferences,
  - schedules an optional workout using cycle-phase + energy rules,
  - returns `DailyPlan` (scheduled tasks + optional workout + remaining free blocks).
- Full tab UI: Home, Tasks, Calendar, Health, Stats with dedicated screen ViewModels.
- Modernized UI polish with card surfaces, improved spacing, gradients, and refined tab iconography.
- SwiftUI #Preview scaffolding with in-memory sample data for quick UI preview in Xcode.
- Stats tab now visualizes weekly actual time with a category pie chart and daily activity bar chart (Swift Charts).
- Adaptive learning service (`HabitLearningService`) updates `UserHabitProfile` weekly from user feedback events (accepted/rejected/rescheduled + duration deltas).
- Workout planning service (`WorkoutPlanningService`) schedules workouts by daily energy, free time, menstrual cycle phase, and adaptive habit preferences.

## Architecture

- `Models/`: SwiftData entities and supporting enums.
- `Services/`: Calendar integration and scheduling logic.
- `ViewModels/`: Presentation logic for Home and Tasks.
- `Views/`: SwiftUI screens.

## Next steps

1. Add acceptance/postpone logging for adaptive learning updates.
2. Add weekly chart screens (Swift Charts).
3. Add calendar write-back option for accepted schedule blocks.
4. Flesh out Health, Calendar, and Stats tabs.
