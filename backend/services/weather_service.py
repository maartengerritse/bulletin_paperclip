from typing import Dict, Any, Optional
import requests


def fetch_weather_data(
    latitude: float, longitude: float
) -> Optional[Dict[str, Any]]:
    """
    Fetch weather data from Open-Meteo API including current conditions and daily forecast.

    Args:
        latitude: Latitude coordinate
        longitude: Longitude coordinate

    Returns:
        Dictionary with weather data:
        - temperature: current temperature in Celsius
        - temperature_unit: unit (°C)
        - weather_code: WMO weather code
        - weather_description: human-readable description
        - wind_speed: wind speed in km/h
        - wind_direction: wind direction in degrees
        - precipitation: precipitation in mm
        - humidity: relative humidity in %
        - conditions: overall conditions (e.g., "Clear", "Cloudy", "Rainy")
        - high: today's high temperature in Celsius
        - low: today's low temperature in Celsius
        - location: city/town name
    """
    try:
        # Open-Meteo API endpoint
        url = "https://api.open-meteo.com/v1/forecast"

        # Request current weather data and daily forecast
        params = {
            "latitude": latitude,
            "longitude": longitude,
            "current": [
                "temperature_2m",
                "relative_humidity_2m",
                "precipitation",
                "weather_code",
                "wind_speed_10m",
                "wind_direction_10m"
            ],
            "daily": [
                "temperature_2m_max",
                "temperature_2m_min"
            ],
            "timezone": "auto",
            "forecast_days": 1
        }

        response = requests.get(url, params=params, timeout=10)
        response.raise_for_status()

        data = response.json()
        current = data.get("current", {})
        daily = data.get("daily", {})

        # Map WMO weather codes to descriptions
        weather_code = current.get("weather_code", 0)
        weather_description = get_weather_description(weather_code)
        conditions = get_weather_conditions(weather_code)

        # Get today's high and low temperatures
        high_temp = daily.get("temperature_2m_max", [None])[0]
        low_temp = daily.get("temperature_2m_min", [None])[0]

        # Get location name from reverse geocoding
        location_name = get_location_name(latitude, longitude)

        return {
            "temperature": current.get("temperature_2m"),
            "temperature_unit": "°C",
            "weather_code": weather_code,
            "weather_description": weather_description,
            "condition": weather_description,  # iOS app expects "condition"
            "conditions": conditions,
            "wind_speed": current.get("wind_speed_10m"),
            "wind_direction": current.get("wind_direction_10m"),
            "precipitation": current.get("precipitation"),
            "humidity": current.get("relative_humidity_2m"),
            "high": high_temp,
            "low": low_temp,
            "location": location_name,
            "latitude": latitude,
            "longitude": longitude
        }

    except requests.RequestException as e:
        print(f"Error fetching weather data: {e}")
        return None
    except Exception as e:
        print(f"Unexpected error fetching weather: {e}")
        return None


def get_location_name(latitude: float, longitude: float) -> str:
    """
    Get location name (city/town) from coordinates using OpenStreetMap Nominatim API.

    Args:
        latitude: Latitude coordinate
        longitude: Longitude coordinate

    Returns:
        Location name (city/town) or formatted coordinates if lookup fails
    """
    try:
        # OpenStreetMap Nominatim reverse geocoding
        url = "https://nominatim.openstreetmap.org/reverse"

        params = {
            "lat": latitude,
            "lon": longitude,
            "format": "json",
            "zoom": 10  # City level
        }

        headers = {
            "User-Agent": "MorningBulletin/1.0"  # Nominatim requires a user agent
        }

        response = requests.get(url, params=params, headers=headers, timeout=5)
        response.raise_for_status()

        data = response.json()

        # Try to extract city/town name from address components
        address = data.get("address", {})

        # Try different address components in order of preference
        city = (address.get("city") or
                address.get("town") or
                address.get("village") or
                address.get("municipality") or
                address.get("county"))

        country = address.get("country")

        # Build location string
        if city and country:
            return f"{city}, {country}"
        elif city:
            return city
        elif country:
            return country
        else:
            # Fallback to display_name if available
            display_name = data.get("display_name", "")
            if display_name:
                # Take first part of display name (usually city)
                parts = display_name.split(",")
                if parts:
                    return parts[0].strip()

            return f"{latitude:.2f}°, {longitude:.2f}°"

    except Exception as e:
        print(f"Error fetching location name: {e}")
        import traceback
        traceback.print_exc()
        return f"{latitude:.2f}°, {longitude:.2f}°"


def get_weather_description(weather_code: int) -> str:
    """
    Convert WMO weather code to human-readable description.

    WMO Weather interpretation codes (WW):
    0: Clear sky
    1, 2, 3: Mainly clear, partly cloudy, and overcast
    45, 48: Fog and depositing rime fog
    51, 53, 55: Drizzle: Light, moderate, and dense intensity
    56, 57: Freezing Drizzle: Light and dense intensity
    61, 63, 65: Rain: Slight, moderate and heavy intensity
    66, 67: Freezing Rain: Light and heavy intensity
    71, 73, 75: Snow fall: Slight, moderate, and heavy intensity
    77: Snow grains
    80, 81, 82: Rain showers: Slight, moderate, and violent
    85, 86: Snow showers slight and heavy
    95: Thunderstorm: Slight or moderate
    96, 99: Thunderstorm with slight and heavy hail
    """
    descriptions = {
        0: "Clear sky",
        1: "Mainly clear",
        2: "Partly cloudy",
        3: "Overcast",
        45: "Foggy",
        48: "Depositing rime fog",
        51: "Light drizzle",
        53: "Moderate drizzle",
        55: "Dense drizzle",
        56: "Light freezing drizzle",
        57: "Dense freezing drizzle",
        61: "Slight rain",
        63: "Moderate rain",
        65: "Heavy rain",
        66: "Light freezing rain",
        67: "Heavy freezing rain",
        71: "Slight snow fall",
        73: "Moderate snow fall",
        75: "Heavy snow fall",
        77: "Snow grains",
        80: "Slight rain showers",
        81: "Moderate rain showers",
        82: "Violent rain showers",
        85: "Slight snow showers",
        86: "Heavy snow showers",
        95: "Thunderstorm",
        96: "Thunderstorm with slight hail",
        99: "Thunderstorm with heavy hail"
    }
    return descriptions.get(weather_code, "Unknown")


def get_weather_conditions(weather_code: int) -> str:
    """
    Convert WMO weather code to simplified conditions category.
    """
    if weather_code == 0:
        return "Clear"
    elif weather_code in [1, 2]:
        return "Partly Cloudy"
    elif weather_code == 3:
        return "Cloudy"
    elif weather_code in [45, 48]:
        return "Foggy"
    elif weather_code in [51, 53, 55, 56, 57]:
        return "Drizzle"
    elif weather_code in [61, 63, 65, 66, 67, 80, 81, 82]:
        return "Rainy"
    elif weather_code in [71, 73, 75, 77, 85, 86]:
        return "Snowy"
    elif weather_code in [95, 96, 99]:
        return "Stormy"
    else:
        return "Unknown"
