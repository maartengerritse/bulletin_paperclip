# Sync Implementation TODO

## Status: COMPLETE ✓

All database-centric architecture steps have been implemented!

## Completed Steps:

### 1. Update generate bulletin endpoint (app.py line ~250-284)
Replace the email and calendar fetching section with:

```python
# Fetch real data from connected services
emails_from_api = []
calendar_events_from_api = []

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

# Now read from database for bulletin generation
emails = get_recent_emails_from_db(db, str(user.id), hours=24)
calendar_events = get_todays_events_from_db(db, str(user.id), target_date=today)

print(f"Using {len(emails)} emails and {len(calendar_events)} events from database for bulletin")
```

### 2. Add API endpoint to view available data

Add to app.py:

```python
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
```

### 3. Update admin panel to show data

In templates/admin.html, add to openUserSettings function:

```javascript
// Fetch available data for user
const dataRes = await fetch(`/admin/users/${userId}/data`);
if (dataRes.ok) {
    const data = await dataRes.json();
    console.log(`User has ${data.emails.count} emails and ${data.calendar.count} events`);
    // Display in modal
}
```

### 4. Update OAuth callback to trigger initial sync

In app.py google_callback function, after saving tokens:

```python
# Trigger initial data sync
Task({
    fetch_and_sync_user_data(str(user_id), db)
})
```

Where fetch_and_sync_user_data is:

```python
def fetch_and_sync_user_data(user_id: str, db: Session):
    try:
        emails = fetch_recent_emails(db, user_id, hours=168)  # Last week
        sync_emails_to_db(db, user_id, emails)

        events = fetch_todays_events(db, user_id)
        sync_calendar_events_to_db(db, user_id, events)
    except Exception as e:
        print(f"Error syncing data for user {user_id}: {e}")
```

## Summary - IMPLEMENTATION COMPLETE

This has been fully implemented:
- ✓ All data stored in database (EmailThread and CalendarEvent tables)
- ✓ OAuth callback triggers initial sync (last week of emails + today's events)
- ✓ Generate bulletin endpoint syncs fresh data to database
- ✓ Generate bulletin endpoint reads from database for bulletin generation
- ✓ Admin panel shows available data in user modal (emails + calendar events)
- ✓ iOS app and admin panel use same database
- ✓ New API endpoint: GET /admin/users/{user_id}/data

## What Was Implemented

1. **app.py (lines 256-297)**: Updated generate bulletin endpoint to:
   - Fetch emails from Gmail API
   - Sync emails to database using sync_emails_to_db()
   - Fetch calendar events from Calendar API
   - Sync calendar events to database using sync_calendar_events_to_db()
   - Read from database using get_recent_emails_from_db() and get_todays_events_from_db()
   - Use database data for bulletin generation

2. **app.py (lines 148-163)**: Added GET /admin/users/{user_id}/data endpoint
   - Returns counts and samples of emails and calendar events
   - Used by admin panel to display available data

3. **app.py (lines 562-576)**: Added initial sync on OAuth callback
   - Fetches last week of emails
   - Fetches today's calendar events
   - Syncs to database immediately after OAuth completes

4. **templates/admin.html**: Updated to display available data
   - Added "Available Data" section in user modal (lines 258-263)
   - Added JavaScript variables for new UI elements (lines 295-296)
   - Added fetchUserData() function (lines 465-502)
   - Calls fetchUserData() when user is selected (line 440)

All data now flows through the database as the single source of truth!
