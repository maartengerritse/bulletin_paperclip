from datetime import date, datetime, time as dt_time, timedelta, timezone
from typing import Any, Dict, List, Optional
import os
import secrets

from fastapi import FastAPI, Depends, HTTPException, Request
from fastapi.responses import HTMLResponse, JSONResponse, RedirectResponse
from fastapi.templating import Jinja2Templates
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel
from sqlalchemy.orm import Session
from sqlalchemy.orm.attributes import flag_modified
from google_auth_oauthlib.flow import Flow
from google.oauth2.credentials import Credentials

from db import SessionLocal
from models import User, UserSettings, Bulletin, ExternalAccount, EmailThread, CalendarEvent
from bulletin_builder import build_bulletin_input, generate_bulletin_script
from services import fetch_recent_emails, fetch_todays_events
from services.sync_service import (
    sync_emails_to_db,
    sync_calendar_events_to_db,
    get_recent_emails_from_db,
    get_todays_events_from_db
)
from services.weather_service import fetch_weather_data


app = FastAPI(title="Bulletin Backend")
templates = Jinja2Templates(directory="templates")
app.mount("/static", StaticFiles(directory="static"), name="static")


# -------------------------------------------------------------------
# DB dependency
# -------------------------------------------------------------------
def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


# -------------------------------------------------------------------
# Timezone helper
# -------------------------------------------------------------------
def get_user_local_date(user_settings: UserSettings) -> date:
    """
    Get the current date in the user's timezone.

    Args:
        user_settings: UserSettings object with timezone field

    Returns:
        date object representing today in user's timezone
    """
    from zoneinfo import ZoneInfo
    try:
        user_tz = ZoneInfo(user_settings.timezone)
        user_now = datetime.now(user_tz)
        return user_now.date()
    except Exception as e:
        print(f"Warning: Invalid timezone {user_settings.timezone}, using UTC: {e}")
        return datetime.now(ZoneInfo("UTC")).date()


# -------------------------------------------------------------------
# Pydantic request models
# -------------------------------------------------------------------
class HostModel(BaseModel):
    id: str
    name: str
    role: str


class BlockConfig(BaseModel):
    id: str
    type: str
    position: int
    enabled: bool = True
    data: Dict[str, Any] = {}


class UserCreateRequest(BaseModel):
    email: str
    name: str
    timezone: str
    bulletin_time: str  # "07:30"
    tone: str = "neutral"
    hosts: List[HostModel] = []
    blocks: List[BlockConfig]

class UserAdminUpdate(BaseModel):
    email: str
    name: str
    timezone: str
    bulletin_time: str  # "HH:MM"
    tone: str
    hosts: List[HostModel]
    blocks: List[BlockConfig]

class UserProfileUpdate(BaseModel):
    name: str
    email: str

class GenerateBulletinRequest(BaseModel):
    latitude: Optional[float] = None
    longitude: Optional[float] = None

# -------------------------------------------------------------------
# Helper Functions
# -------------------------------------------------------------------

def build_today_json(
    user: User,
    user_settings: UserSettings,
    bulletin: Optional[Bulletin],
    target_date: date
) -> Dict[str, Any]:
    """
    Build the canonical Today JSON structure according to the spec.

    Args:
        user: User object
        user_settings: UserSettings object
        bulletin: Bulletin object (can be None)
        target_date: Date for which we're building the today JSON

    Returns:
        Canonical Today JSON structure with meta, user, and blocks
    """
    # Build meta section
    meta = {
        "todayLocal": target_date.isoformat(),
        "timezone": user_settings.timezone,
        "locale": "en-GB",  # TODO: Add locale field to UserSettings
        "updatedAt": datetime.now(timezone.utc).isoformat(),
        "lastGeneratedBulletinId": str(bulletin.id) if bulletin else None
    }

    # Extract host preferences from hosts JSONB field
    hosts_data = user_settings.hosts if user_settings.hosts else []
    primary_voice = None
    secondary_voice = None

    if len(hosts_data) > 0:
        primary_voice = hosts_data[0].get("name", "Emma")
    if len(hosts_data) > 1:
        secondary_voice = hosts_data[1].get("name", "James")

    # Build user section
    user_obj = {
        "id": str(user.id),
        "name": user_settings.name,
        "preferences": {
            "tone": user_settings.tone,
            "length": "medium",  # TODO: Add length field to UserSettings
            "hosts": {
                "primaryVoice": primary_voice or "Emma",
                "secondaryVoice": secondary_voice or "James",
                "style": "conversational"  # TODO: Add host_style field to UserSettings
            }
        }
    }

    # Build blocks section
    blocks = []
    if bulletin and bulletin.blocks:
        # bulletin.blocks is a JSONB array of block objects
        for block in bulletin.blocks:
            # Use block's fetched_at if available, otherwise fall back to bulletin.created_at
            last_fetched = block.get("fetched_at")
            if not last_fetched and bulletin.created_at:
                last_fetched = bulletin.created_at.isoformat()

            blocks.append({
                "key": block.get("id", "unknown"),
                "state": "enabled",  # For now, all blocks in a bulletin are enabled
                "lastFetchedAt": last_fetched,
                "data": block
            })

    return {
        "meta": meta,
        "user": user_obj,
        "blocks": blocks
    }

# -------------------------------------------------------------------
# Health check
# -------------------------------------------------------------------
@app.get("/health")
def health(db: Session = Depends(get_db)):
    user_count = db.query(User).count()
    return {"status": "ok", "user_count": user_count}

# -------------------------------------------------------------------
# Admin web UI
# -------------------------------------------------------------------

@app.get("/admin", response_class=HTMLResponse)
def admin_page(request: Request):
    # Just renders the HTML shell; JS will fetch the data
    return templates.TemplateResponse("admin.html", {"request": request})


@app.get("/admin/users")
def list_users(db: Session = Depends(get_db)):
    users = db.query(User).all()
    result = []

    for u in users:
        # all bulletins for this user
        bulletin_q = db.query(Bulletin).filter(Bulletin.user_id == u.id)

        bulletin_count = bulletin_q.count()
        last_bulletin = bulletin_q.order_by(Bulletin.created_at.desc()).first()

        if last_bulletin:
            last_date = last_bulletin.date.isoformat()
            last_time = last_bulletin.created_at.isoformat()
        else:
            last_date = None
            last_time = None

        result.append(
            {
                "id": str(u.id),
                "email": u.email,
                # name + timezone are on UserSettings, so keep this simple for now
                "name": u.settings.name if u.settings else "",
                "timezone": u.settings.timezone if u.settings else "",
                "last_bulletin_date": last_date,
                "last_bulletin_time": last_time,
                "bulletin_count": bulletin_count,
            }
        )

    return result

