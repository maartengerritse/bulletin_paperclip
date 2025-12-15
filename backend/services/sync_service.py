from datetime import datetime, timezone
from typing import List, Dict, Any
from sqlalchemy.orm import Session
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from dateutil import parser

from models import EmailThread, CalendarEvent


def sync_emails_to_db(
    db: Session, user_id: str, emails: List[Dict[str, Any]]
) -> int:
    """
    Store fetched emails in the database.
    Returns the number of new emails added.
    """
    new_count = 0

    for email in emails:
        # Extract external ID (you might need to adjust based on your email structure)
        external_id = email.get("id", email.get("external_id", ""))
        if not external_id:
            # Generate a unique ID from sender + subject + date
            import hashlib
            unique_str = f"{email['from']}|{email['subject']}|{email['date']}"
            external_id = hashlib.md5(unique_str.encode()).hexdigest()

        # Check if email already exists
        existing = (
            db.query(EmailThread)
            .filter(
                EmailThread.user_id == user_id,
                EmailThread.external_id == external_id
            )
            .first()
        )

        if existing:
            continue  # Skip if already exists

        # Parse received date
        try:
            if isinstance(email.get("date"), str):
                received_at = parser.parse(email["date"])
            else:
                received_at = datetime.now(timezone.utc)
        except:
            received_at = datetime.now(timezone.utc)

        # Create new email thread
        email_thread = EmailThread(
            user_id=user_id,
            external_id=external_id,
            sender=email.get("from", "Unknown"),
            subject=email.get("subject", "(No subject)"),
            snippet=email.get("snippet", ""),
            received_at=received_at,
            is_important=str(email.get("is_important", False)).lower()
        )

        db.add(email_thread)
        new_count += 1

    if new_count > 0:
        try:
            db.commit()
        except IntegrityError as e:
            # If we get a duplicate key error, rollback and continue
            # This can happen with race conditions or if the same email appears multiple times
            db.rollback()
            print(f"Warning: Duplicate email detected during sync, skipping: {e}")
            # Return 0 to indicate no new emails were added, but don't fail
            return 0

    return new_count


def sync_calendar_events_to_db(
    db: Session, user_id: str, events: List[Dict[str, Any]]
) -> int:
    """
    Store fetched calendar events in the database.
    Returns the number of new events added.
    """
    new_count = 0

    for event in events:
        external_id = event.get("id", event.get("external_id", ""))
        if not external_id:
            # Generate a unique ID from title + start time
            import hashlib
            unique_str = f"{event['title']}|{event['start_time']}"
            external_id = hashlib.md5(unique_str.encode()).hexdigest()

        # Check if event already exists
        existing = (
            db.query(CalendarEvent)
            .filter(
                CalendarEvent.user_id == user_id,
                CalendarEvent.external_id == external_id
            )
            .first()
        )

        if existing:
            continue  # Skip if already exists

        # Parse times
        try:
            if isinstance(event.get("start_time"), str):
                start_time = parser.parse(event["start_time"])
            else:
                start_time = datetime.now(timezone.utc)

            if isinstance(event.get("end_time"), str):
                end_time = parser.parse(event["end_time"])
            else:
                end_time = start_time
        except:
            start_time = datetime.now(timezone.utc)
            end_time = start_time

        # Create new calendar event
        calendar_event = CalendarEvent(
            user_id=user_id,
            external_id=external_id,
            title=event.get("title", "Untitled Event"),
            start_time=start_time,
            end_time=end_time,
            location=event.get("location"),
            description=event.get("description")
        )

        db.add(calendar_event)
        new_count += 1

    if new_count > 0:
        try:
            db.commit()
        except IntegrityError as e:
            # If we get a duplicate key error, rollback and continue
            db.rollback()
            print(f"Warning: Duplicate calendar event detected during sync, skipping: {e}")
            return 0

    return new_count


def get_recent_emails_from_db(
    db: Session, user_id: str, hours: int = 24, limit: int = 20
) -> List[Dict[str, Any]]:
    """
    Get recent emails from the database for a user.
    """
    cutoff = datetime.now(timezone.utc) - timedelta(hours=hours)

    emails = (
        db.query(EmailThread)
        .filter(
            EmailThread.user_id == user_id,
            EmailThread.received_at >= cutoff
        )
        .order_by(EmailThread.received_at.desc())
        .limit(limit)
        .all()
    )

    return [
        {
            "from": email.sender,
            "subject": email.subject,
            "snippet": email.snippet,
            "date": email.received_at.isoformat(),
            "is_important": email.is_important == "true"
        }
        for email in emails
    ]


def get_todays_events_from_db(
    db: Session, user_id: str, target_date=None
) -> List[Dict[str, Any]]:
    """
    Get today's calendar events from the database for a user.
    """
    from datetime import date as dt_date, timedelta

    if target_date is None:
        target_date = dt_date.today()

    start_of_day = datetime.combine(target_date, datetime.min.time()).replace(
        tzinfo=timezone.utc
    )
    end_of_day = datetime.combine(target_date, datetime.max.time()).replace(
        tzinfo=timezone.utc
    )

    events = (
        db.query(CalendarEvent)
        .filter(
            CalendarEvent.user_id == user_id,
            CalendarEvent.start_time >= start_of_day,
            CalendarEvent.start_time <= end_of_day
        )
        .order_by(CalendarEvent.start_time)
        .all()
    )

    return [
        {
            "title": event.title,
            "start_time": event.start_time.isoformat(),
            "end_time": event.end_time.isoformat(),
            "location": event.location or "",
            "description": event.description or ""
        }
        for event in events
    ]


# Import timedelta
from datetime import timedelta
