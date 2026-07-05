import Foundation

protocol GeocodingServiceProtocol {
    func searchLocations(query: String) async throws -> [Location]
}

final class GeocodingService: GeocodingServiceProtocol {
    private let baseURL = "https://geocoding-api.open-meteo.com/v1/search"
    private let urlSession: URLSession

    init(urlSession: URLSession = .shared) {
        self.urlSession = urlSession
    }

    func searchLocations(query: String) async throws -> [Location] {
        guard var components = URLComponents(string: baseURL) else {
            throw NetworkError.invalidURL
        }

        components.queryItems = [
            URLQueryItem(name: "name", value: query),
            URLQueryItem(name: "count", value: "10"),
            URLQueryItem(name: "language", value: "en"),
            URLQueryItem(name: "format", value: "json")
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
            let decoded = try JSONDecoder().decode(GeocodingResponse.self, from: data)
            return decoded.results?.map {
                Location(name: $0.name, latitude: $0.latitude, longitude: $0.longitude, country: $0.country, admin1: $0.admin1)
            } ?? []
        } catch {
            throw NetworkError.decodingError(error)
        }
    }
}

// MARK: - Response Models

private struct GeocodingResponse: Decodable {
    let results: [GeocodingResult]?
}

// All field names match the JSON exactly, so no CodingKeys needed.
private struct GeocodingResult: Decodable {
    let name: String
    let latitude: Double
    let longitude: Double
    let country: String
    let admin1: String?
}