@app.get("/admin/users/{user_id}")
def get_user_detail(user_id: str, db: Session = Depends(get_db)):
    user: Optional[User] = db.query(User).filter(User.id == user_id).first()
    if not user or not user.settings:
        raise HTTPException(status_code=404, detail="User or settings not found")

    settings: UserSettings = user.settings

    # Check OAuth connections for separate Gmail and Calendar providers
    gmail_account = (
        db.query(ExternalAccount)
        .filter(ExternalAccount.user_id == user.id, ExternalAccount.provider == "google_gmail")
        .first()
    )

    calendar_account = (
        db.query(ExternalAccount)
        .filter(ExternalAccount.user_id == user.id, ExternalAccount.provider == "google_calendar")
        .first()
    )

    # Helper function to check expiration
    def is_token_expired(account):
        if account and account.token_expires_at:
            now_utc = datetime.now(timezone.utc)
            expires_at = account.token_expires_at
            if expires_at.tzinfo is None:
                expires_at = expires_at.replace(tzinfo=timezone.utc)
            return expires_at < now_utc
        return False

    oauth_status = {
        "gmail": {
            "connected": gmail_account is not None,
            "account_email": gmail_account.account_email if gmail_account else None,
            "is_expired": is_token_expired(gmail_account),
            "provider": "google_gmail" if gmail_account else None
        },
        "calendar": {
            "connected": calendar_account is not None,
            "account_email": calendar_account.account_email if calendar_account else None,
            "is_expired": is_token_expired(calendar_account),
            "provider": "google_calendar" if calendar_account else None
        }
    }

    # Get last bulletin info
    last_bulletin = (
        db.query(Bulletin)
        .filter(Bulletin.user_id == user.id)
        .order_by(Bulletin.created_at.desc())
        .first()
    )

    last_bulletin_info = None
    if last_bulletin:
        last_bulletin_info = {
            "date": last_bulletin.date.isoformat(),
            "created_at": last_bulletin.created_at.isoformat() if last_bulletin.created_at else None,
            "block_count": len(last_bulletin.blocks) if last_bulletin.blocks else 0
        }

    # Enhance blocks with connection status
    blocks_with_status = []
    for block in (settings.blocks or []):
        block_type = block.get("type", "")
        enabled = block.get("enabled", True)

        # Determine if block requires connection
        requires_connection = block_type in ["calendar", "email"]

        # Determine status
        if not requires_connection:
            status = "enabled" if enabled else "disabled"
        else:
            # Check the appropriate OAuth connection based on block type
            if block_type == "email":
                oauth_connected = oauth_status["gmail"]["connected"]
                oauth_expired = oauth_status["gmail"]["is_expired"]
            elif block_type == "calendar":
                oauth_connected = oauth_status["calendar"]["connected"]
                oauth_expired = oauth_status["calendar"]["is_expired"]
            else:
                oauth_connected = False
                oauth_expired = False

            if not oauth_connected:
                status = "unconnected"
            elif oauth_expired:
                status = "expired"
            elif not enabled:
                status = "connected_but_disabled"
            else:
                status = "connected_and_enabled"

        blocks_with_status.append({
            **block,
            "status": status,
            "requires_connection": requires_connection
        })

    return {
        "id": str(user.id),
        "email": user.email,
        "name": settings.name,
        "timezone": settings.timezone,
        "bulletin_time": settings.bulletin_time.strftime("%H:%M"),
        "tone": settings.tone,
        "hosts": settings.hosts or [],
        "blocks": blocks_with_status,
        "oauth_status": oauth_status,
        "last_bulletin": last_bulletin_info
    }


@app.get("/admin/users/{user_id}/data")
def get_user_data(user_id: str, db: Session = Depends(get_db)):
    """Get available emails and calendar events for a user"""
    emails = get_recent_emails_from_db(db, user_id, hours=72, limit=50)
    events = get_todays_events_from_db(db, user_id)

    return {
        "emails": {
            "count": len(emails),
            "items": emails[:10]  # First 10 for preview
        },
        "calendar": {
            "count": len(events),
            "items": events
        }
    }


@app.put("/admin/users/{user_id}")
def update_user_detail(
    user_id: str,
    payload: UserAdminUpdate,
    db: Session = Depends(get_db),
):
    user: Optional[User] = db.query(User).filter(User.id == user_id).first()
    if not user or not user.settings:
        raise HTTPException(status_code=404, detail="User or settings not found")

    settings: UserSettings = user.settings

    # Update basic user fields
    user.email = payload.email

    # Update settings fields
    settings.name = payload.name
    settings.timezone = payload.timezone
    settings.tone = payload.tone

    # Parse bulletin_time "HH:MM"
    try:
        hour, minute = map(int, payload.bulletin_time.split(":"))
        settings.bulletin_time = dt_time(hour=hour, minute=minute)
    except Exception:
        raise HTTPException(
            status_code=400,
            detail="Invalid bulletin_time format, expected HH:MM",
        )

    settings.hosts = [h.model_dump() for h in payload.hosts]
    settings.blocks = [b.model_dump() for b in payload.blocks]

    db.commit()

    return {"status": "ok"}


@app.patch("/users/{user_id}/profile")
def update_user_profile(
    user_id: str,
    payload: UserProfileUpdate,
    db: Session = Depends(get_db),
):
    """Update user's name and email"""
    user: Optional[User] = db.query(User).filter(User.id == user_id).first()
    if not user or not user.settings:
        raise HTTPException(status_code=404, detail="User or settings not found")

    # Update user email
    user.email = payload.email

    # Update user name in settings
    user.settings.name = payload.name

    db.commit()
    db.refresh(user)
    db.refresh(user.settings)

    return {
        "status": "ok",
        "name": user.settings.name,
        "email": user.email
    }


@app.delete("/admin/users/{user_id}")
def delete_user(user_id: str, db: Session = Depends(get_db)):
    """Delete a user and all associated data (settings, bulletins, external accounts, etc.)"""
    user: Optional[User] = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    # Manually delete all related records first
    # synchronize_session=False prevents SQLAlchemy from trying to update foreign keys
    # Delete email threads
    db.query(EmailThread).filter(EmailThread.user_id == user_id).delete(
        synchronize_session=False
    )

    # Delete calendar events
    db.query(CalendarEvent).filter(CalendarEvent.user_id == user_id).delete(
        synchronize_session=False
    )

    # Delete external accounts
    db.query(ExternalAccount).filter(ExternalAccount.user_id == user_id).delete(
        synchronize_session=False
    )

    # Delete bulletins
    db.query(Bulletin).filter(Bulletin.user_id == user_id).delete(
        synchronize_session=False
    )

    # Delete user settings
    db.query(UserSettings).filter(UserSettings.user_id == user_id).delete(
        synchronize_session=False
    )

    # Finally, delete the user
    db.delete(user)
    db.commit()

    return {"status": "ok", "message": "User deleted successfully"}


@app.get("/admin/bulletins")
def list_all_bulletins(user_id: Optional[str] = None, db: Session = Depends(get_db)):
    """
    List all bulletins across all users, optionally filtered by user_id.
    Returns bulletin overview with metadata.
    """
    query = db.query(Bulletin).join(User)

    if user_id:
        query = query.filter(Bulletin.user_id == user_id)

    bulletins = query.order_by(Bulletin.created_at.desc()).limit(100).all()

    result = []
    for b in bulletins:
        user = db.query(User).filter(User.id == b.user_id).first()

        result.append({
            "id": str(b.id),
            "user_id": str(b.user_id),
            "user_name": user.settings.name if (user and user.settings) else user.email if user else "Unknown",
            "user_email": user.email if user else "Unknown",
            "date": b.date.isoformat(),
            "created_at": b.created_at.isoformat() if b.created_at else None,
            "blocks": b.blocks,
            "script": b.script,
            "block_count": len(b.blocks) if b.blocks else 0
        })

    return result


# -------------------------------------------------------------------
# POST /users  → create user + user_settings
# -------------------------------------------------------------------
@app.post("/users")
def create_user(req: UserCreateRequest, db: Session = Depends(get_db)):
    # Check for existing email
    existing = db.query(User).filter(User.email == req.email).first()
    if existing:
        raise HTTPException(status_code=400, detail="User with this email already exists")

    # Create User
    user = User(email=req.email)
    db.add(user)
    db.commit()
    db.refresh(user)

    # Parse bulletin time "HH:MM"
    try:
        hour, minute = map(int, req.bulletin_time.split(":"))
        bulletin_time = dt_time(hour=hour, minute=minute)
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid bulletin_time format, expected HH:MM")

    # Create UserSettings
    settings = UserSettings(
        user_id=user.id,
        name=req.name,
        timezone=req.timezone,
        bulletin_time=bulletin_time,
        tone=req.tone,
        hosts=[h.model_dump() for h in req.hosts],
        blocks=[b.model_dump() for b in req.blocks],
    )
    db.add(settings)
    db.commit()

    return {"user_id": str(user.id)}


