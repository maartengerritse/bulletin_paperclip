# test_db.py
from sqlalchemy import create_engine
import os

from dotenv import load_dotenv
load_dotenv()

url = os.getenv("DATABASE_URL")
engine = create_engine(url)

try:
    with engine.connect() as conn:
        print("Connected!", conn)
except Exception as e:
    print("Error:", e)
