from pathlib import Path
import shutil
import ast

ROOT = Path.cwd()

targets = [
    (
        ROOT / "apps" / "triage" / "views.py",
        "general",
        "symptom_record",
        "create_general_alerts",
    ),
    (
        ROOT / "apps" / "maternal" / "views.py",
        "maternal",
        "maternal_record",
        "create_maternal_alerts",
    ),
]

import_line = (
    "from ml_engine.services.shadow_service "
    "import schedule_shadow_prediction"
)

changes = []

for path, case_type, record, alert_function in targets:

    source = path.read_text(encoding="utf-8-sig")

    if import_line in source:
        raise RuntimeError(
            f"Already integrated: {path}"
        )

    import_anchor = (
        "from apps.risk.models import RiskResult"
    )

    if source.count(import_anchor) != 1:
        raise RuntimeError(
            f"Import anchor mismatch: {path}"
        )

    alert_anchor = (
        f"        alerts = {alert_function}(\n"
        "            patient=patient,\n"
        "            risk_result=risk_result,\n"
        "            requesting_user=user,\n"
        "        ) or []"
    )

    if source.count(alert_anchor) != 1:
        raise RuntimeError(
            f"Alert anchor mismatch: {path}"
        )

    integration = (
        "\n\n"
        "        # Experimental ML shadow prediction.\n"
        "        # Existing rule-based decisions remain unchanged.\n"
        "        schedule_shadow_prediction(\n"
        f'            "{case_type}",\n'
        "            patient,\n"
        f"            {record},\n"
        "        )"
    )

    updated = source.replace(
        import_anchor,
        import_anchor + "\n\n" + import_line,
        1,
    )

    updated = updated.replace(
        alert_anchor,
        alert_anchor + integration,
        1,
    )

    ast.parse(updated)

    backup = path.with_name(
        "views.py.pre_ml_shadow.bak"
    )

    if backup.exists():
        raise RuntimeError(
            f"Backup already exists: {backup}"
        )

    changes.append(
        (path, backup, updated, case_type)
    )

# All anchors and syntax checked before writing.

for path, backup, updated, case_type in changes:

    shutil.copy2(path, backup)

    path.write_text(
        updated,
        encoding="utf-8",
    )

    print(f"PASS: {case_type} API integrated")
    print(f"Backup: {backup}")

print("\nSHADOW API INTEGRATION COMPLETED")

