import SwiftUI
import Combine

@main
struct WeatherActivityApp: App {
    @StateObject private var coordinator = AppCoordinator()

    var body: some Scene {
        WindowGroup {
            coordinator.rootView
        }
    }
}

// Simple coordinator that owns the dependency graph and drives top-level navigation.
// Keeping it here avoids a separate file for what is essentially one published property
// and a couple of lazily-built view models.
@MainActor
final class AppCoordinator: ObservableObject {
    @Published private(set) var selectedLocation: Location?

    private let repository: WeatherRepositoryProtocol
    private let rankingUseCase: ActivityRankingUseCaseProtocol

    // Reuse the recommendations VM across back/forward so state is preserved
    // when the user navigates back and picks the same city again.
    private var recommendationViewModel: ActivityRecommendationViewModel?

    init() {
        let geocoding = GeocodingService()
        let weather = WeatherService()
        repository = WeatherRepository(geocodingService: geocoding, weatherService: weather)
        rankingUseCase = ActivityRankingUseCase()
    }

    @ViewBuilder
    var rootView: some View {
        if let location = selectedLocation {
            let vm = cachedRecommendationViewModel()
            ActivityRecommendationView(
                viewModel: vm,
                location: location,
                onBack: { [weak self] in
                    self?.selectedLocation = nil
                    self?.recommendationViewModel?.reset()
                }
            )
        } else {
            LocationSearchView(
                viewModel: LocationSearchViewModel(repository: repository),
                onLocationSelected: { [weak self] location in
                    self?.selectedLocation = location
                }
            )
        }
    }

    private func cachedRecommendationViewModel() -> ActivityRecommendationViewModel {
        if let existing = recommendationViewModel {
            return existing
        }
        let vm = ActivityRecommendationViewModel(repository: repository, rankingUseCase: rankingUseCase)
        recommendationViewModel = vm
        return vm
    }
}
