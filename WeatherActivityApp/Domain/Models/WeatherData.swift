import Foundation

struct DailyWeather: Identifiable, Equatable {
    let id: UUID
    let date: Date
    let temperatureMax: Double      // °C
    let temperatureMin: Double      // °C
    let precipitationSum: Double    // mm
    let precipitationProbability: Double  // 0-100
    let windSpeedMax: Double        // km/h
    let weatherCode: Int            // WMO code
    let snowfall: Double            // cm
    let cloudCover: Double          // 0-100

    init(
        id: UUID = UUID(),
        date: Date,
        temperatureMax: Double,
        temperatureMin: Double,
        precipitationSum: Double,
        precipitationProbability: Double,
        windSpeedMax: Double,
        weatherCode: Int,
        snowfall: Double,
        cloudCover: Double
    ) {
        self.id = id
        self.date = date
        self.temperatureMax = temperatureMax
        self.temperatureMin = temperatureMin
        self.precipitationSum = precipitationSum
        self.precipitationProbability = precipitationProbability
        self.windSpeedMax = windSpeedMax
        self.weatherCode = weatherCode
        self.snowfall = snowfall
        self.cloudCover = cloudCover
    }

    var averageTemperature: Double { (temperatureMax + temperatureMin) / 2 }
    var weatherDescription: String { WMOCode.label(weatherCode) }
}

struct WeatherForecast: Equatable {
    let location: Location
    let dailyWeather: [DailyWeather]
    let timezone: String
}

// WMO Weather interpretation codes — https://open-meteo.com/en/docs
enum WMOCode {
    static func label(_ code: Int) -> String {
        switch code {
        case 0:          return "Clear sky"
        case 1:          return "Mainly clear"
        case 2:          return "Partly cloudy"
        case 3:          return "Overcast"
        case 45, 48:     return "Foggy"
        case 51, 53, 55: return "Drizzle"
        case 56, 57:     return "Freezing drizzle"
        case 61, 63, 65: return "Rain"
        case 66, 67:     return "Freezing rain"
        case 71, 73, 75: return "Snow"
        case 77:         return "Snow grains"
        case 80, 81, 82: return "Rain showers"
        case 85, 86:     return "Snow showers"
        case 95:         return "Thunderstorm"
        case 96, 99:     return "Thunderstorm with hail"
        default:         return "Unknown"
        }
    }
}
