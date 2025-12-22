"""add bulletin unique constraint

Revision ID: f3a7bc12d456
Revises: de3acd732f23
Create Date: 2025-12-22 15:30:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = 'f3a7bc12d456'
down_revision: Union[str, Sequence[str], None] = 'de3acd732f23'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Add unique constraint on (user_id, date) to bulletins table."""
    # First, remove any duplicate bulletins (keep most recent by created_at)
    op.execute("""
        DELETE FROM bulletins
        WHERE id IN (
            SELECT id FROM (
                SELECT id, ROW_NUMBER() OVER (
                    PARTITION BY user_id, date
                    ORDER BY created_at DESC
                ) as rn
                FROM bulletins
            ) t
            WHERE t.rn > 1
        )
    """)

    # Add unique constraint
    op.create_unique_constraint(
        'uq_bulletins_user_date',
        'bulletins',
        ['user_id', 'date']
    )


def downgrade() -> None:
    """Remove unique constraint from bulletins table."""
    op.drop_constraint('uq_bulletins_user_date', 'bulletins', type_='unique')
