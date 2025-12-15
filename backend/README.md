# Morning Bulletin Backend

FastAPI backend for the Morning Bulletin iOS app. Handles user management, Google OAuth integration, and bulletin generation.

## Quick Start

### 1. Install Dependencies

```bash
pip install -r requirements.txt
```

### 2. Configure Environment

Copy `.env.example` to `.env` (if you don't have .env already) and configure:

```bash
# Database
DATABASE_URL=postgresql://bulletin_user:bulletin_pass@localhost:5432/bulletin

# OpenAI (for bulletin generation)
OPENAI_API_KEY=your-openai-api-key
OPENAI_MODEL=gpt-4.1-mini

# Google OAuth (see GOOGLE_OAUTH_SETUP.md)
GOOGLE_CLIENT_ID=your-web-client-id.apps.googleusercontent.com
GOOGLE_CLIENT_SECRET=your-web-client-secret
GOOGLE_REDIRECT_URI=http://localhost:8000/auth/google/callback
```

**IMPORTANT:** See `GOOGLE_OAUTH_SETUP.md` for detailed instructions on creating a Google Web OAuth client.

### 3. Set Up Database

Make sure PostgreSQL is running, then run migrations:

```bash
alembic upgrade head
```

### 4. Run the Server

```bash
uvicorn app:app --reload --host 0.0.0.0 --port 8000
```

The API will be available at `http://localhost:8000`

## Project Structure

```
bulletin-backend/
├── app.py                      # Main FastAPI application
├── models.py                   # SQLAlchemy database models
├── bulletin_builder.py         # Bulletin generation logic
├── services/
│   ├── gmail_service.py       # Gmail API integration
│   └── calendar_service.py    # Calendar API integration
├── alembic/                   # Database migrations
├── .env                       # Environment configuration
└── requirements.txt           # Python dependencies
```

## API Endpoints

### User Management

- `POST /users` - Create a new user
- `GET /admin/users/{user_id}` - Get user details (admin)

### Bulletin Generation

- `GET /users/{user_id}/today` - Get today's bulletin (if exists)
- `POST /users/{user_id}/generate-today` - Generate today's bulletin with real Gmail/Calendar data

### OAuth

- `GET /auth/google/authorize?user_id={user_id}` - Start Google OAuth flow for a user
- `GET /auth/google/callback` - OAuth callback handler (redirected from Google)
- `GET /auth/google/status/{user_id}` - Check if user has connected Google account

## How It Works

### Bulletin Generation Flow

1. iOS app calls `POST /users/{user_id}/generate-today`
2. Backend checks if user has connected Gmail and Calendar
3. If connected:
   - Fetches emails from last 24 hours via Gmail API
   - Fetches today's calendar events via Calendar API
4. Backend uses OpenAI to generate bulletin script with:
   - User's tone preference (warm, professional, neutral, humorous)
   - User's host configuration (names and roles)
   - Real data from Gmail and Calendar
5. Returns bulletin with generated script and structured data
6. iOS app displays bulletin and can play voice narration

### Google Integration

Users must authorize the backend to access their Gmail and Calendar:

1. User connects Google account (OAuth flow - to be implemented)
2. Backend stores access token and refresh token in `external_accounts` table
3. Backend automatically refreshes tokens when expired
4. Backend fetches data on behalf of user when generating bulletins

## Database Schema

### Users Table
- `id` - UUID primary key
- `email` - User email
- `name` - Display name
- `timezone` - User timezone
- `bulletin_time` - Preferred bulletin delivery time
- `tone` - Tone preference for generated bulletins

### External Accounts Table
- `id` - UUID primary key
- `user_id` - Foreign key to users
- `provider` - e.g., "google"
- `access_token` - OAuth access token
- `refresh_token` - OAuth refresh token
- `expires_at` - Token expiration timestamp

### Bulletins Table
- `id` - UUID primary key
- `user_id` - Foreign key to users
- `date` - Bulletin date
- `blocks` - JSON array of bulletin blocks
- `script` - Generated narration script
- `status` - Generation status

See `models.py` for complete schema.

## Development

### Running Tests

```bash
pytest
```

### Database Migrations

Create a new migration:

```bash
alembic revision -m "description of changes"
```

Apply migrations:

```bash
alembic upgrade head
```

Rollback migration:

```bash
alembic downgrade -1
```

## Troubleshooting

### "No client secret" error

The iOS OAuth client doesn't have a client secret. You need to create a **Web application** OAuth client in Google Cloud Console. See `GOOGLE_OAUTH_SETUP.md` for instructions.

### Database connection errors

Make sure PostgreSQL is running and the `DATABASE_URL` in `.env` is correct.

### Gmail/Calendar API errors

1. Ensure APIs are enabled in Google Cloud Console
2. Verify OAuth scopes are configured correctly
3. Check that tokens exist in `external_accounts` table
4. Tokens automatically refresh if expired

## Next Steps

1. **Set up Google Web OAuth client** (see `GOOGLE_OAUTH_SETUP.md`)
   - Create Web application OAuth client in Google Cloud Console
   - Copy client ID and secret to `.env` file
   - Enable Gmail and Calendar APIs

2. **Install dependencies**
   ```bash
   pip install -r requirements.txt
   ```

3. **Run database migration**
   ```bash
   alembic upgrade head
   ```

4. **Authorize your Google account**
   - Start the backend server
   - Navigate to `http://localhost:8000/auth/google/authorize?user_id={your_user_id}`
   - Complete OAuth consent flow
   - Verify with `http://localhost:8000/auth/google/status/{your_user_id}`

5. **Test bulletin generation**
   - Call `POST /users/{user_id}/generate-today`
   - Backend will fetch real Gmail and Calendar data
   - Generated bulletin will include personalized content

6. **Add OAuth button in iOS app**
   - Add "Connect Google Account" button in settings
   - Open Safari with authorization URL
   - Show connection status
