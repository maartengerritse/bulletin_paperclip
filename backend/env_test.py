from dotenv import load_dotenv
import os

load_dotenv()

print("MODEL from env:", os.getenv("OPENAI_MODEL"))
print("API key prefix:", (os.getenv("OPENAI_API_KEY") or "")[:10])
