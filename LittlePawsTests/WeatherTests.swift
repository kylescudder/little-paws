import XCTest
@testable import AppUnderTest

final class WeatherTests: XCTestCase {
    private var calendar: Calendar {
        var value=Calendar(identifier:.gregorian)
        value.timeZone=TimeZone(secondsFromGMT:0)!
        return value
    }
    func testAllMonthBoundariesUseCalendarSeasons() {
        let expected: [CafeSeason] = [.winter,.winter,.spring,.spring,.spring,.summer,.summer,.summer,.autumn,.autumn,.autumn,.winter]
        for month in 1...12 {
            let date=calendar.date(from:DateComponents(year:2026,month:month,day:1))!
            XCTAssertEqual(CafeSeason(date:date,calendar:calendar),expected[month-1])
        }
    }
    func testLocalTimezoneControlsSeasonAtMidnight() {
        let instant=Date(timeIntervalSince1970:1772325000) // March 1 UTC, February 28 west of UTC.
        var west=calendar
        west.timeZone=TimeZone(secondsFromGMT:-8*3600)!
        XCTAssertEqual(CafeSeason(date:instant,calendar:calendar),.spring)
        XCTAssertEqual(CafeSeason(date:instant,calendar:west),.winter)
    }
    func testMultiDayWeatherOnlyAdvancesOnSuccessfulNextMorning() {
        var world=Neighborhood()
        world.weather=CafeWeather(kind:.rain,daysRemaining:3)
        world.nextDay(season:.autumn)
        XCTAssertEqual(world.weather?.daysRemaining,3)
        for remaining in [2,1] {
            world.phase = .review
            world.locations[0].state.phase = .review
            world.nextDay(season:.autumn)
            XCTAssertEqual(world.weather?.kind,.rain)
            XCTAssertEqual(world.weather?.daysRemaining,remaining)
        }
        world.phase = .review
        world.locations[0].state.phase = .review
        world.nextDay(season:.autumn)
        XCTAssertNotEqual(world.weather?.seed,17)
        XCTAssertTrue((1...3).contains(world.weather!.daysRemaining))
    }
    func testAllSeasonsGenerateVariedForecastsAndMultiDaySpellsDeterministically() {
        for season in CafeSeason.allCases {
            var first=CafeWeather(seed:42,season:season), second=first
            var kinds=Set<WeatherKind>(), lengths=Set<Int>()
            for _ in 0..<100 {
                kinds.insert(first.kind); lengths.insert(first.daysRemaining)
                first.advance(season:season); second.advance(season:season)
                XCTAssertEqual(first,second)
                if season != .winter { XCTAssertNotEqual(first.kind,.snow) }
            }
            XCTAssertGreaterThanOrEqual(kinds.count,4)
            XCTAssertEqual(lengths,[1,2,3])
        }
    }
    func testGustsArePeriodicWithQuietIntervals() {
        for kind in WeatherKind.allCases {
            let weather=CafeWeather(kind:kind,daysRemaining:2)
            let values=(0..<96).map { weather.gust(at:Double($0)) }
            XCTAssertTrue(values.contains(0))
            XCTAssertTrue(values.contains { $0 > 0.2 })
            XCTAssertEqual(weather.gust(at:5),weather.gust(at:53),accuracy:0.0001)
        }
    }
    func testSeasonChangeConvertsSnowWithoutConsumingItsDays() {
        var weather=CafeWeather(kind:.snow,daysRemaining:3)
        weather.adapt(to:.summer)
        XCTAssertEqual(weather.kind,.rain)
        XCTAssertEqual(weather.daysRemaining,3)
        XCTAssertEqual(weather.seed,17)
    }
    func testWeatherSharedByAllLocationsAndUnaffectedByVisitsOrServiceTicks() {
        var world=Neighborhood()
        world.coins=4000
        world.locations[0].state.reputation=80
        let forecast=CafeWeather(kind:.rain,daysRemaining:3)
        world.weather=forecast
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertNil(world.visit("bookshop"))
        XCTAssertNil(world.openDay())
        world.advance(100)
        XCTAssertEqual(world.weather,forecast)
    }
}

@MainActor final class WeatherPersistenceTests: XCTestCase {
    private func date(_ month: Int) -> Date { Calendar.current.date(from:DateComponents(year:2026,month:month,day:15))! }
    func testSaveReloadKeepsWeatherAndRemainingDaysDespiteElapsedRealTime() throws {
        let url=FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".json")
        defer { try? FileManager.default.removeItem(at:url) }
        let store=GameStore(saveURL:url,date:date(10))
        let forecast=CafeWeather(kind:.rain,daysRemaining:3,seed:543)
        store.neighborhood.weather=forecast
        store.save()
        let reloaded=GameStore(saveURL:url,date:date(11))
        XCTAssertNil(reloaded.saveWarning)
        XCTAssertEqual(reloaded.weather,forecast)
        XCTAssertEqual(reloaded.game.day,1)
        XCTAssertEqual(reloaded.season,.autumn)
    }
    func testOldNeighborhoodWithoutWeatherLoadsWithoutResettingProgress() throws {
        let url=FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".json")
        defer { try? FileManager.default.removeItem(at:url) }
        var world=Neighborhood()
        world.coins=2345
        world.locations[0].state.day=12
        var json=try JSONSerialization.jsonObject(with:JSONEncoder().encode(world)) as! [String:Any]
        json.removeValue(forKey:"weather")
        try JSONSerialization.data(withJSONObject:json).write(to:url)
        let store=GameStore(saveURL:url,date:date(1))
        XCTAssertNil(store.saveWarning)
        XCTAssertEqual(store.game.day,12)
        XCTAssertEqual(store.neighborhood.coins,2345)
        XCTAssertNotNil(store.neighborhood.weather)
        store.save()
        XCTAssertEqual(GameStore(saveURL:url,date:date(1)).weather,store.weather)
    }
    func testForegroundCalendarRefreshChangesSceneryWithoutAdvancingCafeOrForecast() throws {
        let url=FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".json")
        defer { try? FileManager.default.removeItem(at:url) }
        let store=GameStore(saveURL:url,date:date(10))
        store.neighborhood.weather=CafeWeather(kind:.rain,daysRemaining:3)
        store.refreshCalendar(date(1))
        XCTAssertEqual(store.season,.winter)
        XCTAssertEqual(store.game.day,1)
        XCTAssertEqual(store.weather.daysRemaining,3)
        store.neighborhood.weather=CafeWeather(kind:.snow,daysRemaining:2)
        store.refreshCalendar(date(7))
        XCTAssertEqual(store.season,.summer)
        XCTAssertEqual(store.weather.kind,.rain)
        XCTAssertEqual(store.weather.daysRemaining,2)
    }
}
