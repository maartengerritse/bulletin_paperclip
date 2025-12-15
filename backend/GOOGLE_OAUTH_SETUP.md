# Google OAuth Setup for Backend

## The Problem

The backend needs to access Gmail and Calendar APIs on behalf of users. However, the existing Google OAuth client (`934457464450-krmoglsd6a024a96no41rpm17mgek7k0`) is configured as an **iOS application client**, which doesn't have a client secret.

For server-side OAuth flows, we need a **Web application client** which includes both a client ID and client secret.

## Solution: Create a Web OAuth Client

### Step 1: Go to Google Cloud Console

1. Navigate to [Google Cloud Console](https://console.cloud.google.com)
2. Select your project (the same one with the iOS client)
3. Go to **APIs & Services** → **Credentials**

### Step 2: Create OAuth 2.0 Client ID

1. Click **+ CREATE CREDENTIALS** → **OAuth client ID**
2. Select **Application type**: **Web application**
3. Give it a name like "Morning Bulletin Backend"
4. Under **Authorized redirect URIs**, add:
   ```
   http://localhost:8000/auth/google/callback
   ```
5. Click **CREATE**
6. Copy the **Client ID** and **Client Secret** that appear

### Step 3: Configure Backend

Update the `/Users/maartengerritse/bulletin-backend/.env` file:

```bash
# Replace these with your Web OAuth client credentials
GOOGLE_CLIENT_ID=your-web-client-id-here.apps.googleusercontent.com
GOOGLE_CLIENT_SECRET=your-web-client-secret-here
GOOGLE_REDIRECT_URI=http://localhost:8000/auth/google/callback
```

### Step 4: Enable Required APIs

Make sure these APIs are enabled in Google Cloud Console:

1. **Gmail API**
2. **Google Calendar API**

Go to **APIs & Services** → **Library** and search for each, then click **ENABLE**.

### Step 5: Configure OAuth Consent Screen

1. Go to **APIs & Services** → **OAuth consent screen**
2. Add the following scopes:
   - `https://www.googleapis.com/auth/gmail.readonly`
   - `https://www.googleapis.com/auth/calendar.readonly`
3. Add test users if your app is in testing mode

## OAuth Flow for Backend

Once configured, users will need to authorize the backend separately:

1. User navigates to: `http://localhost:8000/auth/google/authorize?user_id={their_user_id}`
2. Backend redirects to Google OAuth consent screen
3. User grants Gmail and Calendar permissions
4. Google redirects back to backend at `/auth/google/callback`
5. Backend exchanges authorization code for access token and refresh token
6. Backend stores tokens in `external_accounts` table
7. User sees success message and can close the browser
8. Backend can now fetch emails and calendar events on behalf of user

### Using the OAuth Endpoints

**Start Authorization:**
```
GET http://localhost:8000/auth/google/authorize?user_id={user_id}
```

**Check Authorization Status:**
```
GET http://localhost:8000/auth/google/status/{user_id}
```

Response:
```json
{
  "connected": true,
  "provider": "google",
  "has_refresh_token": true,
  "is_expired": false,
  "expires_at": "2025-12-09T12:00:00",
  "scopes": [
    "https://www.googleapis.com/auth/gmail.readonly",
    "https://www.googleapis.com/auth/calendar.readonly",
    "https://www.googleapis.com/auth/userinfo.email"
  ]
}
```

## Important Notes

- The Web OAuth client is **separate** from the iOS OAuth client
- Users will authorize both:
  - iOS app (for direct Gmail/Calendar access if needed)
  - Backend (for bulletin generation)
- The backend stores and manages its own OAuth tokens
- Refresh tokens are automatically refreshed when expired
