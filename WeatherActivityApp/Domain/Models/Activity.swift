import Foundation

enum ActivityType: String, CaseIterable, Identifiable {
    case skiing = "Skiing"
    case surfing = "Surfing"
    case outdoorSightseeing = "Outdoor Sightseeing"
    case indoorSightseeing = "Indoor Sightseeing"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .skiing:             return "⛷️"
        case .surfing:            return "🏄"
        case .outdoorSightseeing: return "🏞️"
        case .indoorSightseeing:  return "🏛️"
        }
    }
}

struct ActivityRecommendation: Identifiable, Equatable {
    let id: UUID
    let activityType: ActivityType
    let score: Double   // 0.0 – 1.0
    let date: Date
    let weather: DailyWeather
    let reasoning: String

    init(id: UUID = UUID(), activityType: ActivityType, score: Double, date: Date, weather: DailyWeather, reasoning: String) {
        self.id = id
        self.activityType = activityType
        self.score = max(0, min(1, score))
        self.date = date
        self.weather = weather
        self.reasoning = reasoning
    }

    var scorePercentage: Int { Int(score * 100) }

    var suitabilityLevel: String {
        switch score {
        case 0.8...:    return "Excellent"
        case 0.6..<0.8: return "Good"
        case 0.4..<0.6: return "Fair"
        case 0.2..<0.4: return "Poor"
        default:        return "Not Suitable"
        }
    }
}

struct DailyActivityRecommendations: Identifiable, Equatable {
    let id: UUID
    let date: Date
    let activities: [ActivityRecommendation]

    init(id: UUID = UUID(), date: Date, activities: [ActivityRecommendation]) {
        self.id = id
        self.date = date
        self.activities = activities.sorted { $0.score > $1.score }
    }

    var bestActivity: ActivityRecommendation? { activities.first }
}
