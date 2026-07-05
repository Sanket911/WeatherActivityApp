import Foundation

protocol ActivityRankingUseCaseProtocol {
    func rankActivities(for forecast: WeatherForecast) -> [DailyActivityRecommendations]
}

final class ActivityRankingUseCase: ActivityRankingUseCaseProtocol {

    func rankActivities(for forecast: WeatherForecast) -> [DailyActivityRecommendations] {
        forecast.dailyWeather.map { weather in
            let activities = ActivityType.allCases.map { score(activity: $0, on: weather) }
            return DailyActivityRecommendations(date: weather.date, activities: activities)
        }
    }

    private func score(activity: ActivityType, on weather: DailyWeather) -> ActivityRecommendation {
        let (value, reasoning) = activityScore(activity, weather)
        return ActivityRecommendation(activityType: activity, score: value, date: weather.date, weather: weather, reasoning: reasoning)
    }

    private func activityScore(_ activity: ActivityType, _ w: DailyWeather) -> (Double, String) {
        switch activity {
        case .skiing:             return skiingScore(w)
        case .surfing:            return surfingScore(w)
        case .outdoorSightseeing: return outdoorScore(w)
        case .indoorSightseeing:  return indoorScore(w)
        }
    }

    // MARK: - Scoring

    private func skiingScore(_ w: DailyWeather) -> (Double, String) {
        var notes: [String] = []

        // Temperature — skiing is best just below 0°C; above 5°C the snow is too soft for good skiing
        let tempScore: Double
        switch w.temperatureMax {
        case ..<(-15):
            tempScore = 0.3; notes.append("Very cold (\(Int(w.temperatureMax))°C)")
        case -15..<(-5):
            tempScore = 0.8; notes.append("Cold (\(Int(w.temperatureMax))°C)")
        case -5...0:
            tempScore = 1.0; notes.append("Ideal temp (\(Int(w.temperatureMax))°C)")
        case 0...5:
            tempScore = 0.6; notes.append("Slightly warm (\(Int(w.temperatureMax))°C)")
        default:
            tempScore = 0.2; notes.append("Too warm (\(Int(w.temperatureMax))°C)")
        }

        // Snowfall — fresh snow is good for skiing; more than 10cm is excellent
        let snowScore: Double
        switch w.snowfall {
        case 10...:
            snowScore = 1.0; notes.append("Heavy snowfall (\(Int(w.snowfall))cm)")
        case 5..<10:
            snowScore = 0.8; notes.append("Good snowfall (\(Int(w.snowfall))cm)")
        case 0..<5 where w.snowfall > 0:
            snowScore = 0.5; notes.append("Light snowfall (\(Int(w.snowfall))cm)")
        default:
            snowScore = 0.3; notes.append("No fresh snow")
        }

        // Visibility — WMO codes 0-3 are clear/partly cloudy; 71-77 are snow events
        let visScore: Double
        if w.weatherCode <= 3 {
            visScore = 1.0
        } else if (71...77).contains(w.weatherCode) {
            visScore = 0.7; notes.append("Active snowfall")
        } else {
            visScore = 0.4; notes.append("Poor visibility")
        }

        let windScore: Double
        switch w.windSpeedMax {
        case ..<20: windScore = 1.0
        case 20..<40: windScore = 0.6; notes.append("Windy (\(Int(w.windSpeedMax))km/h)")
        default: windScore = 0.2; notes.append("Too windy (\(Int(w.windSpeedMax))km/h)")
        }

        let total = tempScore * 0.30 + snowScore * 0.40 + visScore * 0.20 + windScore * 0.10
        return (total, notes.joined(separator: " · "))
    }

