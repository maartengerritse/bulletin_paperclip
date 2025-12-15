from datetime import datetime, timedelta, timezone, date as dt_date
from typing import List, Dict, Any, Optional
import os

from google.oauth2.credentials import Credentials
from googleapiclient.discovery import build
from googleapiclient.errors import HttpError
from sqlalchemy.orm import Session

from models import ExternalAccount


def get_calendar_credentials(db: Session, user_id: str) -> Optional[Credentials]:
    """
    Retrieve Calendar credentials for a user from the external_accounts table.
    Returns None if no Calendar account is connected.
    """
    external_account = (
        db.query(ExternalAccount)
        .filter(
            ExternalAccount.user_id == user_id,
            ExternalAccount.provider == "google_calendar",
        )
        .first()
    )

    if not external_account:
        return None

    # Check if Calendar scope is present
    has_calendar_scope = any(
        "calendar" in scope.lower()
        for scope in (external_account.scopes or [])
    )
    if not has_calendar_scope:
        print(f"Calendar scope not found in scopes: {external_account.scopes}")
        return None

    # Build credentials object
    credentials = Credentials(
        token=external_account.access_token,
        refresh_token=external_account.refresh_token,
        token_uri="https://oauth2.googleapis.com/token",
        client_id=os.getenv("GOOGLE_CLIENT_ID"),
        client_secret=os.getenv("GOOGLE_CLIENT_SECRET"),
        scopes=[
            "https://www.googleapis.com/auth/calendar.readonly",
        ],
    )

    # Check if token is expired
    if external_account.token_expires_at:
        if datetime.now(timezone.utc) >= external_account.token_expires_at:
            # Token is expired, try to refresh
            if credentials.refresh_token:
                try:
                    credentials.refresh(Request())
                    # Update the stored tokens
                    external_account.access_token = credentials.token
                    external_account.token_expires_at = credentials.expiry
                    db.commit()
                except Exception as e:
                    print(f"Failed to refresh Calendar token: {e}")
                    return None
            else:
                return None

    return credentials


def fetch_todays_events(
    db: Session, user_id: str, target_date: Optional[dt_date] = None
) -> List[Dict[str, Any]]:
    """
    Fetch today's calendar events using Google Calendar API.

    Args:
        db: Database session
        user_id: User ID
        target_date: Optional date to fetch events for (defaults to today)

    Returns:
        List of calendar events with fields:
        - title: event title/summary
        - start_time: start datetime (ISO format)
        - end_time: end datetime (ISO format)
        - location: event location (if available)
        - description: event description (if available)
    """
    credentials = get_calendar_credentials(db, user_id)

    if not credentials:
        # No Calendar account connected, return empty list
        return []

    try:
        service = build("calendar", "v3", credentials=credentials)

        # Use provided date or today
        if target_date is None:
            target_date = dt_date.today()

        # Get start and end of the day in UTC
        start_of_day = datetime.combine(target_date, datetime.min.time()).replace(
            tzinfo=timezone.utc
        )
        end_of_day = datetime.combine(target_date, datetime.max.time()).replace(
            tzinfo=timezone.utc
        )

        # Fetch events from primary calendar
        events_result = (
            service.events()
            .list(
                calendarId="primary",
                timeMin=start_of_day.isoformat(),
                timeMax=end_of_day.isoformat(),
                singleEvents=True,
                orderBy="startTime",
                maxResults=50,
            )
            .execute()
        )

        items = events_result.get("items", [])

        if not items:
            return []

        events = []
        for item in items:
            # Extract event details
            title = item.get("summary", "Untitled Event")
            location = item.get("location", "")
            description = item.get("description", "")

            # Handle start/end times (can be date or dateTime)
            start = item.get("start", {})
            end = item.get("end", {})

            # Check if all-day event
            start_time = start.get("dateTime") or start.get("date")
            end_time = end.get("dateTime") or end.get("date")

            events.append({
                "title": title,
                "start_time": start_time,
                "end_time": end_time,
                "location": location,
                "description": description,
            })

        return events

    except HttpError as error:
        print(f"An error occurred fetching Calendar events: {error}")
        return []
    except Exception as e:
        print(f"Unexpected error fetching Calendar events: {e}")
        return []


# Import Request for token refresh
try:
    from google.auth.transport.requests import Request
except ImportError:
    # Fallback if not available
    Request = None
