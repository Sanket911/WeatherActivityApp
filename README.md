# WeatherActivityApp

A native iOS app that lets you search for any city and see a ranked list of activities — Skiing, Surfing, Outdoor Sightseeing, and Indoor Sightseeing — for the next 7 days based on live weather forecast data.

---

## Platform & Tooling

| | |
|---|---|
| Platform | iOS 15+ |
| Language | Swift 5.9 |
| UI | SwiftUI |
| Async | Swift Concurrency (async/await + structured Tasks) |
| Reactive | Combine (search debounce only) |
| Testing | XCTest |
| APIs | Open-Meteo - Free version|
| Dependencies | None — zero third-party packages |

Minimum deployment target is iOS 15 to get `FormatStyle` date formatting and the Swift 5.7 concurrency improvements without back-deployment complexity.

---

## Architecture

```
WeatherActivityApp/
├── Data/
│   ├── Network/
│   │   ├── GeocodingService.swift      # Open-Meteo geocoding API
│   │   ├── WeatherService.swift        # Open-Meteo forecast API
│   │   └── NetworkError.swift          # Typed network errors
│   └── Repositories/
│       └── WeatherRepository.swift     # Coordinates services + session cache
├── Domain/
│   ├── Models/
│   │   ├── Location.swift
│   │   ├── WeatherData.swift           # DailyWeather, WeatherForecast, WMOCode
│   │   └── Activity.swift              # ActivityType, ActivityRecommendation
│   └── UseCases/
│       └── ActivityRankingUseCase.swift # All scoring logic lives here
└── Presentation/
    ├── ViewModels/
    │   ├── LocationSearchViewModel.swift
    │   └── ActivityRecommendationViewModel.swift
    └── Views/
        ├── LocationSearchView.swift
        └── ActivityRecommendationView.swift
```

The architecture is MVVM with a lightweight clean-architecture layer separation:

- **Data layer** handles raw API I/O and decoding. Nothing in this layer leaks into the domain.
- **Domain layer** defines the app's models and contains the ranking use case. It has no import of UIKit or SwiftUI — it's plain Swift and trivially testable.
- **Presentation layer** contains SwiftUI views and `@MainActor` ObservableObject ViewModels. Views are stateless — they observe ViewModel state and forward events.

Dependency injection is constructor-based throughout. `AppCoordinator` (in `WeatherActivityApp.swift`) owns the dependency graph and wires everything up at app launch. No service locator, no global singletons.

---

## How to Build and Run

1. Clone the repo
2. Open `WeatherActivityApp.xcodeproj` in Xcode 15+
3. Select a simulator or device (iOS 15+)
4. `Cmd+R` to build and run

No API keys. No package dependencies added.

---

## How to Run Tests

```
Cmd+U  (Product → Test)
```

Or from the terminal:

```sh
xcodebuild test \
  -project WeatherActivityApp.xcodeproj \
  -scheme WeatherActivityApp \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```

### Test Strategy

Tests focus on the two most important layers: domain logic and ViewModel state transitions.

**`ActivityRankingUseCaseTests`** — pure unit tests, no mocks needed. Each test constructs a `DailyWeather` fixture and asserts that the computed score is directionally correct (e.g. perfect skiing conditions score > 0.8, thunderstorm scores very low for surfing). These tests are the most valuable — the scoring logic is where real bugs would live.

**`LocationSearchViewModelTests` / `ActivityRecommendationViewModelTests`** — use `MockWeatherRepository` and `MockActivityRankingUseCase` (defined in `TestHelpers.swift`). Tests verify state machine transitions: idle → loading → loaded/error, debounce behaviour, retry semantics, and reset.

I intentionally didn't write UI or snapshot tests for this submission. They would add meaningful coverage (especially for the section-based list layout) but the time/value trade-off favours correct domain and ViewModel coverage first.

---

## API Usage

### Geocoding
```
GET https://geocoding-api.open-meteo.com/v1/search
    ?name={query}&count=10&language=en&format=json
```
Returns up to 10 candidate cities with coordinates, country, and admin region.

### Forecast
```
GET https://api.open-meteo.com/v1/forecast
    ?latitude={lat}&longitude={lon}
    &daily=temperature_2m_max,temperature_2m_min,precipitation_sum,
           precipitation_probability_max,windspeed_10m_max,weathercode,
           snowfall_sum,cloudcover_mean
    &timezone=auto
    &forecast_days=7
```
Returns 7 days of daily aggregated weather. `timezone=auto` ensures dates align with the location's local time zone.

---

## Activity Recommendation Logic

Each activity is scored 0.0–1.0 using a weighted sum of weather factors. Scores are computed independently per day per activity then sorted descending within each day.

### Skiing (weights: temp 30%, snowfall 40%, visibility 20%, wind 10%)
Snowfall is the primary driver — fresh snow matters more than anything else. Temperature should be just below freezing (−5 to 0°C is ideal; above +5°C the snow becomes slushy). WMO codes 71–77 (snow events) are treated as a visibility/conditions bonus. Wind >40 km/h is a hard penaliser.

### Surfing (weights: temp 30%, wind 40%, precipitation 20%, safety 10%)
Wind is the dominant factor because it creates the swell. The sweet spot is 10–30 km/h. A thunderstorm (WMO ≥ 95) applies a hard safety discount to the score regardless of other conditions. Temperature should be 15–28°C for comfortable surfing.

### Outdoor Sightseeing (weights: temp 30%, rain 40%, cloud cover 20%, wind 10%)
Rain is the biggest deterrent. Zero precipitation scores 1.0; anything above 5mm scores very low. Temperature 10–25°C is the comfortable window. Cloud cover is factored but weighted lower than rain.

### Indoor Sightseeing (weights: rain 40%, temp 30%, weather code 20%, wind 10%)
Inversely correlated with outdoor conditions. It scores highest when it's raining heavily, very cold/hot, or there's a thunderstorm — i.e. when you'd rather be inside. On a perfect sunny day it still gets a baseline score (~0.45) because it's always a valid activity, just not the top pick.

---

## Assumptions

- Snowfall in the forecast (`snowfall_sum`) represents expected new snow that day. Ski resorts also benefit from existing base depth, which is not available from this API.
- `timezone=auto` means the dates in the response are already in the location's local timezone. The date formatter in `WeatherService` uses UTC offset 0 to parse the ISO date strings (YYYY-MM-DD) — this is correct because Open-Meteo returns date strings without a time component.
- "7 days" includes today. Day 0 is the current day.
- Scores are unitless and relative. A score of 0.85 means "excellent conditions for this activity", not a comparison across activities on a shared absolute scale.

---

##  Omissions

| Offline cache persistence | Added a session-level in-memory cache in `WeatherRepository` to avoid re-fetching the same city twice in a session. Persistent caching (UserDefaults/CoreData) would add meaningful complexity for a short-lived fetch. |
| Pull-to-refresh | The cache would need a bypass mechanism. Left out to keep the scope honest. |
| Snapshot tests | Valuable for catching unintended UI regressions, skipped here in favour of deeper domain coverage. |
| Used Combine only for the search debounce where it's the cleanest fit. Everything else is async/await. |


## AI Usage Disclosure

Used Copilot for some boilerplate generation (Decodable structs, test fixtures) and identity suitable scoring logic for different activities. But all architectural related things, scoring logic implementations, and test assertions were written and verified by hand. The code was reviewed line-by-line for correctness before submission.
