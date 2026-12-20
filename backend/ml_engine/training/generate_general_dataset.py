import sys
import json
import hashlib
from pathlib import Path
from types import SimpleNamespace

import numpy as np
import pandas as pd

import matplotlib
matplotlib.use("Agg")

import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[1]
BACKEND = ROOT.parent

sys.path.insert(0, str(BACKEND))

from ai_agents.general_triage_agent import (
    calculate_general_risk,
)

DATASETS = ROOT / "datasets"
PROCESSED = ROOT / "processed"
EVALUATION = ROOT / "evaluation" / "general"

for folder in [DATASETS, PROCESSED, EVALUATION]:
    folder.mkdir(parents=True, exist_ok=True)

SEED = 42
TARGET_RECORDS = 20000

rng = np.random.default_rng(SEED)

SYMPTOMS = [
    "fever",
    "cough",
    "breathing_problem",
    "chest_pain",
    "diarrhea",
    "vomiting",
    "headache",
    "weakness",
]

FEATURES = [
    "age",
    *SYMPTOMS,
    "duration_days",
    "temperature",
    "has_comorbidity",
]

LABEL_MAP = {
    "Low Risk": 0,
    "Moderate Risk": 1,
    "High Risk": 2,
    "Emergency": 3,
}

rows = []
seen = set()

print("\n===== GENERAL SYNTHETIC DATASET GENERATION =====\n")

print("Target Records:", TARGET_RECORDS)
print("Random Seed:", SEED)
print("Label Source: Existing General Triage Agent")
print("Real Patient Data: False")

attempts = 0

while len(rows) < TARGET_RECORDS:

    attempts += 1

    if attempts > TARGET_RECORDS * 20:
        raise RuntimeError("Too many generation attempts")

    # Artificial symptom-density profiles.
    # These are NOT epidemiological probabilities.

    density = float(rng.choice(
        [0.08, 0.20, 0.40, 0.65],
        p=[0.30, 0.30, 0.25, 0.15],
    ))

    age = int(rng.integers(18, 81))

    flags = {
        name: int(rng.random() < density)
        for name in SYMPTOMS
    }

    duration = int(rng.integers(1, 15))

    has_comorbidity = int(
        rng.random() < 0.25
    )

    # General engine expects Fahrenheit.
    # Missing measurements remain missing.

    if rng.random() < 0.15:
        temperature = None

    elif flags["fever"]:
        temperature = round(
            float(rng.uniform(99.0, 105.0)),
            1,
        )

    else:
        temperature = round(
            float(rng.uniform(96.0, 99.0)),
            1,
        )

    row = {
        "age": age,
        **flags,
        "duration_days": duration,
        "temperature": temperature,
        "has_comorbidity": has_comorbidity,
    }

    key = tuple(row[name] for name in FEATURES)

    if key in seen:
        continue

    seen.add(key)

    patient = SimpleNamespace(age=age)

    symptom = SimpleNamespace(
        **{
            name: "yes" if value else "no"
            for name, value in flags.items()
        },
        duration_days=duration,
        temperature=temperature,
        comorbidity=(
            "synthetic_comorbidity"
            if has_comorbidity
            else ""
        ),
    )

    result = calculate_general_risk(
        patient,
        symptom,
    )

    risk_label = result["risk_level"]

    if risk_label not in LABEL_MAP:
        raise ValueError(
            f"Unexpected risk label: {risk_label}"
        )

    row.update({
        "risk_score": result["risk_score"],
        "risk_label": risk_label,
        "risk_class": LABEL_MAP[risk_label],
        "emergency_override": int(
            result["emergency_override"]
        ),
    })

    rows.append(row)

df = pd.DataFrame(rows)

print("\n===== DATASET INTEGRITY CHECKS =====\n")

assert len(df) == TARGET_RECORDS
assert not df.duplicated(subset=FEATURES).any()
assert set(df["risk_class"].unique()) == {0, 1, 2, 3}

assert not df[
    [f for f in FEATURES if f != "temperature"]
].isna().any().any()

emergency_mask = (
    (df["chest_pain"] == 1)
    & (df["breathing_problem"] == 1)
)

assert (
    df.loc[emergency_mask, "risk_class"] == 3
).all()

assert (
    df["emergency_override"] == emergency_mask.astype(int)
).all()

