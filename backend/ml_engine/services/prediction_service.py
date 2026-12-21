import hashlib
import logging
from functools import lru_cache
from pathlib import Path
from math import isfinite

logger = logging.getLogger(__name__)

ROOT = Path(__file__).resolve().parents[1]
MODELS = ROOT / "models"

GENERAL_FEATURES = [
    "age",
    "fever",
    "cough",
    "breathing_problem",
    "chest_pain",
    "diarrhea",
    "vomiting",
    "headache",
    "weakness",
    "duration_days",
    "temperature",
    "has_comorbidity",
]

MATERNAL_FEATURES = [
    "age",
    "systolic_bp",
    "diastolic_bp",
    "blood_sugar",
    "body_temperature",
    "heart_rate",
]

MATERNAL_UNITS = {
    "age": "years",
    "systolic_bp": "mmHg",
    "diastolic_bp": "mmHg",
    "blood_sugar": "mmol/L",
    "body_temperature": "Celsius",
    "heart_rate": "bpm",
}

NO_COMORBIDITY_VALUES = {
    "",
    "none",
    "no",
    "null",
    "n/a",
    "na",
    "not applicable",
    "no comorbidity",
    "no known comorbidity",
    "no known comorbidities",
}


class PredictionSkipped(Exception):
    pass


def skipped_result(case_type, reason):

    return {
        "status": "skipped",
        "case_type": case_type,
        "reason": reason,
        "prediction": None,
        "deployment_mode": "shadow_only",
        "clinical_validation": False,
        "decision_authority": False,
    }


@lru_cache(maxsize=2)
def load_model(case_type):

    import joblib
    import sklearn

    filenames = {
        "general": "general_risk_v1.joblib",
        "maternal": "maternal_risk_v1.joblib",
    }

    expected_features = {
        "general": GENERAL_FEATURES,
        "maternal": MATERNAL_FEATURES,
    }

    expected_classes = {
        "general": [0, 1, 2, 3],
        "maternal": [0, 1, 2],
    }

    if case_type not in filenames:
        raise PredictionSkipped("unsupported_case_type")

    model_path = MODELS / filenames[case_type]

    if not model_path.is_file():
        raise PredictionSkipped("model_unavailable")

    # Load only trusted, locally generated artifacts.
    artifact = joblib.load(model_path)

    model = artifact["model"]
    metadata = artifact["metadata"]

    if metadata["sklearn_version"] != sklearn.__version__:
        raise PredictionSkipped("model_version_incompatible")

    if metadata["model_version"] != f"{case_type}-v1":
        raise PredictionSkipped("unexpected_model_version")

    if metadata["features"] != expected_features[case_type]:
        raise PredictionSkipped("feature_schema_mismatch")

    if list(model.classes_) != expected_classes[case_type]:
        raise PredictionSkipped("class_schema_mismatch")

    if metadata.get("deployment_mode") != "shadow_only":
        raise PredictionSkipped("invalid_deployment_mode")

    if metadata.get("clinical_validation") is not False:
        raise PredictionSkipped("invalid_validation_metadata")

    if metadata.get("emergency_override_required") is not True:
        raise PredictionSkipped("invalid_safety_metadata")

    return model, metadata


def verify_general_rule_version(metadata):

    agent_path = (
        ROOT.parent
        / "ai_agents"
        / "general_triage_agent.py"
    )

    raw = agent_path.read_bytes()

    lf = raw.replace(b"\r\n", b"\n")
    crlf = lf.replace(b"\n", b"\r\n")

    valid_hashes = {
        hashlib.sha256(raw).hexdigest(),
        hashlib.sha256(lf).hexdigest(),
        hashlib.sha256(crlf).hexdigest(),
    }

    if metadata["rule_engine_sha256"] not in valid_hashes:
        raise PredictionSkipped("rule_engine_version_changed")


def numeric_value(value, field, allow_missing=False):

    if value is None:

        if allow_missing:
            return float("nan")

        raise PredictionSkipped(
            f"missing_measurement:{field}"
        )

    if isinstance(value, bool):
        raise PredictionSkipped(
            f"invalid_measurement:{field}"
        )

    try:
        number = float(value)

    except (TypeError, ValueError, OverflowError):
        raise PredictionSkipped(
            f"invalid_measurement:{field}"
        )

    if not isfinite(number):
        raise PredictionSkipped(
            f"non_finite_measurement:{field}"
        )

    return number