# -------------------------------------------------------------------
# POST /users/{user_id}/generate-today  → generate + store bulletin
# -------------------------------------------------------------------
@app.post("/users/{user_id}/generate-today")
def generate_today_bulletin(
    user_id: str,
    request_body: GenerateBulletinRequest = GenerateBulletinRequest(),
    db: Session = Depends(get_db)
):
    # Load user + settings
    user: Optional[User] = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    if not user.settings:
        raise HTTPException(status_code=404, detail="User settings not found")

    settings: UserSettings = user.settings

    today = get_user_local_date(settings)

    # Fetch real data from connected services
    emails_from_api = []
    calendar_events_from_api = []

    print(f"\n{'='*60}")
    print(f"FETCHING REAL DATA FOR USER {user.id}")
    print(f"{'='*60}")

    try:
        print("Fetching Gmail emails from API...")
        emails_from_api = fetch_recent_emails(db, str(user.id), hours=24)
        print(f"✓ Fetched {len(emails_from_api)} emails from API")

        # Sync to database
        if emails_from_api:
            new_count = sync_emails_to_db(db, str(user.id), emails_from_api)
            print(f"  Synced {new_count} new emails to database")
    except Exception as e:
        print(f"✗ Error fetching/syncing emails: {e}")
        import traceback
        traceback.print_exc()

    try:
        print("Fetching Calendar events from API...")
        calendar_events_from_api = fetch_todays_events(db, str(user.id), target_date=today)
        print(f"✓ Fetched {len(calendar_events_from_api)} events from API")

        # Sync to database
        if calendar_events_from_api:
            new_count = sync_calendar_events_to_db(db, str(user.id), calendar_events_from_api)
            print(f"  Synced {new_count} new events to database")
    except Exception as e:
        print(f"✗ Error fetching/syncing events: {e}")
        import traceback
        traceback.print_exc()

    # Fetch weather data if coordinates provided
    weather_data = None
    if request_body.latitude is not None and request_body.longitude is not None:
        try:
            print(f"Fetching weather from Open-Meteo for ({request_body.latitude}, {request_body.longitude})...")
            weather_data = fetch_weather_data(request_body.latitude, request_body.longitude)
            if weather_data:
                print(f"✓ Fetched weather data: {weather_data.get('conditions')}, {weather_data.get('temperature')}°C")
            else:
                print("✗ No weather data returned")
        except Exception as e:
            print(f"✗ Error fetching weather: {e}")
            import traceback
            traceback.print_exc()

    # Now read from database for bulletin generation
    emails = get_recent_emails_from_db(db, str(user.id), hours=24)
    calendar_events = get_todays_events_from_db(db, str(user.id), target_date=today)

    print(f"Using {len(emails)} emails and {len(calendar_events)} events from database for bulletin")
    print(f"{'='*60}\n")

    # Build input for bulletin_builder
    user_settings = {
        "name": settings.name,
        "timezone": settings.timezone,
        "tone": settings.tone,
        "hosts": settings.hosts,
    }
    block_data = settings.blocks

    print("Building bulletin input...")
    bulletin_input = build_bulletin_input(
        user_settings, block_data, emails=emails, calendar_events=calendar_events, weather_data=weather_data
    )

    # Log what's being sent to OpenAI
    print(f"Bulletin input has {len(bulletin_input.get('blocks', []))} blocks")
    for block in bulletin_input.get('blocks', []):
        block_type = block.get('type')
        if block_type == 'email':
            email_count = len(block.get('data', {}).get('emails', []))
            print(f"  - {block_type} block: {email_count} emails")
        elif block_type == 'calendar':
            event_count = len(block.get('data', {}).get('events', []))
            print(f"  - {block_type} block: {event_count} events")
        elif block_type == 'weather':
            weather = block.get('data', {}).get('weather')
            if weather:
                print(f"  - {block_type} block: {weather.get('conditions')}, {weather.get('temperature')}°C")
            else:
                print(f"  - {block_type} block: no weather data")
        else:
            print(f"  - {block_type} block")

    print("Generating bulletin script with OpenAI...")
    script_result = generate_bulletin_script(bulletin_input)
    print(f"✓ Generated script with {len(script_result.get('blocks', []))} blocks")
    print(f"  Script length: {len(script_result.get('script', ''))} characters")

    # Upsert: Update existing bulletin or create new one
    # This ensures we have at most one bulletin per (user_id, date)
    existing = (
        db.query(Bulletin)
        .filter(Bulletin.user_id == user.id, Bulletin.date == today)
        .first()
    )

    if existing:
        print(f"Updating existing bulletin {existing.id} with fresh data")
        # Update existing bulletin
        existing.blocks = bulletin_input.get("blocks", [])
        existing.script = script_result.get("script", "")
        db.commit()
        db.refresh(existing)
        bulletin = existing
    else:
        print(f"Creating new bulletin for {today}")
        # Create new bulletin
        bulletin = Bulletin(
            user_id=user.id,
            date=today,
            blocks=bulletin_input.get("blocks", []),
            script=script_result.get("script", ""),
        )
        db.add(bulletin)
        db.commit()
        db.refresh(bulletin)

    print(f"✓ Stored bulletin with {len(bulletin.blocks)} input blocks")
    print(f"  Block types: {[b.get('type') for b in bulletin.blocks]}")

    return {
        "status": "created",
        "bulletin_id": str(bulletin.id),
        "blocks": bulletin.blocks,
        "script": bulletin.script,
    }


# -------------------------------------------------------------------
# GET /users/{user_id}/today  → fetch today's bulletin if present
# -------------------------------------------------------------------
@app.get("/users/{user_id}/today")
def get_today_bulletin(user_id: str, db: Session = Depends(get_db)):
    """
    Fetch today's bulletin for a user.
    Returns simple structure with status, bulletin_id, blocks, and script.
    """
    # Get user and settings
    user: Optional[User] = db.query(User).filter(User.id == user_id).first()
    if not user or not user.settings:
        raise HTTPException(status_code=404, detail="User or settings not found")

    # Get today's bulletin
    today = get_user_local_date(user.settings)
    b: Optional[Bulletin] = (
        db.query(Bulletin)
        .filter(Bulletin.user_id == user_id, Bulletin.date == today)
        .first()
    )

    # Return simple format matching iOS expectations
    if not b:
        return {
            "status": "none",
            "bulletin_id": None,
            "blocks": None,
            "script": None
        }

    return {
        "status": "ok",
        "bulletin_id": str(b.id),
        "blocks": b.blocks,
        "script": b.script
    }


# -------------------------------------------------------------------
# GET BULLETIN BY SPECIFIC DATE
# -------------------------------------------------------------------
@app.get("/users/{user_id}/bulletins/{date}")
def get_bulletin_by_date(user_id: str, date: str, db: Session = Depends(get_db)):
    """
    Fetch bulletin for a specific date (YYYY-MM-DD format).
    Returns simple structure with status, bulletin_id, blocks, and script.
    """
    import datetime

    # Validate user exists
    user: Optional[User] = db.query(User).filter(User.id == user_id).first()
    if not user or not user.settings:
        raise HTTPException(status_code=404, detail="User or settings not found")

    # Parse and validate date
    try:
        target_date = datetime.date.fromisoformat(date)
    except ValueError:
        raise HTTPException(
            status_code=400,
            detail="Invalid date format. Expected YYYY-MM-DD"
        )

    # Don't allow future dates
    user_today = get_user_local_date(user.settings)
    if target_date > user_today:
        return {
            "status": "future",
            "bulletin_id": None,
            "blocks": None,
            "script": None,
            "message": "Cannot fetch bulletins for future dates"
        }

    # Fetch bulletin for the specified date
    b: Optional[Bulletin] = (
        db.query(Bulletin)
        .filter(Bulletin.user_id == user_id, Bulletin.date == target_date)
        .first()
    )

    if not b:
        return {
            "status": "none",
            "bulletin_id": None,
            "blocks": None,
            "script": None
        }

    return {
        "status": "ok",
        "bulletin_id": str(b.id),
        "blocks": b.blocks,
        "script": b.script
    }


