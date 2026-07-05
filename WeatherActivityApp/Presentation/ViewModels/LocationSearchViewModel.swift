import Foundation
import Combine

enum LocationSearchState: Equatable {
    case idle
    case searching
    case loaded([Location])
    case error(String)
}

@MainActor
final class LocationSearchViewModel: ObservableObject {
    @Published private(set) var state: LocationSearchState = .idle
    @Published var searchQuery: String = ""

    private let repository: WeatherRepositoryProtocol
    private var searchTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    init(repository: WeatherRepositoryProtocol) {
        self.repository = repository

        $searchQuery
            .debounce(for: .milliseconds(500), scheduler: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] query in self?.performSearch(query: query) }
            .store(in: &cancellables)
    }

    private func performSearch(query: String) {
        searchTask?.cancel()

        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            state = .idle
            return
        }

        state = .searching

        searchTask = Task {
            do {
                let locations = try await repository.searchLocations(query: trimmed)
                guard !Task.isCancelled else { return }
                state = locations.isEmpty ? .error("No results for '\(trimmed)'") : .loaded(locations)
            } catch {
                guard !Task.isCancelled else { return }
                state = .error(error.localizedDescription)
            }
        }
    }

    func clearSearch() {
        searchTask?.cancel()
        searchQuery = ""
        state = .idle
    }
}
