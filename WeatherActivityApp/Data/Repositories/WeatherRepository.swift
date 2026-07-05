import Foundation

protocol WeatherRepositoryProtocol {
    func searchLocations(query: String) async throws -> [Location]
    func getWeatherForecast(for location: Location) async throws -> WeatherForecast
}

final class WeatherRepository: WeatherRepositoryProtocol {
    private let geocodingService: GeocodingServiceProtocol
    private let weatherService: WeatherServiceProtocol

    // Lightweight in-memory cache keyed by "lat,lon".
    // Forecasts are good for the lifetime of the app session; no expiry needed here.
    private var forecastCache: [String: WeatherForecast] = [:]

    init(geocodingService: GeocodingServiceProtocol, weatherService: WeatherServiceProtocol) {
        self.geocodingService = geocodingService
        self.weatherService = weatherService
    }

    func searchLocations(query: String) async throws -> [Location] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        return try await geocodingService.searchLocations(query: trimmed)
    }

    func getWeatherForecast(for location: Location) async throws -> WeatherForecast {
        let key = cacheKey(for: location)
        if let cached = forecastCache[key] {
            return cached
        }
        let forecast = try await weatherService.fetchWeatherForecast(for: location)
        forecastCache[key] = forecast
        return forecast
    }

    private func cacheKey(for location: Location) -> String {
        // Round to 4 decimal places (~11m precision) so nearby lookups reuse the same entry.
        String(format: "%.4f,%.4f", location.latitude, location.longitude)
    }
}
