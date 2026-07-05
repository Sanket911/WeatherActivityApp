import Foundation
import Combine

enum ActivityRecommendationState: Equatable {
    case idle
    case loading
    case loaded([DailyActivityRecommendations])
    case error(String)
}

@MainActor
final class ActivityRecommendationViewModel: ObservableObject {
    @Published private(set) var state: ActivityRecommendationState = .idle
    @Published private(set) var selectedLocation: Location?

    private let repository: WeatherRepositoryProtocol
    private let rankingUseCase: ActivityRankingUseCaseProtocol
    private var loadTask: Task<Void, Never>?

    init(repository: WeatherRepositoryProtocol, rankingUseCase: ActivityRankingUseCaseProtocol) {
        self.repository = repository
        self.rankingUseCase = rankingUseCase
    }

    func loadRecommendations(for location: Location) {
        loadTask?.cancel()
        selectedLocation = location
        state = .loading

        loadTask = Task {
            do {
                let forecast = try await repository.getWeatherForecast(for: location)
                guard !Task.isCancelled else { return }
                state = .loaded(rankingUseCase.rankActivities(for: forecast))
            } catch {
                guard !Task.isCancelled else { return }
                state = .error(error.localizedDescription)
            }
        }
    }

    func retry() {
        guard let location = selectedLocation else { return }
        loadRecommendations(for: location)
    }

    func reset() {
        loadTask?.cancel()
        state = .idle
        selectedLocation = nil
    }
}