    private func surfingScore(_ w: DailyWeather) -> (Double, String) {
        var notes: [String] = []

        let tempScore: Double
        switch w.averageTemperature {
        case ..<10:   tempScore = 0.3; notes.append("Cold (\(Int(w.averageTemperature))°C)")
        case 10..<15: tempScore = 0.6; notes.append("Cool (\(Int(w.averageTemperature))°C)")
        case 15...28: tempScore = 1.0
        default:      tempScore = 0.7; notes.append("Hot (\(Int(w.averageTemperature))°C)")
        }

        // Wind creates waves — 10-30 km/h is the sweet spot for surf
        let windScore: Double
        switch w.windSpeedMax {
        case ..<10:   windScore = 0.4; notes.append("Too calm")
        case 10...30: windScore = 1.0; notes.append("Good wind (\(Int(w.windSpeedMax))km/h)")
        case 30...50: windScore = 0.5; notes.append("Strong wind (\(Int(w.windSpeedMax))km/h)")
        default:      windScore = 0.2; notes.append("Dangerous wind (\(Int(w.windSpeedMax))km/h)")
        }

        let precipScore: Double
        switch w.precipitationSum {
        case ..<2:   precipScore = 1.0
        case 2..<10: precipScore = 0.7; notes.append("Light rain")
        default:     precipScore = 0.3; notes.append("Heavy rain")
        }

        // Thunderstorms are unsafe
        let safetyScore: Double
        if w.weatherCode >= 95 {
            notes.append("Thunderstorm — unsafe")
            safetyScore = 0.1
        } else if w.weatherCode <= 3 {
            safetyScore = 1.0
        } else {
            safetyScore = 0.6
        }

        let total = tempScore * 0.30 + windScore * 0.40 + precipScore * 0.20 + safetyScore * 0.10
        return (total, notes.joined(separator: " · "))
    }

    private func outdoorScore(_ w: DailyWeather) -> (Double, String) {
        var notes: [String] = []

        let tempScore: Double
        switch w.averageTemperature {
        case ..<5:    tempScore = 0.3; notes.append("Too cold (\(Int(w.averageTemperature))°C)")
        case 5..<10:  tempScore = 0.6; notes.append("Cool (\(Int(w.averageTemperature))°C)")
        case 10...25: tempScore = 1.0; notes.append("Pleasant (\(Int(w.averageTemperature))°C)")
        case 25...30: tempScore = 0.7; notes.append("Warm (\(Int(w.averageTemperature))°C)")
        default:      tempScore = 0.4; notes.append("Hot (\(Int(w.averageTemperature))°C)")
        }

        // Rain is the biggest deterrent for outdoor sightseeing
        let rainScore: Double
        switch w.precipitationSum {
        case 0:     rainScore = 1.0; notes.append("Dry")
        case 0..<5: rainScore = 0.6; notes.append("Chance of rain (\(Int(w.precipitationSum))mm)")
        default:    rainScore = 0.2; notes.append("Rainy (\(Int(w.precipitationSum))mm)")
        }

        let cloudScore: Double
        switch w.cloudCover {
        case ..<30:   cloudScore = 1.0
        case 30..<70: cloudScore = 0.8; notes.append("Partly cloudy")
        default:      cloudScore = 0.5; notes.append("Overcast")
        }

        let windScore: Double
        switch w.windSpeedMax {
        case ..<20:   windScore = 1.0
        case 20..<40: windScore = 0.6; notes.append("Windy")
        default:      windScore = 0.3; notes.append("Very windy")
        }

        let total = tempScore * 0.30 + rainScore * 0.40 + cloudScore * 0.20 + windScore * 0.10
        return (total, notes.joined(separator: " · "))
    }

    private func indoorScore(_ w: DailyWeather) -> (Double, String) {
        // Indoor sightseeing is always viable; it just becomes the *best* option
        // when the weather pushes people off the street.
        var notes: [String] = []

        let rainScore: Double
        switch w.precipitationSum {
        case 10...: rainScore = 1.0; notes.append("Heavy rain (\(Int(w.precipitationSum))mm)")
        case 5..<10: rainScore = 0.8; notes.append("Rainy (\(Int(w.precipitationSum))mm)")
        case 0..<5 where w.precipitationSum > 0:
            rainScore = 0.6; notes.append("Light rain")
        default:    rainScore = 0.4; notes.append("Dry outside")
        }

        let tempScore: Double
        if w.averageTemperature < 5 || w.averageTemperature > 30 {
            tempScore = 1.0; notes.append("Uncomfortable outside (\(Int(w.averageTemperature))°C)")
        } else if w.averageTemperature < 10 || w.averageTemperature > 25 {
            tempScore = 0.7
        } else {
            tempScore = 0.5
        }

        let weatherScore: Double
        switch w.weatherCode {
        case 95...: weatherScore = 1.0; notes.append("Thunderstorm")
        case 61..<95: weatherScore = 0.9
        case 45..<61: weatherScore = 0.7; notes.append("Foggy")
        case ...1:  weatherScore = 0.4
        default:    weatherScore = 0.6
        }

        let windScore: Double
        switch w.windSpeedMax {
        case 40...: windScore = 1.0; notes.append("Very windy")
        case 25..<40: windScore = 0.7
        default:    windScore = 0.5
        }

        let total = rainScore * 0.40 + tempScore * 0.30 + weatherScore * 0.20 + windScore * 0.10
        return (total, notes.joined(separator: " · "))
    }
}
