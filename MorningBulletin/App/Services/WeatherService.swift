import Foundation
import CoreLocation

// MARK: - Weather Service
class WeatherService: NSObject, ObservableObject {
    private let locationManager = CLLocationManager()
    @Published var currentLocation: CLLocation?

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    // MARK: - Request Location Permission
    func requestLocationPermission() {
        locationManager.requestWhenInUseAuthorization()
    }

    // MARK: - Fetch Weather by Coordinates
    func fetchWeather(latitude: Double, longitude: Double) async throws -> WeatherInfo {
        var components = URLComponents(string: "\(APIConfiguration.weatherAPIBaseURL)/weather")!
        components.queryItems = [
            URLQueryItem(name: "lat", value: "\(latitude)"),
            URLQueryItem(name: "lon", value: "\(longitude)"),
            URLQueryItem(name: "appid", value: APIConfiguration.weatherAPIKey),
            URLQueryItem(name: "units", value: "metric")
        ]

        guard let url = components.url else {
            throw WeatherError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw WeatherError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw WeatherError.requestFailed(statusCode: httpResponse.statusCode)
        }

        let weatherResponse = try JSONDecoder().decode(OpenWeatherResponse.self, from: data)

        return WeatherInfo(
            temperature: weatherResponse.main.temp,
            condition: weatherResponse.weather.first?.main ?? "Unknown",
            high: weatherResponse.main.tempMax,
            low: weatherResponse.main.tempMin,
            humidity: weatherResponse.main.humidity,
            location: weatherResponse.name
        )
    }

    // MARK: - Fetch Weather by City
    func fetchWeather(city: String, countryCode: String? = nil) async throws -> WeatherInfo {
        let query = countryCode != nil ? "\(city),\(countryCode!)" : city

        var components = URLComponents(string: "\(APIConfiguration.weatherAPIBaseURL)/weather")!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "appid", value: APIConfiguration.weatherAPIKey),
            URLQueryItem(name: "units", value: "metric")
        ]

        guard let url = components.url else {
            throw WeatherError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw WeatherError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw WeatherError.requestFailed(statusCode: httpResponse.statusCode)
        }

        let weatherResponse = try JSONDecoder().decode(OpenWeatherResponse.self, from: data)

        return WeatherInfo(
            temperature: weatherResponse.main.temp,
            condition: weatherResponse.weather.first?.main ?? "Unknown",
            high: weatherResponse.main.tempMax,
            low: weatherResponse.main.tempMin,
            humidity: weatherResponse.main.humidity,
            location: weatherResponse.name
        )
    }

    // MARK: - Fetch Current Location Weather
    func fetchCurrentLocationWeather() async throws -> WeatherInfo {
        // Request location if we don't have it
        if currentLocation == nil {
            locationManager.requestLocation()

            // Wait for location (with timeout)
            let startTime = Date()
            while currentLocation == nil && Date().timeIntervalSince(startTime) < 5.0 {
                try await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
            }

            guard let location = currentLocation else {
                throw WeatherError.locationUnavailable
            }

            return try await fetchWeather(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            )
        } else {
            return try await fetchWeather(
                latitude: currentLocation!.coordinate.latitude,
                longitude: currentLocation!.coordinate.longitude
            )
        }
    }

    // MARK: - Fetch Weather Forecast
    func fetchForecast(latitude: Double, longitude: Double, days: Int = 5) async throws -> [DailyForecast] {
        var components = URLComponents(string: "\(APIConfiguration.weatherAPIBaseURL)/forecast")!
        components.queryItems = [
            URLQueryItem(name: "lat", value: "\(latitude)"),
            URLQueryItem(name: "lon", value: "\(longitude)"),
            URLQueryItem(name: "appid", value: APIConfiguration.weatherAPIKey),
            URLQueryItem(name: "units", value: "metric"),
            URLQueryItem(name: "cnt", value: "\(days * 8)") // 8 forecasts per day (3-hour intervals)
        ]

        guard let url = components.url else {
            throw WeatherError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw WeatherError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw WeatherError.requestFailed(statusCode: httpResponse.statusCode)
        }

        let forecastResponse = try JSONDecoder().decode(OpenWeatherForecastResponse.self, from: data)

        // Group forecasts by day
        var dailyForecasts: [DailyForecast] = []
        let calendar = Calendar.current

        var currentDay: Date?
        var dayTemps: [Double] = []
        var dayConditions: [String] = []

        for forecast in forecastResponse.list {
            let forecastDate = Date(timeIntervalSince1970: TimeInterval(forecast.dt))
            let day = calendar.startOfDay(for: forecastDate)

            if currentDay == nil {
                currentDay = day
            }

            if day == currentDay {
                dayTemps.append(forecast.main.temp)
                if let condition = forecast.weather.first?.main {
                    dayConditions.append(condition)
                }
            } else {
                // Create forecast for previous day
                if let date = currentDay, !dayTemps.isEmpty {
                    let high = dayTemps.max() ?? 0
                    let low = dayTemps.min() ?? 0
                    let condition = mostCommon(in: dayConditions) ?? "Unknown"

                    dailyForecasts.append(DailyForecast(
                        date: date,
                        high: high,
                        low: low,
                        condition: condition
                    ))
                }

                // Start new day
                currentDay = day
                dayTemps = [forecast.main.temp]
                dayConditions = forecast.weather.first.map { [$0.main] } ?? []
            }
        }

        // Add last day
        if let date = currentDay, !dayTemps.isEmpty {
            let high = dayTemps.max() ?? 0
            let low = dayTemps.min() ?? 0
            let condition = mostCommon(in: dayConditions) ?? "Unknown"

            dailyForecasts.append(DailyForecast(
                date: date,
                high: high,
                low: low,
                condition: condition
            ))
        }

        return dailyForecasts
    }

    // MARK: - Helper: Most Common Element
    private func mostCommon<T: Hashable>(in array: [T]) -> T? {
        let counts = array.reduce(into: [:]) { $0[$1, default: 0] += 1 }
        return counts.max(by: { $0.value < $1.value })?.key
    }
}

