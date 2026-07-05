import XCTest
import Combine
@testable import WeatherActivityApp

final class LocationSearchViewModelTests: XCTestCase {
    var searchLocModel: LocationSearchViewModel!
    var mockRepo: MockWeatherRepository!
    var cancellables: Set<AnyCancellable>!

    @MainActor
    override func setUp() {
        super.setUp()
        mockRepo = MockWeatherRepository()
        searchLocModel = LocationSearchViewModel(repository: mockRepo)
        cancellables = []
    }

    override func tearDown() {
        cancellables = nil
        searchLocModel = nil
        mockRepo = nil
        super.tearDown()
    }

    @MainActor
    func testInitialState() {
        XCTAssertEqual(searchLocModel.state, .idle)
        XCTAssertEqual(searchLocModel.searchQuery, "")
    }

    @MainActor
    func testEmptyQuery_staysIdle() async {
        let idle = expectation(description: "idle after empty query")
        searchLocModel.$state.dropFirst().sink { state in
            if case .idle = state { idle.fulfill() }
        }.store(in: &cancellables)

        searchLocModel.searchQuery = ""
        await fulfillment(of: [idle], timeout: 1)
    }

    @MainActor
    func testValidQuery_loadsLocations() async {
        let locations = [
            Location(name: "New York", latitude: 40.71, longitude: -74.01, country: "US"),
            Location(name: "New Delhi", latitude: 19.07, longitude: 72.87, country: "IN")
        ]
        mockRepo.searchLocationsResult = .success(locations)

        let loaded = expectation(description: "locations loaded")
        searchLocModel.$state.dropFirst(2).sink { state in
            if case .loaded(let results) = state {
                XCTAssertEqual(results.count, 2)
                XCTAssertEqual(results.first?.name, "New York")
                loaded.fulfill()
            }
        }.store(in: &cancellables)

        searchLocModel.searchQuery = "New"
        await fulfillment(of: [loaded], timeout: 2)
    }

    @MainActor
    func testEmptyResults_showsError() async {
        mockRepo.searchLocationsResult = .success([])

        let errored = expectation(description: "error for no results")
        searchLocModel.$state.dropFirst(2).sink { state in
            if case .error(let msg) = state {
                XCTAssertTrue(msg.contains("No results"))
                errored.fulfill()
            }
        }.store(in: &cancellables)

        searchLocModel.searchQuery = "random123"
        await fulfillment(of: [errored], timeout: 2)
    }

    @MainActor
    func testNetworkFailure_showsError() async {
        mockRepo.searchLocationsResult = .failure(NetworkError.networkError(NSError(domain: "net", code: -1)))

        let errored = expectation(description: "network error shown")
        searchLocModel.$state.dropFirst(2).sink { state in
            if case .error = state { errored.fulfill() }
        }.store(in: &cancellables)

        searchLocModel.searchQuery = "Mumbai"
        await fulfillment(of: [errored], timeout: 2)
    }

    @MainActor
    func testClearSearch_resetsState() {
        searchLocModel.searchQuery = "Paris"
        searchLocModel.clearSearch()
        XCTAssertEqual(searchLocModel.searchQuery, "")
        XCTAssertEqual(searchLocModel.state, .idle)
    }

    @MainActor
    func testDebounce_onlySearchesOnce() async {
        mockRepo.searchLocationsResult = .success([makeLocation(name: "Test")])
        var callCount = 0
        mockRepo.onSearchLocations = { _ in callCount += 1 }

        // Rapid typing — only the final value should trigger a network call
        searchLocModel.searchQuery = "M"
        searchLocModel.searchQuery = "Mu"
        searchLocModel.searchQuery = "Mum"
        searchLocModel.searchQuery = "Mumba"
        searchLocModel.searchQuery = "Mumbai"

        // Wait for debounce window + a little buffer for the async task
        if #available(iOS 16.0, *) {
            try? await Task.sleep(for: .milliseconds(700))
        } else {
            // Fallback on earlier versions
        }

        XCTAssertEqual(callCount, 1, "Debounce should convert rapid keystrokes into one request")
    }
}
