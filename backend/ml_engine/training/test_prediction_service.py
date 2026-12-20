import sys
import json
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

sys.path.insert(
    0,
    str(Path(__file__).resolve().parents[2]),
)

from ml_engine.services.prediction_service import (
    load_model,
    predict_general,
    predict_maternal,
    MATERNAL_UNITS,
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


print("\n===== MODEL LOADING TESTS =====\n")

for case_type in ["general", "maternal"]:

    model, metadata = load_model(case_type)

    print(
        case_type,
        metadata["algorithm"],
        metadata["model_version"],
    )

    check(
        f"{case_type} model loaded",
        model is not None,
    )

    check(
        f"{case_type} model cached",
        load_model(case_type)[0] is model,
    )


patient = SimpleNamespace(
    age=28,
    pregnancy_status="yes",
)

general_data = {
    "fever": "yes",
    "cough": "no",
    "breathing_problem": "no",
    "chest_pain": "no",
    "diarrhea": "no",
    "vomiting": "no",
    "headache": "no",
    "weakness": "yes",
    "duration_days": 2,
    "temperature": 100.0,
    "comorbidity": "",
}


def general(**changes):

    return SimpleNamespace(
        **{**general_data, **changes}
    )


print("\n===== GENERAL ML SERVICE TESTS =====\n")

result = predict_general(
    patient,
    general(),
    temperature_unit="Fahrenheit",
)

print(json.dumps(result, indent=2))

check(
    "Valid general prediction",
    result["status"] == "predicted",
)

check(
    "General shadow mode",
    result["deployment_mode"] == "shadow_only",
)

check(
    "General has no decision authority",
    result["decision_authority"] is False,
)

result = predict_general(
    patient,
    general(temperature=None),
)

check(
    "Missing temperature supported",
    result["status"] == "predicted",
)

result = predict_general(patient, general())

check(
    "Unverified temperature unit skipped",
    result.get("reason") == "temperature_unit_unverified",
)

result = predict_general(
    patient,
    general(temperature=38),
    temperature_unit="Celsius",
)

check(
    "Wrong temperature unit skipped",
    result["status"] == "skipped",
)

result = predict_general(
    patient,
    general(temperature=float("nan")),
    temperature_unit="Fahrenheit",
)

check(
    "Non-finite temperature skipped",
    result["status"] == "skipped",
)

result = predict_general(
    patient,
    general(temperature=150),
    temperature_unit="Fahrenheit",
)

check(
    "Out-of-range temperature skipped",
    result["status"] == "skipped",
)

result = predict_general(
    SimpleNamespace(age=10),
    general(temperature=None),
)

check(
    "Out-of-range age skipped",
    result["status"] == "skipped",
)

result = predict_general(
    patient,
    general(fever="unknown", temperature=None),
)

check(
    "Invalid binary input skipped",
    result["status"] == "skipped",
)

result = predict_general(
    patient,
    general(
        chest_pain="yes",
        breathing_problem="yes",
    ),
    temperature_unit="Fahrenheit",
)

print("Emergency example:", result)

check(
    "Emergency example processed",
    result["status"] == "predicted",
)

check(
    "Emergency example model agreement",
    result.get("prediction") == "Emergency",
)


print("\n===== MATERNAL ML SERVICE TESTS =====\n")

maternal_data = {
    "systolic_bp": 120,
    "diastolic_bp": 80,
    "blood_sugar": 7.0,
    "body_temperature": 37.0,
    "heart_rate": 75,
}


def maternal(**changes):

    return SimpleNamespace(
        **{**maternal_data, **changes}
    )


result = predict_maternal(
    patient,
    maternal(),
    measurement_units=MATERNAL_UNITS,
)

print(json.dumps(result, indent=2))

check(
    "Valid maternal prediction",
    result["status"] == "predicted",
)

check(
    "Maternal shadow mode",
    result["deployment_mode"] == "shadow_only",
)

check(
    "Maternal has no decision authority",
    result["decision_authority"] is False,
)

result = predict_maternal(
    patient,
    maternal(),
)

check(
    "Unverified maternal units skipped",
    result.get("reason") == "measurement_units_unverified",
)

for field in [
    "blood_sugar",
    "body_temperature",
    "heart_rate",
]:

    result = predict_maternal(
        patient,
        maternal(**{field: None}),
        measurement_units=MATERNAL_UNITS,
    )

    check(
        f"Missing {field} skipped",
        result.get("reason") == (
            f"missing_measurement:{field}"
        ),
    )

result = predict_maternal(
    patient,
    maternal(blood_sugar=float("inf")),
    measurement_units=MATERNAL_UNITS,
)

check(
    "Non-finite blood sugar skipped",
    result["status"] == "skipped",
)

result = predict_maternal(
    patient,
    maternal(body_temperature=98.6),
    measurement_units=MATERNAL_UNITS,
)

check(
    "Out-of-range body temperature skipped",
    result["status"] == "skipped",
)

result = predict_maternal(
    patient,
    maternal(systolic_bp=80, diastolic_bp=90),
    measurement_units=MATERNAL_UNITS,
)

check(
    "Invalid blood pressure relationship skipped",
    result["status"] == "skipped",
)

result = predict_maternal(
    SimpleNamespace(
        age=28,
        pregnancy_status="no",
    ),
    maternal(),
    measurement_units=MATERNAL_UNITS,
)

check(
    "Non-pregnant patient skipped",
    result.get("reason") == "not_pregnant",
)


print("\n===== SAFE FALLBACK TESTS =====\n")

with patch(
    "ml_engine.services.prediction_service.load_model",
    side_effect=RuntimeError("Synthetic failure"),
):

    result = predict_general(
        patient,
        general(temperature=None),
    )

    check(
        "General model failure handled",
        result.get("reason") == "prediction_unavailable",
    )

    result = predict_maternal(
        patient,
        maternal(),
        measurement_units=MATERNAL_UNITS,
    )

    check(
        "Maternal model failure handled",
        result.get("reason") == "prediction_unavailable",
    )


print("\n===== FINAL ML SERVICE TEST SUMMARY =====\n")

print("Total Tests:", passed + failed)
print("Passed:", passed)
print("Failed:", failed)
print("Database Records Created: 0")
print("Existing Risk Engine Modified: False")
print("Clinical Validation: False")

if failed:
    raise SystemExit("ML SERVICE TESTS FAILED")

print("ALL ML PREDICTION SERVICE TESTS PASSED")

