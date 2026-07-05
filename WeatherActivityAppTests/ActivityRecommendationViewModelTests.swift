import XCTest
import Combine
@testable import WeatherActivityApp

final class ActivityRecommendationViewModelTests: XCTestCase {
    var activityVM: ActivityRecommendationViewModel!
    var mockRepo: MockWeatherRepository!
    var mockUseCase: MockActivityRankingUseCase!
    var cancellables: Set<AnyCancellable>!

    @MainActor
    override func setUp() {
        super.setUp()
        mockRepo = MockWeatherRepository()
        mockUseCase = MockActivityRankingUseCase()
        activityVM = ActivityRecommendationViewModel(repository: mockRepo, rankingUseCase: mockUseCase)
        cancellables = []
    }

    override func tearDown() {
        cancellables = nil
        activityVM = nil
        mockUseCase = nil
        mockRepo = nil
        super.tearDown()
    }

    @MainActor
    func testInitialState() {
        XCTAssertEqual(activityVM.state, .idle)
        XCTAssertNil(activityVM.selectedLocation)
    }

    @MainActor
    func testLoadRecommendations_success_transitionsToLoaded() async {
        let location = makeLocation()
        let weather = makeWeather()
        let forecast = WeatherForecast(location: location, dailyWeather: [weather], timezone: "UTC")
        let expected = [DailyActivityRecommendations(date: Date(), activities: [
            ActivityRecommendation(activityType: .skiing, score: 0.9, date: Date(), weather: weather, reasoning: "Good snow")
        ])]

        mockRepo.getWeatherForecastResult = .success(forecast)
        mockUseCase.rankActivitiesResult = expected

        let loaded = expectation(description: "loaded state")
        activityVM.$state.dropFirst(2).sink { state in
            if case .loaded(let recs) = state {
                XCTAssertEqual(recs.count, 1)
                loaded.fulfill()
            }
        }.store(in: &cancellables)

        activityVM.loadRecommendations(for: location)
        await fulfillment(of: [loaded], timeout: 1)
        XCTAssertEqual(activityVM.selectedLocation?.name, location.name)
    }

    @MainActor
    func testLoadRecommendations_networkFailure_transitionsToError() async {
        let location = makeLocation()
        mockRepo.getWeatherForecastResult = .failure(NetworkError.networkError(NSError(domain: "test", code: -1)))

        let errored = expectation(description: "error state")
        activityVM.$state.dropFirst(2).sink { state in
            if case .error = state { errored.fulfill() }
        }.store(in: &cancellables)

        activityVM.loadRecommendations(for: location)
        await fulfillment(of: [errored], timeout: 1)
    }

    @MainActor
    func testLoadRecommendations_setsLoadingIntermediateState() async {
        let location = makeLocation()
        mockRepo.getWeatherForecastResult = .success(WeatherForecast(location: location, dailyWeather: [], timezone: "UTC"))

        let loading = expectation(description: "loading state observed")
        activityVM.$state.dropFirst().sink { state in
            if case .loading = state { loading.fulfill() }
        }.store(in: &cancellables)

        activityVM.loadRecommendations(for: location)
        await fulfillment(of: [loading], timeout: 1)
    }

    @MainActor
    func testRetry_afterFailure_reloadsSuccessfully() async {
        let location = makeLocation()

        // First attempt fails
        mockRepo.getWeatherForecastResult = .failure(NetworkError.unknown)
        let firstError = expectation(description: "first error")
        activityVM.$state.dropFirst(2).first { if case .error = $0 { return true }; return false }
            .sink { _ in firstError.fulfill() }
            .store(in: &cancellables)
        activityVM.loadRecommendations(for: location)
        await fulfillment(of: [firstError], timeout: 1)

        // Now succeed on retry
        let weather = makeWeather()
        mockRepo.getWeatherForecastResult = .success(WeatherForecast(location: location, dailyWeather: [weather], timezone: "UTC"))
        mockUseCase.rankActivitiesResult = [DailyActivityRecommendations(date: Date(), activities: [])]

        let reloaded = expectation(description: "reloaded after retry")
        activityVM.$state.dropFirst(2).sink { state in
            if case .loaded = state { reloaded.fulfill() }
        }.store(in: &cancellables)

        activityVM.retry()
        await fulfillment(of: [reloaded], timeout: 1)
    }

    @MainActor
    func testReset_clearsStateAndLocation() {
        let location = makeLocation()
        activityVM.loadRecommendations(for: location)
        activityVM.reset()
        XCTAssertEqual(activityVM.state, .idle)
        XCTAssertNil(activityVM.selectedLocation)
    }
}
