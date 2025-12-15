import uuid

from sqlalchemy import (
    Column,
    String,
    DateTime,
    Text,
    Date,
    Time,
    ForeignKey,
)
from sqlalchemy.dialects.postgresql import UUID, JSONB
from sqlalchemy.sql import func
from sqlalchemy.orm import relationship

from db import Base


class User(Base):
    __tablename__ = "users"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    email = Column(String, unique=True, nullable=False)
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )

    settings = relationship("UserSettings", back_populates="user", uselist=False)
    bulletins = relationship("Bulletin", back_populates="user")


class UserSettings(Base):
    __tablename__ = "user_settings"

    user_id = Column(
        UUID(as_uuid=True),
        ForeignKey("users.id"),
        primary_key=True,
    )
    name = Column(String, nullable=False)
    timezone = Column(String, nullable=False)        # e.g. "Europe/Amsterdam"
    bulletin_time = Column(Time, nullable=False)     # local time, e.g. 07:30
    tone = Column(String, nullable=False, default="neutral")
    hosts = Column(JSONB, nullable=False, default=list)   # [{id,name,role}, ...]
    blocks = Column(JSONB, nullable=False)                # [{id,type,enabled,position,config}, ...]

    user = relationship("User", back_populates="settings")


class Bulletin(Base):
    __tablename__ = "bulletins"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(
        UUID(as_uuid=True),
        ForeignKey("users.id"),
        nullable=False,
    )
    date = Column(Date, nullable=False)
    blocks = Column(JSONB, nullable=False)  # [{id,spoken_text}, ...]
    script = Column(Text, nullable=False)
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )

    user = relationship("User", back_populates="bulletins")


class ExternalAccount(Base):
    __tablename__ = "external_accounts"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(
        UUID(as_uuid=True),
        ForeignKey("users.id"),
        nullable=False,
    )
    provider = Column(String, nullable=False)  # "google", "outlook", etc.
    account_email = Column(String, nullable=False)
    access_token = Column(Text, nullable=False)
    refresh_token = Column(Text, nullable=True)
    token_expires_at = Column(DateTime(timezone=True), nullable=True)
    scopes = Column(JSONB, nullable=False, default=list)  # ["gmail", "calendar"]
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )
    updated_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now(),
        nullable=False,
    )

    user = relationship("User", backref="external_accounts")


class EmailThread(Base):
    __tablename__ = "email_threads"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(
        UUID(as_uuid=True),
        ForeignKey("users.id"),
        nullable=False,
    )
    external_id = Column(String, nullable=False)  # Gmail message ID
    sender = Column(String, nullable=False)
    subject = Column(Text, nullable=False)
    snippet = Column(Text, nullable=False)
    received_at = Column(DateTime(timezone=True), nullable=False)
    is_important = Column(String, nullable=False, default="false")
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )

    user = relationship("User", backref="email_threads")


class CalendarEvent(Base):
    __tablename__ = "calendar_events"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(
        UUID(as_uuid=True),
        ForeignKey("users.id"),
        nullable=False,
    )
    external_id = Column(String, nullable=False)  # Google Calendar event ID
    title = Column(String, nullable=False)
    start_time = Column(DateTime(timezone=True), nullable=False)
    end_time = Column(DateTime(timezone=True), nullable=False)
    location = Column(String, nullable=True)
    description = Column(Text, nullable=True)
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )

    user = relationship("User", backref="calendar_events")
