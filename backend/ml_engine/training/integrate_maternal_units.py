from pathlib import Path
import ast

path = Path("apps/maternal/views.py")

source = path.read_text(encoding="utf-8-sig")

old = """        schedule_shadow_prediction(
            "maternal",
            patient,
            maternal_record,
        )"""

new = """        from ml_engine.services.prediction_service import (
            MATERNAL_UNITS,
        )

        submitted_units = request.data.get(
            "measurement_units"
        )

        verified_units = (
            dict(MATERNAL_UNITS)
            if isinstance(submitted_units, dict)
            and submitted_units == MATERNAL_UNITS
            else None
        )

        schedule_shadow_prediction(
            "maternal",
            patient,
            maternal_record,
            measurement_units=verified_units,
        )"""

assert source.count(old) == 1, "Source anchor mismatch"

updated = source.replace(old, new)

ast.parse(updated)

backup = path.with_suffix(".py.pre_unit_contract.bak")

assert not backup.exists(), "Backup already exists"

backup.write_bytes(path.read_bytes())

path.write_text(updated, encoding="utf-8")

print("PASS: Maternal API unit contract updated")

