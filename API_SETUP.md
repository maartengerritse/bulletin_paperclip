# API Setup Instructions

This document provides step-by-step instructions for setting up the required API integrations for the Morning Bulletin app.

## Overview

The Morning Bulletin app integrates with the following services:
- **Google Calendar** - For calendar events
- **Gmail** - For email summaries
- **News API** - For news headlines
- **OpenWeatherMap** - For weather information

## Prerequisites

You'll need accounts for:
1. Google Cloud Console (for Google Calendar and Gmail)
2. NewsAPI.org (free tier available)
3. OpenWeatherMap.org (free tier available)

## 1. Google OAuth Setup (Calendar & Gmail)

### Step 1: Create a Google Cloud Project

1. Go to the [Google Cloud Console](https://console.cloud.google.com/)
2. Click "Create Project" or select an existing project
3. Give your project a name (e.g., "Morning Bulletin")
4. Click "Create"

### Step 2: Enable Required APIs

1. In the Google Cloud Console, go to "APIs & Services" > "Library"
2. Search for and enable:
   - **Google Calendar API**
   - **Gmail API**

### Step 3: Create OAuth 2.0 Credentials

1. Go to "APIs & Services" > "Credentials"
2. Click "Create Credentials" > "OAuth client ID"
3. If prompted, configure the OAuth consent screen:
   - User Type: External (for testing) or Internal (for organization use)
   - Fill in the required fields (App name, user support email, developer contact)
   - Add scopes: `calendar.readonly` and `gmail.readonly`
   - Add test users (your email addresses) if using External
4. For Application type, select **iOS**
5. Enter a name for the OAuth client (e.g., "Morning Bulletin iOS")
6. Enter your app's Bundle ID (found in Xcode)
7. Click "Create"
8. Copy the **Client ID** - you'll need this in the next step

### Step 4: Configure the App

1. Open `MorningBulletin/App/Services/APIConfiguration.swift`
2. Replace `YOUR_GOOGLE_CLIENT_ID` with your actual Google Client ID:
   ```swift
   static let googleClientID = "1234567890-abcdefghijklmnopqrstuvwxyz.apps.googleusercontent.com"
   ```
3. Update the redirect URI to match your Client ID:
   ```swift
   static let googleRedirectURI = "com.googleusercontent.apps.1234567890-abcdefghijklmnopqrstuvwxyz:/oauthredirect"
   ```

### Step 5: Update Info.plist

1. Open `MorningBulletin/App/Info.plist`
2. Find the `CFBundleURLSchemes` array
3. Replace `YOUR_CLIENT_ID` with your Google Client ID (the numeric part):
   ```xml
   <string>com.googleusercontent.apps.1234567890-abcdefghijklmnopqrstuvwxyz</string>
   ```

## 2. News API Setup

### Step 1: Get an API Key

1. Go to [NewsAPI.org](https://newsapi.org/)
2. Click "Get API Key"
3. Sign up for a free account
4. Copy your API key from the dashboard

### Step 2: Configure the App

1. Open `MorningBulletin/App/Services/APIConfiguration.swift`
2. Replace `YOUR_NEWS_API_KEY` with your actual News API key:
   ```swift
   static let newsAPIKey = "your_news_api_key_here"
   ```

**Note:** The free tier of News API has these limitations:
- 100 requests per day
- Only shows articles from the last month
- Cannot be used in production (development/testing only)

For production use, consider upgrading to a paid plan.

## 3. OpenWeatherMap API Setup

### Step 1: Get an API Key

1. Go to [OpenWeatherMap.org](https://openweathermap.org/api)
2. Click "Sign Up" and create a free account
3. After signing up, go to "API keys" in your account dashboard
4. Copy your default API key (or create a new one)

### Step 2: Configure the App

1. Open `MorningBulletin/App/Services/APIConfiguration.swift`
2. Replace `YOUR_OPENWEATHERMAP_API_KEY` with your actual API key:
   ```swift
   static let weatherAPIKey = "your_openweathermap_api_key_here"
   ```

**Note:** The free tier includes:
- 60 calls per minute
- 1,000,000 calls per month
- Current weather data and 5-day forecast

## Testing the Integration

### 1. Build and Run

1. Open the project in Xcode
2. Select a simulator or physical device
3. Build and run the app (Cmd+R)

### 2. Connect Your Accounts

1. Tap the settings icon (gear) in the top right
2. Navigate to the "Sources" tab
3. Tap "Connect" next to "Google Account"
4. Sign in with your Google account
5. Grant the requested permissions (Calendar and Gmail read access)

### 3. Verify Data

1. Return to the main bulletin view
2. You should now see:
   - Real weather data for your location
   - Your actual calendar events for today
   - Recent unread emails from your Gmail
   - Current news headlines

## Troubleshooting

### Google OAuth Issues

**Problem:** "Invalid client" or "redirect_uri_mismatch" error

**Solution:**
- Verify your Client ID is correctly copied
- Ensure the redirect URI in `APIConfiguration.swift` matches exactly with what's in Info.plist
- Check that your Bundle ID matches what you configured in Google Cloud Console

**Problem:** Not seeing any calendar events or emails

**Solution:**
- Check that you enabled both Google Calendar API and Gmail API
- Verify you granted the app permission to access Calendar and Gmail
- Ensure you have events/emails in your account

### News API Issues

**Problem:** News not loading

**Solution:**
- Verify your API key is valid
- Check you haven't exceeded the free tier limit (100 requests/day)
- Ensure you have an internet connection

### Weather API Issues

**Problem:** Weather not loading

**Solution:**
- Verify your API key is valid
- Check that location permissions are granted
- It can take a few minutes for new API keys to activate

**Problem:** Location permission denied

**Solution:**
- Go to Settings > Privacy > Location Services
- Find "Morning Bulletin" and set to "While Using the App"

## API Rate Limits Summary

| Service | Free Tier Limit |
|---------|----------------|
| Google Calendar | 1,000,000 queries/day |
| Gmail | 1 billion queries/day |
| News API | 100 requests/day |
| OpenWeatherMap | 60 calls/minute, 1M/month |

## Security Notes

- Never commit your API keys to version control
- Consider using environment variables or a secure configuration file for production
- The `APIConfiguration.swift` file should be added to `.gitignore`
- For production apps, implement proper key rotation and management

## Additional Resources

- [Google OAuth 2.0 Documentation](https://developers.google.com/identity/protocols/oauth2)
- [Google Calendar API Documentation](https://developers.google.com/calendar)
- [Gmail API Documentation](https://developers.google.com/gmail/api)
- [News API Documentation](https://newsapi.org/docs)
- [OpenWeatherMap API Documentation](https://openweathermap.org/api)

## Support

If you encounter issues not covered in this guide:
1. Check the Xcode console for error messages
2. Verify all API keys are correctly configured
3. Ensure your device/simulator has internet connectivity
4. Check that all required permissions are granted
