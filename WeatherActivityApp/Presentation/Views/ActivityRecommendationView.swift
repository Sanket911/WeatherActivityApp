import SwiftUI

struct ActivityRecommendationView: View {
    @StateObject private var viewModel: ActivityRecommendationViewModel
    let location: Location
    let onBack: () -> Void

    init(viewModel: ActivityRecommendationViewModel, location: Location, onBack: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.location = location
        self.onBack = onBack
    }

    var body: some View {
        NavigationView {
            contentView
                .navigationTitle(location.name)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.large)
                #endif
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(action: onBack) {
                            Label("Back", systemImage: "chevron.left")
                        }
                    }
                }
        }
        .onAppear {
            if case .idle = viewModel.state {
                viewModel.loadRecommendations(for: location)
            }
        }
    }

    @ViewBuilder
    private var contentView: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let days):
            recommendationList(days)
        case .error(let message):
            errorView(message: message)
        }
    }

    private func recommendationList(_ days: [DailyActivityRecommendations]) -> some View {
        List {
            ForEach(days) { day in
                Section(header: dayHeader(day.date)) {
                    ForEach(day.activities) { activity in
                        ActivityRow(recommendation: activity)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func dayHeader(_ date: Date) -> some View {
        HStack {
            Text(date.formatted(.dateTime.month().day()))
                .font(.headline)
            Spacer()
            Text(date.formatted(.dateTime.weekday(.wide)))
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.orange)
            Text(message)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Retry", action: viewModel.retry)
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Row

struct ActivityRow: View {
    let recommendation: ActivityRecommendation

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center) {
                Text(recommendation.activityType.icon)
                    .font(.title2)

                VStack(alignment: .leading, spacing: 1) {
                    Text(recommendation.activityType.rawValue)
                        .font(.headline)
                    Text(recommendation.suitabilityLevel)
                        .font(.subheadline)
                        .foregroundColor(scoreColor)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(recommendation.scorePercentage)%")
                        .font(.title3.weight(.semibold))
                        .foregroundColor(scoreColor)
                    scoreBar
                }
            }

            Text(recommendation.reasoning)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)

            HStack(spacing: 14) {
                weatherChip(icon: "thermometer", label: "\(Int(recommendation.weather.averageTemperature))°C")
                weatherChip(icon: "cloud.rain", label: "\(Int(recommendation.weather.precipitationSum))mm")
                weatherChip(icon: "wind", label: "\(Int(recommendation.weather.windSpeedMax))km/h")
            }
            .font(.caption2)
            .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }

    private var scoreBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.gray.opacity(0.2)).frame(height: 4)
                Capsule().fill(scoreColor).frame(width: geo.size.width * recommendation.score, height: 4)
            }
        }
        .frame(width: 60, height: 4)
    }

    private func weatherChip(icon: String, label: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
            Text(label)
        }
    }

    private var scoreColor: Color {
        switch recommendation.score {
        case 0.8...: return .green
        case 0.6..<0.8: return .blue
        case 0.4..<0.6: return .orange
        default: return .red
        }
    }
}
