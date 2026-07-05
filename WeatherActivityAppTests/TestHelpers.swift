import XCTest
import Combine
@testable import WeatherActivityApp

// Shared test doubles used across multiple test files.
// Keeping them here avoids duplicating the mock setup in each file.

final class MockWeatherRepository: WeatherRepositoryProtocol {
    var searchLocationsResult: Result<[Location], Error> = .success([])
    var getWeatherForecastResult: Result<WeatherForecast, Error>?

    var onSearchLocations: ((String) -> Void)?
    var onGetWeatherForecast: ((Location) -> Void)?

    func searchLocations(query: String) async throws -> [Location] {
        onSearchLocations?(query)
        return try searchLocationsResult.get()
    }

    func getWeatherForecast(for location: Location) async throws -> WeatherForecast {
        onGetWeatherForecast?(location)
        guard let result = getWeatherForecastResult else { throw NetworkError.unknown }
        return try result.get()
    }
}

final class MockActivityRankingUseCase: ActivityRankingUseCaseProtocol {
    var rankActivitiesResult: [DailyActivityRecommendations] = []

    func rankActivities(for forecast: WeatherForecast) -> [DailyActivityRecommendations] {
        rankActivitiesResult
    }
}

// MARK: - Shared fixtures

func makeWeather(
    date: Date = Date(),
    temperatureMax: Double = 25,
    temperatureMin: Double = 10,
    precipitationSum: Double = 0,
    precipitationProbability: Double = 0,
    windSpeedMax: Double = 10,
    weatherCode: Int = 0,
    snowfall: Double = 0,
    cloudCover: Double = 0
) -> DailyWeather {
    DailyWeather(
        date: date,
        temperatureMax: temperatureMax,
        temperatureMin: temperatureMin,
        precipitationSum: precipitationSum,
        precipitationProbability: precipitationProbability,
        windSpeedMax: windSpeedMax,
        weatherCode: weatherCode,
        snowfall: snowfall,
        cloudCover: cloudCover
    )
}

func makeLocation(name: String = "Test City") -> Location {
    Location(name: name, latitude: 19.0760, longitude: 72.8774, country: "India")
}