@app.delete("/users/{user_id}/today")
def delete_today_bulletin(user_id: str, db: Session = Depends(get_db)):
    """Delete today's bulletin to allow regeneration"""
    # Get user and settings for timezone-aware date calculation
    user: Optional[User] = db.query(User).filter(User.id == user_id).first()
    if not user or not user.settings:
        raise HTTPException(status_code=404, detail="User or settings not found")

    today = get_user_local_date(user.settings)
    b: Optional[Bulletin] = (
        db.query(Bulletin)
        .filter(Bulletin.user_id == user_id, Bulletin.date == today)
        .first()
    )

    if not b:
        return {"status": "none", "message": "No bulletin found for today"}

    db.delete(b)
    db.commit()

    return {"status": "deleted", "bulletin_id": str(b.id)}


# -------------------------------------------------------------------
# Block Management Endpoints
# -------------------------------------------------------------------
@app.get("/users/{user_id}/blocks")
def get_user_blocks(user_id: str, db: Session = Depends(get_db)):
    """
    Fetch all blocks for a user with their current status.
    Returns blocks with OAuth connection status.
    """
    user = db.query(User).filter(User.id == user_id).first()
    if not user or not user.settings:
        raise HTTPException(status_code=404, detail="User or settings not found")

    settings = user.settings

    # Check OAuth connections for Gmail and Calendar separately
    gmail_account = (
        db.query(ExternalAccount)
        .filter(ExternalAccount.user_id == user.id, ExternalAccount.provider == "google_gmail")
        .first()
    )

    calendar_account = (
        db.query(ExternalAccount)
        .filter(ExternalAccount.user_id == user.id, ExternalAccount.provider == "google_calendar")
        .first()
    )

    # Check token expiry for both accounts
    def is_account_expired(account):
        if not account or not account.token_expires_at:
            return False
        now_utc_naive = datetime.utcnow()
        expires_at = account.token_expires_at
        if expires_at.tzinfo is not None:
            expires_at = expires_at.replace(tzinfo=None)
        return expires_at < now_utc_naive

    gmail_expired = is_account_expired(gmail_account)
    calendar_expired = is_account_expired(calendar_account)
    oauth_expired = gmail_expired or calendar_expired

    if gmail_account:
        print(f"🔍 Gmail token expiry: expired={gmail_expired}")
    if calendar_account:
        print(f"🔍 Calendar token expiry: expired={calendar_expired}")

    # Enhance blocks with connection status
    blocks_with_status = []
    for block in (settings.blocks or []):
        block_type = block.get("type", "")
        enabled = block.get("enabled", True)

        requires_connection = block_type in ["calendar", "email"]

        # Check for block-specific connection
        if block_type == "email":
            oauth_connected = gmail_account is not None
            block_expired = gmail_expired
        elif block_type == "calendar":
            oauth_connected = calendar_account is not None
            block_expired = calendar_expired
        else:
            oauth_connected = gmail_account is not None or calendar_account is not None
            block_expired = False

        # Determine status
        if not requires_connection:
            status = "enabled" if enabled else "disabled"
        elif not oauth_connected:
            status = "unconnected"
        elif block_expired:
            status = "expired"
        elif not enabled:
            status = "connected_but_disabled"
        else:
            status = "connected_and_enabled"

        blocks_with_status.append({
            **block,
            "status": status,
            "requires_connection": requires_connection
        })
        print(f"  Block {block.get('type')}: enabled={enabled}, requires_connection={requires_connection}, status={status}")

    print(f"📦 Returning {len(blocks_with_status)} blocks, oauth_connected={oauth_connected}, oauth_expired={oauth_expired}")
    return {
        "blocks": blocks_with_status,
        "oauth_connected": oauth_connected,
        "oauth_expired": oauth_expired
    }


@app.patch("/users/{user_id}/blocks/{block_id}")
def update_block_status(
    user_id: str,
    block_id: str,
    enabled: bool,
    db: Session = Depends(get_db)
):
    """
    Update the enabled status of a specific block.
    This allows users to toggle blocks on/off without affecting OAuth connection.
    """
    user = db.query(User).filter(User.id == user_id).first()
    if not user or not user.settings:
        raise HTTPException(status_code=404, detail="User or settings not found")

    settings = user.settings
    blocks = settings.blocks or []

    # Find and update the block
    block_found = False
    for block in blocks:
        if block.get("id") == block_id:
            block["enabled"] = enabled
            block_found = True
            print(f"Updated block {block_id} enabled={enabled}")
            break

    if not block_found:
        raise HTTPException(status_code=404, detail=f"Block {block_id} not found")

    # Save updated blocks
    settings.blocks = blocks
    # Mark the blocks field as modified so SQLAlchemy detects the change
    flag_modified(settings, "blocks")
    db.commit()

    return {
        "status": "success",
        "block_id": block_id,
        "enabled": enabled
    }


# -------------------------------------------------------------------
# Google OAuth Configuration
# -------------------------------------------------------------------
GOOGLE_CLIENT_ID = os.getenv("GOOGLE_CLIENT_ID", "")
GOOGLE_CLIENT_SECRET = os.getenv("GOOGLE_CLIENT_SECRET", "")
GOOGLE_REDIRECT_URI = os.getenv("GOOGLE_REDIRECT_URI", "https://get-bulletin.vercel.app/auth/google/callback")

SCOPES = [
    "openid",
    "https://www.googleapis.com/auth/userinfo.email",
    "https://www.googleapis.com/auth/gmail.readonly",
    "https://www.googleapis.com/auth/calendar.readonly",
]

# Service-specific scopes for separate OAuth flows
BASE_SCOPES = [
    "openid",
    "https://www.googleapis.com/auth/userinfo.email",
]
GMAIL_SCOPES = BASE_SCOPES + ["https://www.googleapis.com/auth/gmail.readonly"]
CALENDAR_SCOPES = BASE_SCOPES + ["https://www.googleapis.com/auth/calendar.readonly"]

# In-memory state storage (in production, use Redis or similar)
oauth_states = {}


# -------------------------------------------------------------------
# OAuth Endpoints
# -------------------------------------------------------------------
@app.get("/auth/google/authorize")
def google_authorize(user_id: str, db: Session = Depends(get_db)):
    """
    Initiates Google OAuth flow for a user.

    Usage: Navigate to /auth/google/authorize?user_id={user_id}
    This will redirect to Google's consent screen.
    """
    # Verify user exists
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    # Create OAuth flow
    flow = Flow.from_client_config(
        {
            "web": {
                "client_id": GOOGLE_CLIENT_ID,
                "client_secret": GOOGLE_CLIENT_SECRET,
                "auth_uri": "https://accounts.google.com/o/oauth2/auth",
                "token_uri": "https://oauth2.googleapis.com/token",
                "redirect_uris": [GOOGLE_REDIRECT_URI],
            }
        },
        scopes=SCOPES,
        redirect_uri=GOOGLE_REDIRECT_URI,
    )

    # Generate state for CSRF protection
    state = secrets.token_urlsafe(32)
    oauth_states[state] = user_id

    authorization_url, _ = flow.authorization_url(
        access_type="offline",
        state=state,
        prompt="consent",  # Force consent to get refresh token
    )

    return RedirectResponse(url=authorization_url)


@app.get("/auth/google/start")
def google_oauth_start(user_id: str, db: Session = Depends(get_db)):
    """
    Returns the Google OAuth authorization URL as JSON.
    Used by mobile apps and API clients.
    """
    # Verify user exists
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    # Create OAuth flow
    flow = Flow.from_client_config(
        {
            "web": {
                "client_id": GOOGLE_CLIENT_ID,
                "client_secret": GOOGLE_CLIENT_SECRET,
                "auth_uri": "https://accounts.google.com/o/oauth2/auth",
                "token_uri": "https://oauth2.googleapis.com/token",
                "redirect_uris": [GOOGLE_REDIRECT_URI],
            }
        },
        scopes=SCOPES,
        redirect_uri=GOOGLE_REDIRECT_URI,
    )

    # Generate state for CSRF protection and mark as mobile
    state = secrets.token_urlsafe(32)
    oauth_states[state] = f"mobile:{user_id}"  # Prefix with "mobile:" to identify mobile clients

    authorization_url, _ = flow.authorization_url(
        access_type="offline",
        state=state,
        prompt="consent",  # Force consent to get refresh token
    )

    return {"auth_url": authorization_url}


