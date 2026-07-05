import Foundation

protocol WeatherServiceProtocol {
    func fetchWeatherForecast(for location: Location) async throws -> WeatherForecast
}

final class WeatherService: WeatherServiceProtocol {
    private let baseURL = "https://api.open-meteo.com/v1/forecast"
    private let urlSession: URLSession

    init(urlSession: URLSession = .shared) {
        self.urlSession = urlSession
    }

    func fetchWeatherForecast(for location: Location) async throws -> WeatherForecast {
        guard var components = URLComponents(string: baseURL) else {
            throw NetworkError.invalidURL
        }

        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(location.latitude)),
            URLQueryItem(name: "longitude", value: String(location.longitude)),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max,windspeed_10m_max,weathercode,snowfall_sum,cloudcover_mean"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "7")
        ]

        guard let url = components.url else {
            throw NetworkError.invalidURL
        }

        let (data, response) = try await urlSession.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.unknown
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.serverError(statusCode: httpResponse.statusCode)
        }

        do {
            let weatherResponse = try JSONDecoder().decode(WeatherResponse.self, from: data)
            return try weatherResponse.toWeatherForecast(location: location)
        } catch {
            throw NetworkError.decodingError(error)
        }
    }
}

// MARK: - Response Models

private struct WeatherResponse: Decodable {
    let timezone: String
    let daily: DailyWeatherResponse

    func toWeatherForecast(location: Location) throws -> WeatherForecast {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(secondsFromGMT: 0)

        let dailyWeather = try (0..<daily.time.count).map { i in
            guard let date = formatter.date(from: daily.time[i]) else {
                throw NetworkError.decodingError(
                    NSError(domain: "DateParsing", code: -1, userInfo: [NSLocalizedDescriptionKey: "Bad date: \(daily.time[i])"])
                )
            }
            return DailyWeather(
                date: date,
                temperatureMax: daily.temperature2mMax[i],
                temperatureMin: daily.temperature2mMin[i],
                precipitationSum: daily.precipitationSum[i],
                precipitationProbability: daily.precipitationProbabilityMax[i],
                windSpeedMax: daily.windspeed10mMax[i],
                weatherCode: daily.weathercode[i],
                snowfall: daily.snowfallSum[i],
                cloudCover: daily.cloudcoverMean[i]
            )
        }

        return WeatherForecast(location: location, dailyWeather: dailyWeather, timezone: timezone)
    }
}

private struct DailyWeatherResponse: Decodable {
    let time: [String]
    let temperature2mMax: [Double]
    let temperature2mMin: [Double]
    let precipitationSum: [Double]
    let precipitationProbabilityMax: [Double]
    let windspeed10mMax: [Double]
    let weathercode: [Int]
    let snowfallSum: [Double]
    let cloudcoverMean: [Double]

    enum CodingKeys: String, CodingKey {
        case time
        case temperature2mMax = "temperature_2m_max"
        case temperature2mMin = "temperature_2m_min"
        case precipitationSum = "precipitation_sum"
        case precipitationProbabilityMax = "precipitation_probability_max"
        case windspeed10mMax = "windspeed_10m_max"
        case weathercode
        case snowfallSum = "snowfall_sum"
        case cloudcoverMean = "cloudcover_mean"
    }
}
