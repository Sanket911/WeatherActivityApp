import SwiftUI

struct LocationSearchView: View {
    @StateObject private var viewModel: LocationSearchViewModel
    let onLocationSelected: (Location) -> Void

    init(viewModel: LocationSearchViewModel, onLocationSelected: @escaping (Location) -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onLocationSelected = onLocationSelected
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                searchField
                contentView
            }
            .navigationTitle("Find a City")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.large)
            #endif
        }
    }

    private var searchField: some View {
        HStack {
            Image(systemName: "magnifyingglass").foregroundColor(.secondary)
            TextField("City name", text: $viewModel.searchQuery)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !viewModel.searchQuery.isEmpty {
                Button(action: viewModel.clearSearch) {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.secondary)
                }
            }
        }
        .padding(10)
        #if os(iOS)
        .background(Color(uiColor: .systemGray6))
        #else
        .background(Color(nsColor: .controlBackgroundColor))
        #endif
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .padding()
    }

    @ViewBuilder
    private var contentView: some View {
        switch viewModel.state {
        case .idle:
            emptyState
        case .searching:
            ProgressView("Searching…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let locations):
            locationList(locations)
        case .error(let message):
            errorState(message: message)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "map").font(.system(size: 50)).foregroundColor(.secondary)
            Text("Enter a city to search")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func locationList(_ locations: [Location]) -> some View {
        List(locations) { location in
            Button {
                onLocationSelected(location)
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text(location.name).font(.headline).foregroundColor(.primary)
                    Text(location.displayName).font(.subheadline).foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }
        }
        .listStyle(.plain)
    }

    private func errorState(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.orange)
            Text(message)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Try again") {
                // Re-trigger the search with the current query
                let q = viewModel.searchQuery
                viewModel.clearSearch()
                viewModel.searchQuery = q
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