expected_classes = np.select(
    [
        emergency_mask,
        df["risk_score"] <= 20,
        df["risk_score"] <= 45,
        df["risk_score"] <= 70,
    ],
    [3, 0, 1, 2],
    default=3,
)

assert np.array_equal(
    expected_classes,
    df["risk_class"].to_numpy(),
)

print("Unique Records: PASS")
print("All Four Risk Classes: PASS")
print("Required Feature Integrity: PASS")
print("Emergency Override Integrity: PASS")
print("Risk Classification Integrity: PASS")

raw_path = DATASETS / "general_synthetic_v1.csv"

df.to_csv(raw_path, index=False)

# Keep rule outputs for auditing only.
# Do NOT include them as training features.

training_df = df[
    FEATURES + ["risk_label", "risk_class"]
].copy()

clean_path = PROCESSED / "general_cleaned.csv"

training_df.to_csv(clean_path, index=False)

print("\n===== GENERAL DATASET INFORMATION =====\n")

print("Total Records:", len(df))
print("Input Features:", len(FEATURES))
print("Feature Names:", FEATURES)

print(
    "Duplicate Feature Rows:",
    df.duplicated(subset=FEATURES).sum(),
)

print(
    "Missing Temperature Records:",
    df["temperature"].isna().sum(),
)

print(
    "Emergency Override Records:",
    int(emergency_mask.sum()),
)

print("\n===== RISK CLASS DISTRIBUTION =====\n")

order = list(LABEL_MAP.keys())

distribution = (
    df["risk_label"]
    .value_counts()
    .reindex(order)
)

print(distribution)

print("\n===== RISK CLASS PERCENTAGES =====\n")

print(
    (distribution / len(df) * 100).round(2)
)

print("\n===== RISK SCORE STATISTICS =====\n")

print(df["risk_score"].describe().round(2))

print("\n===== SAMPLE SYNTHETIC RECORDS =====\n")

print(df.head().to_string(index=False))

# Generate dataset distribution graph.

plt.figure(figsize=(9, 5))

bars = plt.bar(
    distribution.index,
    distribution.values,
    color=[
        "#15803D",
        "#CA8A04",
        "#EA580C",
        "#DC2626",
    ],
)

plt.bar_label(bars)
plt.title("Synthetic General Triage Risk Distribution")
plt.xlabel("Rule-generated Risk Class")
plt.ylabel("Number of Synthetic Records")
plt.tight_layout()

plt.savefig(
    EVALUATION / "class_distribution.png",
    dpi=200,
)

plt.close()

# Save reproducibility and provenance information.

agent_path = (
    BACKEND
    / "ai_agents"
    / "general_triage_agent.py"
)

metadata = {
    "dataset_version": "general-synthetic-v1",
    "dataset_type": "synthetic_rule_labelled",
    "records": len(df),
    "random_seed": SEED,
    "features": FEATURES,
    "label_mapping": LABEL_MAP,
    "label_source": (
        "ai_agents.general_triage_agent."
        "calculate_general_risk"
    ),
    "rule_engine_sha256": hashlib.sha256(
        agent_path.read_bytes()
    ).hexdigest(),
    "processed_dataset_sha256": hashlib.sha256(
        clean_path.read_bytes()
    ).hexdigest(),
    "class_distribution": {
        key: int(value)
        for key, value in distribution.items()
    },
    "temperature_unit": "Fahrenheit",
    "missing_temperature_records": int(
        df["temperature"].isna().sum()
    ),
    "emergency_override_records": int(
        emergency_mask.sum()
    ),
    "age_range": [18, 80],
    "real_patient_data": False,
    "clinical_validation": False,
    "intended_use": "Rule-engine approximation research",
    "deployment_mode": "shadow_only",
    "excluded_training_features": [
        "risk_score",
        "emergency_override",
        "risk_label",
    ],
}

(EVALUATION / "dataset_metadata.json").write_text(
    json.dumps(metadata, indent=4),
    encoding="utf-8",
)

print("\n===== FINAL GENERAL DATASET SUMMARY =====\n")

print("Total Synthetic Records:", len(df))
print("Input Features:", len(FEATURES))
print("Target Classes:", len(LABEL_MAP))
print("Duplicate Feature Rows: 0")
print("Raw Dataset:", raw_path)
print("Processed Dataset:", clean_path)
print("EDA Graphs Created: 1")
print("Clinical Validation: False")
print("Real Patient Data Used: False")
print("GENERAL SYNTHETIC DATASET GENERATION PASSED")

