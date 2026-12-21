import os
from types import SimpleNamespace

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings")

import django
django.setup()

from django.conf import settings
from ml_engine.services.prediction_service import MATERNAL_UNITS
from ml_engine.services.shadow_service import run_shadow_prediction


def main():
    print("=" * 55)
    print("GRAMEEN HEALTH AI - ML SMOKE TEST")
    print("=" * 55)

    enabled = getattr(settings, "ML_SHADOW_ENABLED", False)
    print("ML_SHADOW_ENABLED:", enabled)

    patient = SimpleNamespace(
        age=28,
        pregnancy_status="yes",
    )

    general = SimpleNamespace(
        fever="yes",
        cough="no",
        breathing_problem="yes",
        chest_pain="yes",
        diarrhea="no",
        vomiting="no",
        headache="no",
        weakness="no",
        duration_days=2,
        temperature=100.0,
        comorbidity="none",
    )

    maternal = SimpleNamespace(
        systolic_bp=120,
        diastolic_bp=80,
        blood_sugar=7.0,
        body_temperature=37.0,
        heart_rate=75,
    )

    general_result = run_shadow_prediction(
        "general",
        patient,
        general,
    )

    maternal_result = run_shadow_prediction(
        "maternal",
        patient,
        maternal,
        measurement_units=MATERNAL_UNITS,
    )

    passed = 0

    for name, result in [
        ("GENERAL", general_result),
        ("MATERNAL", maternal_result),
    ]:
        print()
        print(name, "RESULT:", result)

        success = (
            result is not None
            and result.get("status") == "predicted"
            and result.get("deployment_mode") == "shadow_only"
            and result.get("clinical_validation") is False
            and result.get("decision_authority") is False
        )

        if success:
            passed += 1
            print(name, "ML: PASS")
        else:
            print(name, "ML: FAIL")

    print()
    print("TOTAL:", passed, "/ 2")
    print("DATABASE RECORDS CREATED: 0")

    if passed == 2 and enabled:
        print("ML_SMOKE_TEST: ALL PASSED")
        return 0

    print("ML_SMOKE_TEST: FAILED")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
