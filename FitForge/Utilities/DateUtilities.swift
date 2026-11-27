import Foundation

/// Calendar and date calculation helpers used across Dashboard, Workouts, and Analytics.
enum DateUtilities {
    /// Returns a context-aware greeting based on the hour of the day.
    static func greeting(for date: Date = Date(), calendar: Calendar = .current) -> String {
        let hour = calendar.component(.hour, from: date)
        switch hour {
        case 5..<12:
            return "Good Morning"
        case 12..<17:
            return "Good Afternoon"
        case 17..<22:
            return "Good Evening"
        default:
            return "Late Night Session"
        }
    }

    /// Returns a deterministic fitness motivation line based on day of year.
    static func motivationMessage(for date: Date = Date(), calendar: Calendar = .current) -> String {
        let messages = [
            "Consistency builds strength one rep at a time.",
            "Show up today. Your future self will thank you.",
            "Precision in every set. Progress in every session.",
            "Discipline outlasts motivation.",
            "Small daily improvements forge lasting power.",
            "Respect the process. Trust the logbook.",
            "Every completed workout is a promise kept."
        ]
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        return messages[(dayOfYear - 1) % messages.count]
    }

    /// Returns the start of the calendar week containing the given date.
    static func startOfWeek(for date: Date, calendar: Calendar = .current) -> Date {
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    }

    /// Returns the 7 calendar day start dates of the week containing `referenceDate`.
    static func weekDays(containing referenceDate: Date = Date(), calendar: Calendar = .current) -> [Date] {
        let start = startOfWeek(for: referenceDate, calendar: calendar)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    /// Formats a date for section headers and detail views.
    static func formattedDate(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year())
    }

    /// Formats a date concisely for workout cards.
    static func shortFormattedDate(_ date: Date, calendar: Calendar = .current) -> String {
        if calendar.isDateInToday(date) {
            return "Today"
        } else if calendar.isDateInYesterday(date) {
            return "Yesterday"
        } else if calendar.isDateInTomorrow(date) {
            return "Tomorrow"
        }
        return date.formatted(.dateTime.month(.abbreviated).day().year())
    }

    /// Formats a short day label such as "Mon".
    static func shortWeekdayLabel(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated))
    }

    /// Calculates current and longest consecutive-day streaks from completed workout dates.
    static func calculateStreaks(
        completedDates: [Date],
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> (current: Int, longest: Int) {
        let uniqueDays = Set(completedDates.map { calendar.startOfDay(for: $0) })
        guard !uniqueDays.isEmpty else { return (0, 0) }

        let sortedDays = uniqueDays.sorted()

        // Longest streak across all distinct completed workout days
        var longest = 1
        var run = 1
        for index in 1..<sortedDays.count {
            let previous = sortedDays[index - 1]
            let current = sortedDays[index]
            if let expectedNext = calendar.date(byAdding: .day, value: 1, to: previous),
               calendar.isDate(expectedNext, inSameDayAs: current) {
                run += 1
                if run > longest { longest = run }
            } else {
                run = 1
            }
        }

        // Current streak: consecutive days ending today or yesterday
        let today = calendar.startOfDay(for: referenceDate)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)

        var anchor: Date?
        if uniqueDays.contains(today) {
            anchor = today
        } else if let yesterday, uniqueDays.contains(yesterday) {
            anchor = yesterday
        }

        var currentStreak = 0
        while let day = anchor, uniqueDays.contains(day) {
            currentStreak += 1
            anchor = calendar.date(byAdding: .day, value: -1, to: day)
        }

        return (currentStreak, longest)
    }
}
