from datetime import datetime, timedelta, timezone
from typing import List, Dict, Any, Optional
import os

from google.oauth2.credentials import Credentials
from googleapiclient.discovery import build
from googleapiclient.errors import HttpError
from sqlalchemy.orm import Session

from models import ExternalAccount


def get_gmail_credentials(db: Session, user_id: str) -> Optional[Credentials]:
    """
    Retrieve Gmail credentials for a user from the external_accounts table.
    Returns None if no Gmail account is connected.
    """
    external_account = (
        db.query(ExternalAccount)
        .filter(
            ExternalAccount.user_id == user_id,
            ExternalAccount.provider == "google_gmail",
        )
        .first()
    )

    if not external_account:
        return None

    # Check if Gmail scope is present
    has_gmail_scope = any(
        "gmail" in scope.lower()
        for scope in (external_account.scopes or [])
    )
    if not has_gmail_scope:
        print(f"Gmail scope not found in scopes: {external_account.scopes}")
        return None

    # Build credentials object
    credentials = Credentials(
        token=external_account.access_token,
        refresh_token=external_account.refresh_token,
        token_uri="https://oauth2.googleapis.com/token",
        client_id=os.getenv("GOOGLE_CLIENT_ID"),
        client_secret=os.getenv("GOOGLE_CLIENT_SECRET"),
        scopes=[
            "https://www.googleapis.com/auth/gmail.readonly",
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
                    print(f"Failed to refresh Gmail token: {e}")
                    return None
            else:
                return None

    return credentials


def fetch_recent_emails(
    db: Session, user_id: str, hours: int = 24
) -> List[Dict[str, Any]]:
    """
    Fetch emails from the last N hours using Gmail API.

    Returns:
        List of email summaries with fields:
        - from: sender email/name
        - subject: email subject
        - snippet: preview text
        - date: datetime string
    """
    credentials = get_gmail_credentials(db, user_id)

    if not credentials:
        # No Gmail account connected, return empty list
        return []

    try:
        service = build("gmail", "v1", credentials=credentials)

        # Calculate timestamp for N hours ago
        now = datetime.now(timezone.utc)
        since = now - timedelta(hours=hours)
        since_timestamp = int(since.timestamp())

        # Query for recent emails
        query = f"after:{since_timestamp}"

        results = (
            service.users()
            .messages()
            .list(userId="me", q=query, maxResults=20)
            .execute()
        )

        messages = results.get("messages", [])

        if not messages:
            return []

        emails = []
        for msg in messages:
            # Get full message details
            message = (
                service.users()
                .messages()
                .get(userId="me", id=msg["id"], format="metadata")
                .execute()
            )

            headers = message.get("payload", {}).get("headers", [])

            # Extract headers
            from_header = ""
            subject_header = ""
            date_header = ""

            for header in headers:
                name = header.get("name", "").lower()
                value = header.get("value", "")

                if name == "from":
                    from_header = value
                elif name == "subject":
                    subject_header = value
                elif name == "date":
                    date_header = value

            emails.append({
                "from": from_header,
                "subject": subject_header,
                "snippet": message.get("snippet", ""),
                "date": date_header,
            })

        return emails

    except HttpError as error:
        print(f"An error occurred fetching Gmail emails: {error}")
        return []
    except Exception as e:
        print(f"Unexpected error fetching Gmail emails: {e}")
        return []


# Import Request for token refresh
try:
    from google.auth.transport.requests import Request
except ImportError:
    # Fallback if not available
    Request = None