@app.get("/auth/google/status")
def google_oauth_status(user_id: str, db: Session = Depends(get_db)):
    """
    Checks if a user has connected Gmail or Calendar.
    Returns combined connection status for both services.
    """
    # Check for separate Gmail and Calendar accounts
    gmail_account = (
        db.query(ExternalAccount)
        .filter(ExternalAccount.user_id == user_id, ExternalAccount.provider == "google_gmail")
        .first()
    )

    calendar_account = (
        db.query(ExternalAccount)
        .filter(ExternalAccount.user_id == user_id, ExternalAccount.provider == "google_calendar")
        .first()
    )

    # Helper to check expiration
    def is_expired(account):
        if account and account.token_expires_at:
            now_utc = datetime.now(timezone.utc)
            expires_at = account.token_expires_at
            if expires_at.tzinfo is None:
                expires_at = expires_at.replace(tzinfo=timezone.utc)
            return expires_at < now_utc
        return None

    # Return combined status
    has_any_connection = gmail_account is not None or calendar_account is not None

    return {
        "connected": has_any_connection,
        "gmail": {
            "connected": gmail_account is not None,
            "account_email": gmail_account.account_email if gmail_account else None,
            "scopes": gmail_account.scopes if gmail_account else None,
            "is_expired": is_expired(gmail_account)
        },
        "calendar": {
            "connected": calendar_account is not None,
            "account_email": calendar_account.account_email if calendar_account else None,
            "scopes": calendar_account.scopes if calendar_account else None,
            "is_expired": is_expired(calendar_account)
        }
    }


