"""
Quick test script to verify OAuth configuration
"""
import os

# Read .env file manually
env_vars = {}
try:
    with open('.env', 'r') as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith('#') and '=' in line:
                key, value = line.split('=', 1)
                env_vars[key] = value
except FileNotFoundError:
    print("Error: .env file not found!")
    exit(1)

print("=" * 60)
print("GOOGLE OAUTH CONFIGURATION CHECK")
print("=" * 60)

client_id = env_vars.get("GOOGLE_CLIENT_ID", "")
client_secret = env_vars.get("GOOGLE_CLIENT_SECRET", "")
redirect_uri = env_vars.get("GOOGLE_REDIRECT_URI", "")

print(f"\nClient ID: {client_id}")
print(f"Has Client Secret: {'Yes' if client_secret and client_secret != 'YOUR_WEB_CLIENT_SECRET_HERE' else 'No'}")
print(f"Redirect URI: {redirect_uri}")

print("\n" + "=" * 60)
print("VERIFICATION CHECKLIST")
print("=" * 60)

print("\n1. Go to Google Cloud Console:")
print("   https://console.cloud.google.com/apis/credentials")

print("\n2. Find your OAuth 2.0 Client (should show this Client ID):")
print(f"   {client_id}")

print("\n3. Click on the client name to edit it")

print("\n4. Verify 'Application type' is set to: Web application")

print("\n5. Under 'Authorized redirect URIs', verify this EXACT URI is listed:")
print(f"   {redirect_uri}")
print("\n   ⚠️  It must match EXACTLY (including http vs https, trailing slashes, etc.)")

print("\n6. Verify these APIs are ENABLED:")
print("   - Gmail API")
print("   - Google Calendar API")
print("   Go to: https://console.cloud.google.com/apis/library")

print("\n7. Check OAuth consent screen configuration:")
print("   Go to: https://console.cloud.google.com/apis/credentials/consent")
print("   - Verify scopes include gmail.readonly and calendar.readonly")
print("   - If in Testing mode, verify your email is added as a test user")

print("\n" + "=" * 60)
print("COMMON ISSUES")
print("=" * 60)

print("\n• Redirect URI mismatch:")
print("  The URI in Google Cloud Console must EXACTLY match:")
print(f"  {redirect_uri}")

print("\n• Wrong OAuth client type:")
print("  Must be 'Web application', not 'iOS' or 'Desktop'")

print("\n• APIs not enabled:")
print("  Both Gmail API and Calendar API must be enabled")

print("\n• Testing mode restrictions:")
print("  If app is in Testing mode, only test users can authorize")

print("\n" + "=" * 60)