def binary_value(value, field):

    if value not in ("yes", "no"):
        raise PredictionSkipped(
            f"invalid_binary_feature:{field}"
        )

    return int(value == "yes")


def validate_training_ranges(
    values,
    metadata,
    missing_allowed=(),
):

    ranges = metadata["training_feature_ranges"]

    for field, value in values.items():

        if not isfinite(value):

            if field in missing_allowed:
                continue

            raise PredictionSkipped(
                f"missing_measurement:{field}"
            )

        limits = ranges[field]

        if not limits["min"] <= value <= limits["max"]:
            raise PredictionSkipped(
                f"outside_training_range:{field}"
            )


def build_general_features(patient, symptom):

    values = {
        "age": numeric_value(
            patient.age,
            "age",
        ),
    }

    for field in GENERAL_FEATURES[1:9]:

        values[field] = binary_value(
            getattr(symptom, field),
            field,
        )

    values["duration_days"] = numeric_value(
        symptom.duration_days,
        "duration_days",
    )

    values["temperature"] = numeric_value(
        symptom.temperature,
        "temperature",
        allow_missing=True,
    )

    raw_comorbidity = symptom.comorbidity

    normalized = (
        str(raw_comorbidity).strip().casefold()
        if raw_comorbidity is not None
        else ""
    )

    values["has_comorbidity"] = int(
        normalized not in NO_COMORBIDITY_VALUES
    )

    return values


def build_maternal_features(patient, maternal):

    if patient.pregnancy_status != "yes":
        raise PredictionSkipped("not_pregnant")

    values = {
        "age": numeric_value(
            patient.age,
            "age",
        ),
    }

    for field in MATERNAL_FEATURES[1:]:

        values[field] = numeric_value(
            getattr(maternal, field),
            field,
        )

    if values["systolic_bp"] <= values["diastolic_bp"]:
        raise PredictionSkipped(
            "invalid_blood_pressure_relationship"
        )

    return values


def run_prediction(case_type, model, metadata, values):

    import pandas as pd

    features = metadata["features"]

    frame = pd.DataFrame(
        [values],
        columns=features,
    )

    predicted_class = int(
        model.predict(frame)[0]
    )

    prediction = metadata["class_mapping"][
        str(predicted_class)
    ]

    return {
        "status": "predicted",
        "case_type": case_type,
        "prediction": prediction,
        "predicted_class": predicted_class,
        "algorithm": metadata["algorithm"],
        "model_version": metadata["model_version"],
        "dataset_type": (
            "synthetic_rule_labelled"
            if case_type == "general"
            else "public_research"
        ),
        "deployment_mode": "shadow_only",
        "clinical_validation": False,
        "decision_authority": False,
    }


def predict_general(
    patient,
    symptom,
    *,
    temperature_unit=None,
):

    try:

        if (
            symptom.temperature is not None
            and temperature_unit != "Fahrenheit"
        ):
            raise PredictionSkipped(
                "temperature_unit_unverified"
            )

        model, metadata = load_model("general")

        verify_general_rule_version(metadata)

        values = build_general_features(
            patient,
            symptom,
        )

        validate_training_ranges(
            values,
            metadata,
            missing_allowed=("temperature",),
        )

        return run_prediction(
            "general",
            model,
            metadata,
            values,
        )

    except PredictionSkipped as exc:

        return skipped_result(
            "general",
            str(exc),
        )

    except Exception:

        logger.warning(
            "General shadow ML prediction unavailable."
        )

        return skipped_result(
            "general",
            "prediction_unavailable",
        )


def predict_maternal(
    patient,
    maternal,
    *,
    measurement_units=None,
):

    try:

        values = build_maternal_features(
            patient,
            maternal,
        )

        if measurement_units != MATERNAL_UNITS:
            raise PredictionSkipped(
                "measurement_units_unverified"
            )

        model, metadata = load_model("maternal")

        validate_training_ranges(
            values,
            metadata,
        )

        return run_prediction(
            "maternal",
            model,
            metadata,
            values,
        )

    except PredictionSkipped as exc:

        return skipped_result(
            "maternal",
            str(exc),
        )

    except Exception:

        logger.warning(
            "Maternal shadow ML prediction unavailable."
        )

        return skipped_result(
            "maternal",
            "prediction_unavailable",
        )

