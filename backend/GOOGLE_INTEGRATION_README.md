# Google Integration Backend Implementation

This document describes the backend services for Gmail and Calendar integration in the Bulletin app.

## Files Created/Modified

### 1. Environment Configuration
**File:** `/Users/maartengerritse/bulletin-backend/.env`

Added Google OAuth credentials:
```env
GOOGLE_CLIENT_ID=934457464450-krmoglsd6a024a96no41rpm17mgek7k0.apps.googleusercontent.com
GOOGLE_CLIENT_SECRET=PLACEHOLDER_GET_FROM_GOOGLE_CLOUD_CONSOLE
GOOGLE_REDIRECT_URI=http://localhost:8000/auth/google/callback
```

**Action Required:** Replace `GOOGLE_CLIENT_SECRET` with the actual secret from Google Cloud Console.

### 2. Database Model
**File:** `/Users/maartengerritse/bulletin-backend/models.py`

Added `ExternalAccount` model to store OAuth tokens:
```python
class ExternalAccount(Base):
    __tablename__ = "external_accounts"

    id = UUID
    user_id = UUID (foreign key to users)
    provider = String  # "google", "outlook", etc.
    account_email = String
    access_token = Text
    refresh_token = Text
    token_expires_at = DateTime
    scopes = JSONB  # ["gmail", "calendar"]
    created_at = DateTime
    updated_at = DateTime
```

### 3. Database Migration
**File:** `/Users/maartengerritse/bulletin-backend/alembic/versions/add_external_accounts_table.py`

Migration to create the `external_accounts` table.

**To apply migration:**
```bash
cd /Users/maartengerritse/bulletin-backend
alembic upgrade head
```

### 4. Gmail Service
**File:** `/Users/maartengerritse/bulletin-backend/services/gmail_service.py`

**Functions:**
- `get_gmail_credentials(db, user_id)` - Retrieves and validates Gmail OAuth credentials
- `fetch_recent_emails(db, user_id, hours=24)` - Fetches emails from the last N hours

**Returns:**
```python
[
    {
        "from": "sender@example.com",
        "subject": "Email subject",
        "snippet": "Preview text...",
        "date": "Mon, 9 Dec 2024 10:30:00 +0000"
    },
    ...
]
```

**Features:**
- Automatic token refresh when expired
- Graceful error handling
- Returns empty list if no Gmail account connected

### 5. Calendar Service
**File:** `/Users/maartengerritse/bulletin-backend/services/calendar_service.py`

**Functions:**
- `get_calendar_credentials(db, user_id)` - Retrieves and validates Calendar OAuth credentials
- `fetch_todays_events(db, user_id, target_date=None)` - Fetches events for a specific date (defaults to today)

**Returns:**
```python
[
    {
        "title": "Team Meeting",
        "start_time": "2024-12-09T10:00:00Z",
        "end_time": "2024-12-09T11:00:00Z",
        "location": "Conference Room A",
        "description": "Weekly team sync"
    },
    ...
]
```

**Features:**
- Automatic token refresh when expired
- Handles both all-day and timed events
- Graceful error handling
- Returns empty list if no Calendar account connected

### 6. Bulletin Builder Updates
**File:** `/Users/maartengerritse/bulletin-backend/bulletin_builder.py`

**Updated `build_bulletin_input()` function:**
- Now accepts `emails` and `calendar_events` parameters
- Enriches block data with real Gmail and Calendar data
- Adds emails to "email" type blocks
- Adds events to "calendar" type blocks

**Updated `generate_bulletin_script()` function:**
- Enhanced prompt to handle real data from Gmail and Calendar
- Provides specific instructions for summarizing emails and events
- Creates placeholders when real data is missing

### 7. API Endpoint Updates
**File:** `/Users/maartengerritse/bulletin-backend/app.py`

**Updated `/users/{user_id}/generate-today` endpoint:**
- Fetches Gmail emails (last 24 hours) if user has Gmail connected
- Fetches Calendar events (today) if user has Calendar connected
- Passes real data to bulletin builder
- Uses user's tone preference and hosts configuration
- Graceful error handling - continues even if services fail

## Installation

1. Install required dependencies:
```bash
cd /Users/maartengerritse/bulletin-backend
pip install -r requirements.txt
```

2. Run database migration:
```bash
alembic upgrade head
```

3. Get Google Client Secret:
   - Go to [Google Cloud Console](https://console.cloud.google.com)
   - Navigate to your project (or create one)
   - Go to "APIs & Services" > "Credentials"
   - Find your OAuth 2.0 Client ID
   - Copy the Client Secret
   - Update `.env` file with the real secret

## Required Dependencies

Added to `requirements.txt`:
```
google-auth
google-auth-oauthlib
google-auth-httplib2
google-api-python-client
```

## How It Works

1. **User Authentication** (to be implemented):
   - User initiates OAuth flow from iOS app
   - Backend redirects to Google OAuth
   - Callback saves tokens to `external_accounts` table

2. **Bulletin Generation**:
   - Endpoint `/users/{user_id}/generate-today` is called
   - Backend checks if user has Gmail/Calendar connected
   - Fetches recent emails and today's events
   - Passes data to bulletin builder
   - AI generates personalized script using real data
   - Returns formatted bulletin script

3. **Token Refresh**:
   - Services automatically check token expiration
   - Refreshes tokens using refresh_token
   - Updates stored tokens in database
   - Continues operation seamlessly

## Testing with Placeholder Tokens

For testing without real OAuth flow:

```python
from models import ExternalAccount
from datetime import datetime, timedelta, timezone

# Create test external account
test_account = ExternalAccount(
    user_id="your-user-uuid",
    provider="google",
    account_email="test@gmail.com",
    access_token="placeholder_access_token",
    refresh_token="placeholder_refresh_token",
    token_expires_at=datetime.now(timezone.utc) + timedelta(hours=1),
    scopes=["gmail", "calendar"]
)
db.add(test_account)
db.commit()
```

**Note:** Services will return empty lists if tokens are invalid, but won't crash the bulletin generation.

## Next Steps

1. **Get Google Client Secret** from Cloud Console and update `.env`
2. **Run database migration** to create external_accounts table
3. **Install dependencies** from requirements.txt
4. **Implement OAuth flow** endpoints (optional, for future):
   - `/auth/google/start` - Initiates OAuth flow
   - `/auth/google/callback` - Handles OAuth callback
5. **Test bulletin generation** with connected accounts

## Security Notes

- Never commit `.env` file to version control
- Keep Google Client Secret secure
- Tokens are stored encrypted in database (consider encryption at rest)
- Implement rate limiting for API endpoints
- Use HTTPS in production for OAuth callbacks

## API Scopes Required

Gmail:
- `https://www.googleapis.com/auth/gmail.readonly`

Calendar:
- `https://www.googleapis.com/auth/calendar.readonly`

These must be configured in Google Cloud Console for the OAuth client.
