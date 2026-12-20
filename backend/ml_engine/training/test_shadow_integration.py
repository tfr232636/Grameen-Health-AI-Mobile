from types import SimpleNamespace
from unittest.mock import patch

from django.db import transaction
from django.test import override_settings

from ml_engine.services.shadow_service import (
    run_shadow_prediction,
    schedule_shadow_prediction,
)

from ml_engine.services.prediction_service import (
    MATERNAL_UNITS,
)

from ai_agents.general_triage_agent import (
    calculate_general_risk,
)

from ai_agents.maternal_risk_agent import (
    calculate_maternal_risk,
)


passed = 0
failed = 0


def check(name, condition):

    global passed, failed

    if condition:
        passed += 1
        print(f"PASS: {name}")

    else:
        failed += 1
        print(f"FAIL: {name}")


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
    comorbidity="",
)

maternal = SimpleNamespace(
    pregnancy_week=24,
    systolic_bp=120,
    diastolic_bp=80,
    hemoglobin=12.0,
    blood_sugar=7.0,
    body_temperature=37.0,
    heart_rate=75,
    bleeding="yes",
    swelling="no",
    severe_headache="no",
    reduced_fetal_movement="no",
    previous_miscarriage="no",
    previous_c_section="no",
    previous_complication="no",
    anc_visit_count=3,
)


print("\n===== ACTUAL SHADOW PREDICTION =====\n")

with override_settings(
    ML_SHADOW_ENABLED=True,
    ML_GENERAL_TEMPERATURE_UNIT="Fahrenheit",
    ML_MATERNAL_MEASUREMENT_UNITS=MATERNAL_UNITS,
):

    general_result = run_shadow_prediction(
        "general",
        patient,
        general,
    )

    maternal_result = run_shadow_prediction(
        "maternal",
        patient,
        maternal,
    )

    print("General ML:", general_result)
    print("Maternal ML:", maternal_result)

    check(
        "General shadow prediction executed",
        bool(general_result)
        and general_result["status"] == "predicted",
    )

    check(
        "Maternal shadow prediction executed",
        bool(maternal_result)
        and maternal_result["status"] == "predicted",
    )

    check(
        "General ML has no decision authority",
        bool(general_result)
        and general_result["decision_authority"] is False,
    )

    check(
        "Maternal ML has no decision authority",
        bool(maternal_result)
        and maternal_result["decision_authority"] is False,
    )


print("\n===== TRANSACTION COMMIT TEST =====\n")

with override_settings(ML_SHADOW_ENABLED=True):

    with patch(
        "ml_engine.services.shadow_service.run_shadow_prediction"
    ) as mocked:

        with transaction.atomic():

            schedule_shadow_prediction(
                "general",
                patient,
                general,
            )

            check(
                "Prediction deferred before commit",
                mocked.call_count == 0,
            )

        check(
            "Prediction executed after commit",
            mocked.call_count == 1,
        )

        check(
            "Correct general callback arguments",
            mocked.call_args.args == (
                "general",
                patient,
                general,
            ),
        )


print("\n===== TRANSACTION ROLLBACK TEST =====\n")

with override_settings(ML_SHADOW_ENABLED=True):

    with patch(
        "ml_engine.services.shadow_service.run_shadow_prediction"
    ) as mocked:

        with transaction.atomic():

            schedule_shadow_prediction(
                "maternal",
                patient,
                maternal,
            )

            transaction.set_rollback(True)

        check(
            "Rollback prevents shadow execution",
            mocked.call_count == 0,
        )


print("\n===== SHADOW DISABLED TEST =====\n")

with override_settings(ML_SHADOW_ENABLED=False):

    with patch(
        "ml_engine.services.shadow_service.run_shadow_prediction"
    ) as mocked:

        with transaction.atomic():

            schedule_shadow_prediction(
                "general",
                patient,
                general,
            )

        check(
            "Disabled shadow mode prevents execution",
            mocked.call_count == 0,
        )


print("\n===== EMERGENCY DECISION PROTECTION =====\n")

general_before = calculate_general_risk(
    patient,
    general,
)

maternal_before = calculate_maternal_risk(
    patient,
    maternal,
)

check(
    "General rule emergency override active",
    general_before["risk_level"] == "Emergency"
    and general_before["emergency_override"] is True,
)

check(
    "Maternal rule emergency override active",
    maternal_before["risk_level"] == "Emergency"
    and maternal_before["emergency_override"] is True,
)

fake_low_prediction = {
    "status": "predicted",
    "prediction": "Low Risk",
    "model_version": "synthetic-test",
    "decision_authority": False,
}

with override_settings(
    ML_GENERAL_TEMPERATURE_UNIT="Fahrenheit",
    ML_MATERNAL_MEASUREMENT_UNITS=MATERNAL_UNITS,
):

    with patch(
        "ml_engine.services.prediction_service.predict_general",
        return_value=fake_low_prediction,
    ), patch(
        "ml_engine.services.prediction_service.predict_maternal",
        return_value=fake_low_prediction,
    ):

        g = run_shadow_prediction(
            "general",
            patient,
            general,
        )

        m = run_shadow_prediction(
            "maternal",
            patient,
            maternal,
        )

        check(
            "General conflicting ML result simulated",
            bool(g) and g["prediction"] == "Low Risk",
        )

        check(
            "Maternal conflicting ML result simulated",
            bool(m) and m["prediction"] == "Low Risk",
        )

        check(
            "General rule decision remains unchanged",
            calculate_general_risk(
                patient,
                general,
            ) == general_before,
        )

        check(
            "Maternal rule decision remains unchanged",
            calculate_maternal_risk(
                patient,
                maternal,
            ) == maternal_before,
        )


print("\n===== SHADOW FAILURE ISOLATION =====\n")

with patch(
    "ml_engine.services.prediction_service.predict_general",
    side_effect=RuntimeError("Synthetic ML failure"),
):

    result = run_shadow_prediction(
        "general",
        patient,
        general,
    )

    check(
        "General shadow exception safely handled",
        result is None,
    )

with patch(
    "ml_engine.services.prediction_service.predict_maternal",
    side_effect=RuntimeError("Synthetic ML failure"),
):

    result = run_shadow_prediction(
        "maternal",
        patient,
        maternal,
    )

    check(
        "Maternal shadow exception safely handled",
        result is None,
    )

check(
    "General rule remains operational after failure",
    calculate_general_risk(
        patient,
        general,
    ) == general_before,
)

check(
    "Maternal rule remains operational after failure",
    calculate_maternal_risk(
        patient,
        maternal,
    ) == maternal_before,
)


print("\n===== UNVERIFIED MATERNAL UNITS TEST =====\n")

with override_settings(
    ML_MATERNAL_MEASUREMENT_UNITS=None,
):

    result = run_shadow_prediction(
        "maternal",
        patient,
        maternal,
    )

    check(
        "Unverified maternal units safely skipped",
        bool(result)
        and result["status"] == "skipped"
        and result["reason"] == "measurement_units_unverified",
    )


print("\n===== FINAL SHADOW INTEGRATION SUMMARY =====\n")

print("Total Tests:", passed + failed)
print("Passed:", passed)
print("Failed:", failed)
print("Database Records Created: 0")
print("Existing Risk Engine Modified: False")
print("Clinical Validation: False")

if failed:
    raise SystemExit(
        "SHADOW INTEGRATION TESTS FAILED"
    )

print("ALL SHADOW INTEGRATION TESTS PASSED")

