from __future__ import annotations

import os
import sys
from logging.config import fileConfig

from alembic import context
from sqlalchemy import engine_from_config, pool

from dotenv import load_dotenv

# -----------------------------------------------------------------------------
# Load .env so Alembic can see DATABASE_URL
# -----------------------------------------------------------------------------
load_dotenv()

# -----------------------------------------------------------------------------
# Make sure we can import from the project root (db.py, models.py, etc.)
# -----------------------------------------------------------------------------
BASE_DIR = os.path.dirname(os.path.dirname(__file__))
if BASE_DIR not in sys.path:
    sys.path.append(BASE_DIR)

from db import Base
from models import User, UserSettings, Bulletin  # noqa: F401

# -----------------------------------------------------------------------------
# Alembic config + logging
# -----------------------------------------------------------------------------
config = context.config

if config.config_file_name is not None:
    fileConfig(config.config_file_name)

target_metadata = Base.metadata


# -----------------------------------------------------------------------------
# Helper: Get database URL
# -----------------------------------------------------------------------------
def get_url() -> str:
    """
    Prefer DATABASE_URL from environment (.env), fallback to alembic.ini.
    """
    env_url = os.getenv("DATABASE_URL")
    if env_url:
        return env_url

    # Fallback: use sqlalchemy.url from alembic.ini if set
    return config.get_main_option("sqlalchemy.url")


# -----------------------------------------------------------------------------
# Offline migration mode
# -----------------------------------------------------------------------------
def run_migrations_offline() -> None:
    url = get_url()

    context.configure(
        url=url,
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
    )

    with context.begin_transaction():
        context.run_migrations()


# -----------------------------------------------------------------------------
# Online migration mode
# -----------------------------------------------------------------------------
def run_migrations_online() -> None:
    # Load current config section as a dict
    config_section = config.get_section(config.config_ini_section) or {}
    config_section["sqlalchemy.url"] = get_url()

    connectable = engine_from_config(
        config_section,
        prefix="sqlalchemy.",
        poolclass=pool.NullPool,
    )

    with connectable.connect() as connection:
        context.configure(
            connection=connection,
            target_metadata=target_metadata,
            compare_type=True,
        )

        with context.begin_transaction():
            context.run_migrations()


# -----------------------------------------------------------------------------
# Entrypoint for Alembic
# -----------------------------------------------------------------------------
if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