@app.get("/auth/google/callback")
def google_callback(code: str, state: str, db: Session = Depends(get_db)):
    """
    Handles OAuth callback from Google.
    Exchanges authorization code for tokens and stores them.
    """
    try:
        # Verify state
        if state not in oauth_states:
            print(f"ERROR: Invalid state parameter: {state}")
            raise HTTPException(status_code=400, detail="Invalid state parameter")

        state_value = oauth_states.pop(state)
        is_mobile = state_value.startswith("mobile:")
        user_id = state_value.replace("mobile:", "") if is_mobile else state_value
        print(f"Processing OAuth callback for user_id: {user_id}, is_mobile: {is_mobile}")

        # Verify user exists
        user = db.query(User).filter(User.id == user_id).first()
        if not user:
            print(f"ERROR: User not found: {user_id}")
            raise HTTPException(status_code=404, detail="User not found")

        # Exchange code for tokens
        flow = Flow.from_client_config(
            {
                "web": {
                    "client_id": GOOGLE_CLIENT_ID,
                    "client_secret": GOOGLE_CLIENT_SECRET,
                    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
                    "token_uri": "https://oauth2.googleapis.com/token",
                    "redirect_uris": [GOOGLE_REDIRECT_URI],
                }
            },
            scopes=SCOPES,
            redirect_uri=GOOGLE_REDIRECT_URI,
        )

        print("Fetching tokens from Google...")
        flow.fetch_token(code=code)
        credentials = flow.credentials
        print(f"Tokens received. Has refresh token: {bool(credentials.refresh_token)}")

        # Calculate token expiration
        # Store as UTC naive datetime for SQLite compatibility
        if credentials.expiry:
            # Convert to UTC naive datetime
            if credentials.expiry.tzinfo is not None:
                # Convert timezone-aware to UTC, then make naive
                expires_at = credentials.expiry.astimezone(timezone.utc).replace(tzinfo=None)
            else:
                # Already naive, assume it's UTC
                expires_at = credentials.expiry
        else:
            # Default to 1 hour from now if no expiry provided
            expires_at = datetime.utcnow() + timedelta(hours=1)

        print(f"Token expires at: {expires_at} (type: {type(expires_at)}, tzinfo: {expires_at.tzinfo if hasattr(expires_at, 'tzinfo') else 'N/A'})")
        print(f"Current UTC time: {datetime.now(timezone.utc)}")

        # Check if user already has a Google account connected
        existing_account = (
            db.query(ExternalAccount)
            .filter(ExternalAccount.user_id == user_id, ExternalAccount.provider == "google")
            .first()
        )

        if existing_account:
            print(f"Updating existing external account: {existing_account.id}")
            # Update existing tokens
            existing_account.access_token = credentials.token
            existing_account.refresh_token = credentials.refresh_token or existing_account.refresh_token
            existing_account.token_expires_at = expires_at
            existing_account.scopes = SCOPES
        else:
            print("Creating new external account")
            # Create new external account
            # Get user's email from user settings if available
            account_email = user.email if user else "unknown@example.com"
            external_account = ExternalAccount(
                user_id=user_id,
                provider="google",
                account_email=account_email,
                access_token=credentials.token,
                refresh_token=credentials.refresh_token,
                token_expires_at=expires_at,
                scopes=SCOPES,
            )
            db.add(external_account)

        print("Committing to database...")
        db.commit()
        print("Successfully saved tokens!")

        # Trigger initial data sync
        print("Triggering initial data sync...")
        try:
            emails = fetch_recent_emails(db, str(user_id), hours=168)  # Last week
            if emails:
                new_count = sync_emails_to_db(db, str(user_id), emails)
                print(f"  Initial sync: {new_count} new emails added")

            events = fetch_todays_events(db, str(user_id))
            if events:
                new_count = sync_calendar_events_to_db(db, str(user_id), events)
                print(f"  Initial sync: {new_count} new events added")
        except Exception as sync_error:
            print(f"Error during initial sync: {sync_error}")
            # Don't fail OAuth if sync fails

        # Auto-enable calendar and email blocks after successful OAuth
        print("Auto-enabling calendar and email blocks...")
        try:
            settings = user.settings
            if settings and settings.blocks:
                blocks = settings.blocks
                updated = False
                for block in blocks:
                    if block.get("type") in ["calendar", "email"] and not block.get("enabled", False):
                        block["enabled"] = True
                        updated = True
                        print(f"  Enabled {block.get('type')} block")

                if updated:
                    settings.blocks = blocks
                    db.commit()
                    print("✓ Auto-enabled blocks saved to database")
        except Exception as enable_error:
            print(f"Error auto-enabling blocks: {enable_error}")
            # Don't fail OAuth if block update fails

    except Exception as e:
        print(f"ERROR in OAuth callback: {type(e).__name__}: {str(e)}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=f"Internal server error: {str(e)}")

    # If mobile client, redirect to app using custom URL scheme
    if is_mobile:
        print("Redirecting to mobile app...")
        return RedirectResponse(url="morningbulletin://oauth-callback?success=true")

    # Otherwise show HTML success page
    return HTMLResponse(
        content="""
        <html>
            <head>
                <title>Authorization Successful</title>
                <style>
                    body {
                        font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, Cantarell, sans-serif;
                        display: flex;
                        justify-content: center;
                        align-items: center;
                        height: 100vh;
                        margin: 0;
                        background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                    }
                    .container {
                        background: white;
                        padding: 3rem;
                        border-radius: 12px;
                        box-shadow: 0 10px 40px rgba(0,0,0,0.2);
                        text-align: center;
                        max-width: 400px;
                    }
                    h1 {
                        color: #2d3748;
                        margin-bottom: 1rem;
                        font-size: 1.5rem;
                    }
                    p {
                        color: #4a5568;
                        line-height: 1.6;
                        margin-bottom: 1.5rem;
                    }
                    .success-icon {
                        font-size: 4rem;
                        margin-bottom: 1rem;
                    }
                </style>
            </head>
            <body>
                <div class="container">
                    <div class="success-icon">✅</div>
                    <h1>Authorization Successful!</h1>
                    <p>Your Google account has been connected to Morning Bulletin.</p>
                    <p>You can now close this window and return to the app.</p>
                </div>
            </body>
        </html>
        """
    )


@app.get("/auth/google/status/{user_id}")
def google_auth_status(user_id: str, db: Session = Depends(get_db)):
    """
    Check if a user has connected Gmail or Calendar.
    Returns combined connection status for both services.
    """
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    # Check for separate Gmail and Calendar accounts
    gmail_account = (
        db.query(ExternalAccount)
        .filter(ExternalAccount.user_id == user_id, ExternalAccount.provider == "google_gmail")
        .first()
    )

    calendar_account = (
        db.query(ExternalAccount)
        .filter(ExternalAccount.user_id == user_id, ExternalAccount.provider == "google_calendar")
        .first()
    )

    # Helper to check expiration
    def is_expired(account):
        if account and account.token_expires_at:
            now_utc = datetime.now(timezone.utc)
            return account.token_expires_at < now_utc
        return None

    # Return combined status
    has_any_connection = gmail_account is not None or calendar_account is not None

    return {
        "connected": has_any_connection,
        "gmail": {
            "connected": gmail_account is not None,
            "account_email": gmail_account.account_email if gmail_account else None,
            "has_refresh_token": bool(gmail_account.refresh_token) if gmail_account else False,
            "is_expired": is_expired(gmail_account),
            "expires_at": gmail_account.token_expires_at.isoformat() if (gmail_account and gmail_account.token_expires_at) else None,
            "scopes": gmail_account.scopes if gmail_account else None,
            "provider": "google_gmail" if gmail_account else None
        },
        "calendar": {
            "connected": calendar_account is not None,
            "account_email": calendar_account.account_email if calendar_account else None,
            "has_refresh_token": bool(calendar_account.refresh_token) if calendar_account else False,
            "is_expired": is_expired(calendar_account),
            "expires_at": calendar_account.token_expires_at.isoformat() if (calendar_account and calendar_account.token_expires_at) else None,
            "scopes": calendar_account.scopes if calendar_account else None,
            "provider": "google_calendar" if calendar_account else None
        }
    }


# -------------------------------------------------------------------
# Service-Specific OAuth Endpoints - Gmail
# -------------------------------------------------------------------
@app.get("/auth/google-gmail/start")
def google_gmail_oauth_start(user_id: str, db: Session = Depends(get_db)):
    """
    Returns the Google OAuth authorization URL for Gmail access only.
    Used by mobile apps to request Gmail-specific permissions.
    """
    # Verify user exists
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    # Gmail-specific redirect URI
    gmail_redirect_uri = GOOGLE_REDIRECT_URI.replace("/auth/google/callback", "/auth/google-gmail/callback")
    print(f"Gmail redirect URI: {gmail_redirect_uri}")

    # Create OAuth flow with Gmail-specific scopes
    flow = Flow.from_client_config(
        {
            "web": {
                "client_id": GOOGLE_CLIENT_ID,
                "client_secret": GOOGLE_CLIENT_SECRET,
                "auth_uri": "https://accounts.google.com/o/oauth2/auth",
                "token_uri": "https://oauth2.googleapis.com/token",
                "redirect_uris": [gmail_redirect_uri],
            }
        },
        scopes=GMAIL_SCOPES,
        redirect_uri=gmail_redirect_uri,
    )

    # Generate state for CSRF protection and mark as mobile + gmail service
    state = secrets.token_urlsafe(32)
    oauth_states[state] = f"mobile:gmail:{user_id}"

    authorization_url, _ = flow.authorization_url(
        access_type="offline",
        state=state,
        prompt="consent",  # Force consent to get refresh token
    )

    return {"auth_url": authorization_url}


@app.get("/auth/google-gmail/callback")
def google_gmail_callback(code: str, state: str, db: Session = Depends(get_db)):
    """
    Handles OAuth callback from Google for Gmail-specific authorization.
    Exchanges authorization code for tokens and accumulates scopes.
    """
    try:
        # Verify state
        if state not in oauth_states:
            print(f"ERROR: Invalid state parameter: {state}")
            raise HTTPException(status_code=400, detail="Invalid state parameter")

        state_value = oauth_states.pop(state)
        parts = state_value.split(":")
        is_mobile = parts[0] == "mobile"
        service = parts[1] if len(parts) > 2 else "combined"
        user_id = parts[2] if len(parts) > 2 else parts[1]

        print(f"Processing Gmail OAuth callback for user_id: {user_id}, service: {service}")

        # Verify user exists
        user = db.query(User).filter(User.id == user_id).first()
        if not user:
            print(f"ERROR: User not found: {user_id}")
            raise HTTPException(status_code=404, detail="User not found")

        # Gmail-specific redirect URI
        gmail_redirect_uri = GOOGLE_REDIRECT_URI.replace("/auth/google/callback", "/auth/google-gmail/callback")

        # Exchange code for tokens
        flow = Flow.from_client_config(
            {
                "web": {
                    "client_id": GOOGLE_CLIENT_ID,
                    "client_secret": GOOGLE_CLIENT_SECRET,
                    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
                    "token_uri": "https://oauth2.googleapis.com/token",
                    "redirect_uris": [gmail_redirect_uri],
                }
            },
            scopes=GMAIL_SCOPES,
            redirect_uri=gmail_redirect_uri,
        )

        print("Fetching tokens from Google...")
        # Google's include_granted_scopes=true returns all previously granted scopes
        # This causes oauthlib to raise a Warning exception about scope changes
        # We catch this and extract the token from the session
        try:
            flow.fetch_token(code=code)
            credentials = flow.credentials
        except Warning as w:
            # The Warning is raised AFTER the token is fetched, so we can get it from the session
            if "Scope has changed" in str(w):
                print(f"Note: Google returned additional scopes (this is normal): {w}")
                # Extract the token from the oauth2session which already has it
                from google.oauth2.credentials import Credentials
                from datetime import datetime, timezone, timedelta

                # Get token data from the session
                token = flow.oauth2session.token
                print(f"DEBUG: Session token keys: {token.keys() if token else 'None'}")
                print(f"DEBUG: Session token: {token}")

                # Parse expiry
                expires_in = token.get("expires_in", 3600)
                if "expires_at" in token:
                    # expires_at is a timestamp
                    expiry = datetime.fromtimestamp(token["expires_at"], tz=timezone.utc)
                else:
                    expiry = datetime.now(timezone.utc) + timedelta(seconds=expires_in)

                # Extract access_token with validation
                access_token = token.get("access_token")
                if not access_token:
                    # Try alternative token key
                    access_token = token.get("token")
                if not access_token:
                    print(f"❌ Failed to extract access_token from token dict keys: {token.keys()}")
                    raise ValueError("Failed to obtain access token from Google OAuth response")

                # Create credentials from the session token
                credentials = Credentials(
                    token=access_token,
                    refresh_token=token.get("refresh_token"),
                    token_uri="https://oauth2.googleapis.com/token",
                    client_id=GOOGLE_CLIENT_ID,
                    client_secret=GOOGLE_CLIENT_SECRET,
                    scopes=token.get("scope", "").split() if isinstance(token.get("scope"), str) else token.get("scope", []),
                    expiry=expiry,
                )
                print(f"Extracted token from session: {bool(credentials.token)}, scopes: {credentials.scopes}")
            else:
                raise

        print(f"Note: Google may return additional scopes beyond what we requested (this is expected)")
        print(f"Tokens received. Has refresh token: {bool(credentials.refresh_token)}")
        print(f"Scopes granted by Google: {credentials.scopes}")

        # Calculate token expiration
        if credentials.expiry:
            if credentials.expiry.tzinfo is not None:
                expires_at = credentials.expiry.astimezone(timezone.utc).replace(tzinfo=None)
            else:
                expires_at = credentials.expiry
        else:
            expires_at = datetime.utcnow() + timedelta(hours=1)

        print(f"Token expires at: {expires_at}")

        # Check if user already has a Gmail-specific account connected
        existing_account = (
            db.query(ExternalAccount)
            .filter(ExternalAccount.user_id == user_id, ExternalAccount.provider == "google_gmail")
            .first()
        )

        if existing_account:
            print(f"Updating existing Gmail account: {existing_account.id}")
            # Validate credentials.token before updating
            if credentials.token is None:
                print(f"⚠️ credentials.token is None, preserving existing token")
            else:
                existing_account.access_token = credentials.token

            # Always update refresh_token if available
            existing_account.refresh_token = credentials.refresh_token or existing_account.refresh_token
            existing_account.token_expires_at = expires_at
            existing_account.scopes = credentials.scopes or GMAIL_SCOPES
            flag_modified(existing_account, "scopes")
            print(f"Updated Gmail scopes: {existing_account.scopes}")
        else:
            print("Creating new external account for Gmail")
            # Validate credentials.token before creating account
            if credentials.token is None:
                print(f"❌ Cannot create account with null access_token")
                raise ValueError("Cannot create account with null access_token")

            # Get user's email from user settings if available
            account_email = user.email if user else "unknown@example.com"
            external_account = ExternalAccount(
                user_id=user_id,
                provider="google_gmail",  # Gmail-specific provider
                account_email=account_email,
                access_token=credentials.token,
                refresh_token=credentials.refresh_token,
                token_expires_at=expires_at,
                scopes=credentials.scopes or GMAIL_SCOPES,
            )
            db.add(external_account)
            print(f"Created new Gmail account with scopes: {external_account.scopes}")

        print("Committing to database...")
        db.commit()
        print("Successfully saved Gmail tokens!")

        # Trigger initial Gmail sync
        print("Triggering initial Gmail sync...")
        try:
            emails = fetch_recent_emails(db, str(user_id), hours=168)
            if emails:
                new_count = sync_emails_to_db(db, str(user_id), emails)
                print(f"  Initial sync: {new_count} new emails added")
        except Exception as sync_error:
            print(f"Error during initial Gmail sync: {sync_error}")

        # Auto-enable only email block after successful Gmail OAuth
        print("Auto-enabling email block...")
        try:
            settings = user.settings
            if settings and settings.blocks:
                blocks = settings.blocks
                for block in blocks:
                    if block.get("type") == "email" and not block.get("enabled", False):
                        block["enabled"] = True
                        print(f"  Enabled email block")
                        break

                settings.blocks = blocks
                flag_modified(settings, "blocks")
                db.commit()
                print("✓ Auto-enabled email block saved to database")
        except Exception as enable_error:
            print(f"Error auto-enabling email block: {enable_error}")

    except Exception as e:
        print(f"ERROR in Gmail OAuth callback: {type(e).__name__}: {str(e)}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=f"Internal server error: {str(e)}")

    # If mobile client, redirect to app using custom URL scheme
    if is_mobile:
        print("Redirecting to mobile app...")
        return RedirectResponse(url="morningbulletin://oauth-callback?success=true&service=gmail")

    # Otherwise show HTML success page
    return HTMLResponse(
        content="""
        <html>
            <head>
                <title>Gmail Authorization Successful</title>
                <style>
                    body {
                        font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, Cantarell, sans-serif;
                        display: flex;
                        justify-content: center;
                        align-items: center;
                        height: 100vh;
                        margin: 0;
                        background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                    }
                    .container {
                        background: white;
                        padding: 3rem;
                        border-radius: 12px;
                        box-shadow: 0 10px 40px rgba(0,0,0,0.2);
                        text-align: center;
                        max-width: 400px;
                    }
                    h1 {
                        color: #2d3748;
                        margin-bottom: 1rem;
                        font-size: 1.5rem;
                    }
                    p {
                        color: #4a5568;
                        line-height: 1.6;
                        margin-bottom: 1.5rem;
                    }
                    .success-icon {
                        font-size: 4rem;
                        margin-bottom: 1rem;
                    }
                </style>
            </head>
            <body>
                <div class="container">
                    <div class="success-icon">✉️</div>
                    <h1>Gmail Connected!</h1>
                    <p>Your Gmail account has been successfully connected to Morning Bulletin.</p>
                    <p>You can now close this window and return to the app.</p>
                </div>
            </body>
        </html>
        """
    )


@app.get("/auth/google-gmail/status")
def google_gmail_status(user_id: str, db: Session = Depends(get_db)):
    """
    Checks if a user has connected Gmail specifically.
    Returns Gmail-specific connection status for google_gmail provider.
    """
    # Check for Gmail-specific provider
    gmail_account = (
        db.query(ExternalAccount)
        .filter(ExternalAccount.user_id == user_id, ExternalAccount.provider == "google_gmail")
        .first()
    )

    if not gmail_account:
        return {
            "connected": False,
            "account_email": None,
            "scopes": None,
            "is_expired": None,
            "provider": None
        }

    # Check if token is expired
    is_expired = False
    if gmail_account.token_expires_at:
        now_utc = datetime.now(timezone.utc)
        expires_at = gmail_account.token_expires_at
        if expires_at.tzinfo is None:
            expires_at = expires_at.replace(tzinfo=timezone.utc)
        is_expired = expires_at < now_utc

    return {
        "connected": True,
        "account_email": gmail_account.account_email,
        "scopes": gmail_account.scopes,
        "is_expired": is_expired,
        "provider": "google_gmail"
    }


# -------------------------------------------------------------------
# Service-Specific OAuth Endpoints - Calendar
# -------------------------------------------------------------------
@app.get("/auth/google-calendar/start")
def google_calendar_oauth_start(user_id: str, db: Session = Depends(get_db)):
    """
    Returns the Google OAuth authorization URL for Calendar access only.
    Used by mobile apps to request Calendar-specific permissions.
    """
    # Verify user exists
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    # Calendar-specific redirect URI
    calendar_redirect_uri = GOOGLE_REDIRECT_URI.replace("/auth/google/callback", "/auth/google-calendar/callback")
    print(f"Calendar redirect URI: {calendar_redirect_uri}")

    # Create OAuth flow with Calendar-specific scopes
    flow = Flow.from_client_config(
        {
            "web": {
                "client_id": GOOGLE_CLIENT_ID,
                "client_secret": GOOGLE_CLIENT_SECRET,
                "auth_uri": "https://accounts.google.com/o/oauth2/auth",
                "token_uri": "https://oauth2.googleapis.com/token",
                "redirect_uris": [calendar_redirect_uri],
            }
        },
        scopes=CALENDAR_SCOPES,
        redirect_uri=calendar_redirect_uri,
    )

    # Generate state for CSRF protection and mark as mobile + calendar service
    state = secrets.token_urlsafe(32)
    oauth_states[state] = f"mobile:calendar:{user_id}"

    authorization_url, _ = flow.authorization_url(
        access_type="offline",
        state=state,
        prompt="consent",  # Force consent to get refresh token
    )

    return {"auth_url": authorization_url}


@app.get("/auth/google-calendar/callback")
def google_calendar_callback(code: str, state: str, db: Session = Depends(get_db)):
    """
    Handles OAuth callback from Google for Calendar-specific authorization.
    Exchanges authorization code for tokens and accumulates scopes.
    """
    try:
        # Verify state
        if state not in oauth_states:
            print(f"ERROR: Invalid state parameter: {state}")
            raise HTTPException(status_code=400, detail="Invalid state parameter")

        state_value = oauth_states.pop(state)
        parts = state_value.split(":")
        is_mobile = parts[0] == "mobile"
        service = parts[1] if len(parts) > 2 else "combined"
        user_id = parts[2] if len(parts) > 2 else parts[1]

        print(f"Processing Calendar OAuth callback for user_id: {user_id}, service: {service}")

        # Verify user exists
        user = db.query(User).filter(User.id == user_id).first()
        if not user:
            print(f"ERROR: User not found: {user_id}")
            raise HTTPException(status_code=404, detail="User not found")

        # Calendar-specific redirect URI
        calendar_redirect_uri = GOOGLE_REDIRECT_URI.replace("/auth/google/callback", "/auth/google-calendar/callback")

        # Exchange code for tokens
        flow = Flow.from_client_config(
            {
                "web": {
                    "client_id": GOOGLE_CLIENT_ID,
                    "client_secret": GOOGLE_CLIENT_SECRET,
                    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
                    "token_uri": "https://oauth2.googleapis.com/token",
                    "redirect_uris": [calendar_redirect_uri],
                }
            },
            scopes=CALENDAR_SCOPES,
            redirect_uri=calendar_redirect_uri,
        )

        print("Fetching tokens from Google...")
        # Google's include_granted_scopes=true returns all previously granted scopes
        # This causes oauthlib to raise a Warning exception about scope changes
        # We catch this and extract the token from the session
        try:
            flow.fetch_token(code=code)
            credentials = flow.credentials
        except Warning as w:
            # The Warning is raised AFTER the token is fetched, so we can get it from the session
            if "Scope has changed" in str(w):
                print(f"Note: Google returned additional scopes (this is normal): {w}")
                # Extract the token from the oauth2session which already has it
                from google.oauth2.credentials import Credentials
                from datetime import datetime, timezone, timedelta

                # Get token data from the session
                token = flow.oauth2session.token
                print(f"DEBUG: Session token keys: {token.keys() if token else 'None'}")
                print(f"DEBUG: Session token: {token}")

                # Parse expiry
                expires_in = token.get("expires_in", 3600)
                if "expires_at" in token:
                    # expires_at is a timestamp
                    expiry = datetime.fromtimestamp(token["expires_at"], tz=timezone.utc)
                else:
                    expiry = datetime.now(timezone.utc) + timedelta(seconds=expires_in)

                # Extract access_token with validation
                access_token = token.get("access_token")
                if not access_token:
                    # Try alternative token key
                    access_token = token.get("token")
                if not access_token:
                    print(f"❌ Failed to extract access_token from token dict keys: {token.keys()}")
                    raise ValueError("Failed to obtain access token from Google OAuth response")

                # Create credentials from the session token
                credentials = Credentials(
                    token=access_token,  # Now guaranteed to be valid
                    refresh_token=token.get("refresh_token"),
                    token_uri="https://oauth2.googleapis.com/token",
                    client_id=GOOGLE_CLIENT_ID,
                    client_secret=GOOGLE_CLIENT_SECRET,
                    scopes=token.get("scope", "").split() if isinstance(token.get("scope"), str) else token.get("scope", []),
                    expiry=expiry,
                )
                print(f"Extracted token from session: {bool(credentials.token)}, scopes: {credentials.scopes}")
            else:
                raise

        print(f"Note: Google may return additional scopes beyond what we requested (this is expected)")
        print(f"Tokens received. Has refresh token: {bool(credentials.refresh_token)}")
        print(f"Scopes granted by Google: {credentials.scopes}")

        # Calculate token expiration
        if credentials.expiry:
            if credentials.expiry.tzinfo is not None:
                expires_at = credentials.expiry.astimezone(timezone.utc).replace(tzinfo=None)
            else:
                expires_at = credentials.expiry
        else:
            expires_at = datetime.utcnow() + timedelta(hours=1)

        print(f"Token expires at: {expires_at}")

        # Check if user already has a Calendar-specific account connected
        existing_account = (
            db.query(ExternalAccount)
            .filter(ExternalAccount.user_id == user_id, ExternalAccount.provider == "google_calendar")
            .first()
        )

        if existing_account:
            print(f"Updating existing Calendar account: {existing_account.id}")
            # Validate credentials.token before updating
            if credentials.token is None:
                print(f"⚠️ credentials.token is None, preserving existing token")
            else:
                existing_account.access_token = credentials.token

            # Always update refresh_token if available
            existing_account.refresh_token = credentials.refresh_token or existing_account.refresh_token
            existing_account.token_expires_at = expires_at
            existing_account.scopes = credentials.scopes or CALENDAR_SCOPES
            flag_modified(existing_account, "scopes")
            print(f"Updated Calendar scopes: {existing_account.scopes}")
        else:
            print("Creating new external account for Calendar")
            # Validate credentials.token before creating account
            if credentials.token is None:
                print(f"❌ Cannot create account with null access_token")
                raise ValueError("Cannot create account with null access_token")

            # Get user's email from user settings if available
            account_email = user.email if user else "unknown@example.com"
            external_account = ExternalAccount(
                user_id=user_id,
                provider="google_calendar",  # Calendar-specific provider
                account_email=account_email,
                access_token=credentials.token,
                refresh_token=credentials.refresh_token,
                token_expires_at=expires_at,
                scopes=credentials.scopes or CALENDAR_SCOPES,
            )
            db.add(external_account)
            print(f"Created new Calendar account with scopes: {external_account.scopes}")

        print("Committing to database...")
        db.commit()
        print("Successfully saved Calendar tokens!")

        # Trigger initial Calendar sync
        print("Triggering initial Calendar sync...")
        try:
            events = fetch_todays_events(db, str(user_id))
            if events:
                new_count = sync_calendar_events_to_db(db, str(user_id), events)
                print(f"  Initial sync: {new_count} new events added")
        except Exception as sync_error:
            print(f"Error during initial Calendar sync: {sync_error}")

        # Auto-enable only calendar block after successful Calendar OAuth
        print("Auto-enabling calendar block...")
        try:
            settings = user.settings
            if settings and settings.blocks:
                blocks = settings.blocks
                for block in blocks:
                    if block.get("type") == "calendar" and not block.get("enabled", False):
                        block["enabled"] = True
                        print(f"  Enabled calendar block")
                        break

                settings.blocks = blocks
                flag_modified(settings, "blocks")
                db.commit()
                print("✓ Auto-enabled calendar block saved to database")
        except Exception as enable_error:
            print(f"Error auto-enabling calendar block: {enable_error}")

    except Exception as e:
        print(f"ERROR in Calendar OAuth callback: {type(e).__name__}: {str(e)}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=f"Internal server error: {str(e)}")

    # If mobile client, redirect to app using custom URL scheme
    if is_mobile:
        print("Redirecting to mobile app...")
        return RedirectResponse(url="morningbulletin://oauth-callback?success=true&service=calendar")

    # Otherwise show HTML success page
    return HTMLResponse(
        content="""
        <html>
            <head>
                <title>Calendar Authorization Successful</title>
                <style>
                    body {
                        font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, Cantarell, sans-serif;
                        display: flex;
                        justify-content: center;
                        align-items: center;
                        height: 100vh;
                        margin: 0;
                        background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                    }
                    .container {
                        background: white;
                        padding: 3rem;
                        border-radius: 12px;
                        box-shadow: 0 10px 40px rgba(0,0,0,0.2);
                        text-align: center;
                        max-width: 400px;
                    }
                    h1 {
                        color: #2d3748;
                        margin-bottom: 1rem;
                        font-size: 1.5rem;
                    }
                    p {
                        color: #4a5568;
                        line-height: 1.6;
                        margin-bottom: 1.5rem;
                    }
                    .success-icon {
                        font-size: 4rem;
                        margin-bottom: 1rem;
                    }
                </style>
            </head>
            <body>
                <div class="container">
                    <div class="success-icon">📅</div>
                    <h1>Calendar Connected!</h1>
                    <p>Your Google Calendar has been successfully connected to Morning Bulletin.</p>
                    <p>You can now close this window and return to the app.</p>
                </div>
            </body>
        </html>
        """
    )


@app.get("/auth/google-calendar/status")
def google_calendar_status(user_id: str, db: Session = Depends(get_db)):
    """
    Checks if a user has connected Google Calendar specifically.
    Returns Calendar-specific connection status for google_calendar provider.
    """
    # Check for Calendar-specific provider
    calendar_account = (
        db.query(ExternalAccount)
        .filter(ExternalAccount.user_id == user_id, ExternalAccount.provider == "google_calendar")
        .first()
    )

    if not calendar_account:
        return {
            "connected": False,
            "account_email": None,
            "scopes": None,
            "is_expired": None,
            "provider": None
        }

    # Check if token is expired
    is_expired = False
    if calendar_account.token_expires_at:
        now_utc = datetime.now(timezone.utc)
        expires_at = calendar_account.token_expires_at
        if expires_at.tzinfo is None:
            expires_at = expires_at.replace(tzinfo=timezone.utc)
        is_expired = expires_at < now_utc

    return {
        "connected": True,
        "account_email": calendar_account.account_email,
        "scopes": calendar_account.scopes,
        "is_expired": is_expired,
        "provider": "google_calendar"
    }