// MARK: - CLLocationManagerDelegate
extension WeatherService: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in
            self.currentLocation = locations.first
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error.localizedDescription)")
    }
}

// MARK: - OpenWeather Response Models
private struct OpenWeatherResponse: Codable {
    let coord: Coordinates
    let weather: [Weather]
    let main: MainWeather
    let name: String
}

private struct OpenWeatherForecastResponse: Codable {
    let list: [ForecastItem]
}

private struct ForecastItem: Codable {
    let dt: Int
    let main: MainWeather
    let weather: [Weather]
}

private struct Coordinates: Codable {
    let lon: Double
    let lat: Double
}

private struct Weather: Codable {
    let id: Int
    let main: String
    let description: String
    let icon: String
}

private struct MainWeather: Codable {
    let temp: Double
    let tempMin: Double
    let tempMax: Double
    let humidity: Int

    enum CodingKeys: String, CodingKey {
        case temp
        case tempMin = "temp_min"
        case tempMax = "temp_max"
        case humidity
    }
}

// MARK: - Daily Forecast Model
struct DailyForecast: Identifiable {
    let id = UUID()
    let date: Date
    let high: Double
    let low: Double
    let condition: String
}

// MARK: - Weather Error
enum WeatherError: LocalizedError {
    case invalidURL
    case invalidResponse
    case requestFailed(statusCode: Int)
    case locationUnavailable

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid weather API URL"
        case .invalidResponse:
            return "Invalid response from weather API"
        case .requestFailed(let statusCode):
            return "Weather request failed with status code: \(statusCode)"
        case .locationUnavailable:
            return "Unable to determine current location"
        }
    }
}
