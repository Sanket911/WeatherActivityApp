import XCTest
@testable import WeatherActivityApp

final class ActivityRankingUseCaseTests: XCTestCase {
    var sut: ActivityRankingUseCase!

    override func setUp() {
        super.setUp()
        sut = ActivityRankingUseCase()
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - Skiing

    func testSkiing_perfectConditions_scoresHigh() {
        let weather = makeWeather(temperatureMax: -2, temperatureMin: -8, windSpeedMax: 15, weatherCode: 0, snowfall: 15)
        let result = sut.rankActivities(for: forecast([weather]))
        let rec = skiing(from: result)
        XCTAssertGreaterThan(rec.score, 0.8)
    }

    func testSkiing_warmAndNoSnow_scoresLow() {
        let weather = makeWeather(temperatureMax: 10, temperatureMin: 5, windSpeedMax: 10, weatherCode: 0, snowfall: 0)
        let rec = skiing(from: sut.rankActivities(for: forecast([weather])))
        XCTAssertLessThan(rec.score, 0.5)
    }

    func testSkiing_dangerouslyWindy_penalisesScore() {
        let calm = makeWeather(temperatureMax: -2, temperatureMin: -8, windSpeedMax: 10, snowfall: 12)
        let windy = makeWeather(temperatureMax: -2, temperatureMin: -8, windSpeedMax: 60, snowfall: 12)
        let calmScore = skiing(from: sut.rankActivities(for: forecast([calm]))).score
        let windyScore = skiing(from: sut.rankActivities(for: forecast([windy]))).score
        XCTAssertGreaterThan(calmScore, windyScore)
    }

    // MARK: - Surfing

    func testSurfing_goodWind_scoresHigh() {
        let weather = makeWeather(temperatureMax: 25, temperatureMin: 20, windSpeedMax: 20, weatherCode: 1)
        let rec = surfing(from: sut.rankActivities(for: forecast([weather])))
        XCTAssertGreaterThan(rec.score, 0.7)
    }

    func testSurfing_thunderstorm_scoresVeryLow() {
        let weather = makeWeather(temperatureMax: 25, temperatureMin: 20, precipitationSum: 20, windSpeedMax: 60, weatherCode: 95)
        let rec = surfing(from: sut.rankActivities(for: forecast([weather])))
        XCTAssertLessThan(rec.score, 0.5)
    }

    func testSurfing_calmWind_lowerThanModerateWind() {
        let calm = makeWeather(temperatureMax: 22, temperatureMin: 18, windSpeedMax: 5)
        let moderate = makeWeather(temperatureMax: 22, temperatureMin: 18, windSpeedMax: 20)
        let calmScore = surfing(from: sut.rankActivities(for: forecast([calm]))).score
        let moderateScore = surfing(from: sut.rankActivities(for: forecast([moderate]))).score
        XCTAssertLessThan(calmScore, moderateScore)
    }

    // MARK: - Outdoor Sightseeing

    func testOutdoor_clearAndMild_scoresHigh() {
        let weather = makeWeather(temperatureMax: 22, temperatureMin: 18, precipitationSum: 0, windSpeedMax: 10, weatherCode: 0, cloudCover: 20)
        let rec = outdoor(from: sut.rankActivities(for: forecast([weather])))
        XCTAssertGreaterThan(rec.score, 0.8)
    }

    func testOutdoor_heavyRain_scoresLow() {
        // Heavy rain + overcast + cold: all three outdoor deterrents combined
        let weather = makeWeather(temperatureMax: 7, temperatureMin: 3, precipitationSum: 25, windSpeedMax: 20, weatherCode: 63, cloudCover: 90)
        let rec = outdoor(from: sut.rankActivities(for: forecast([weather])))
        XCTAssertLessThan(rec.score, 0.5)
    }

    // MARK: - Indoor Sightseeing

    func testIndoor_badOutdoorWeather_scoresHigh() {
        let weather = makeWeather(temperatureMax: 2, temperatureMin: -2, precipitationSum: 25, windSpeedMax: 50, weatherCode: 95)
        let rec = indoor(from: sut.rankActivities(for: forecast([weather])))
        XCTAssertGreaterThan(rec.score, 0.7)
    }

    func testIndoor_perfectSunnyDay_scoresLowerThanOutdoor() {
        let weather = makeWeather(temperatureMax: 22, temperatureMin: 18, precipitationSum: 0, windSpeedMax: 10, weatherCode: 0)
        let recs = sut.rankActivities(for: forecast([weather])).first!.activities
        let indoorScore = recs.first { $0.activityType == .indoorSightseeing }!.score
        let outdoorScore = recs.first { $0.activityType == .outdoorSightseeing }!.score
        XCTAssertLessThan(indoorScore, outdoorScore)
    }

    // MARK: - General

    func testRankActivities_returns7Days() {
        let days = (0..<7).map { _ in makeWeather() }
        XCTAssertEqual(sut.rankActivities(for: forecast(days)).count, 7)
    }

    func testEachDay_containsAllFourActivities() {
        let result = sut.rankActivities(for: forecast([makeWeather()]))
        XCTAssertEqual(result.first?.activities.count, 4)
    }

    func testActivities_sortedByScoreDescending() {
        let result = sut.rankActivities(for: forecast([makeWeather()]))
        let scores = result.first!.activities.map(\.score)
        XCTAssertEqual(scores, scores.sorted(by: >))
    }

    // MARK: - Helpers

    private func forecast(_ days: [DailyWeather]) -> WeatherForecast {
        WeatherForecast(location: makeLocation(), dailyWeather: days, timezone: "UTC")
    }

    private func skiing(from results: [DailyActivityRecommendations]) -> ActivityRecommendation {
        results.first!.activities.first { $0.activityType == .skiing }!
    }
    private func surfing(from results: [DailyActivityRecommendations]) -> ActivityRecommendation {
        results.first!.activities.first { $0.activityType == .surfing }!
    }
    private func outdoor(from results: [DailyActivityRecommendations]) -> ActivityRecommendation {
        results.first!.activities.first { $0.activityType == .outdoorSightseeing }!
    }
    private func indoor(from results: [DailyActivityRecommendations]) -> ActivityRecommendation {
        results.first!.activities.first { $0.activityType == .indoorSightseeing }!
    }
}
