import json
import hashlib
from pathlib import Path

import numpy as np
import pandas as pd

import matplotlib
matplotlib.use("Agg")

import matplotlib.pyplot as plt
import seaborn as sns

ROOT = Path(__file__).resolve().parents[1]

PROCESSED = ROOT / "processed"
EVALUATION = ROOT / "evaluation" / "maternal"
DATASET = ROOT / "datasets" / "maternal_uci"

PROCESSED.mkdir(parents=True, exist_ok=True)
EVALUATION.mkdir(parents=True, exist_ok=True)

files = list(DATASET.rglob("*.csv"))

if len(files) != 1:
    raise RuntimeError("Expected exactly one source CSV")

source = files[0]
source_hash = hashlib.sha256(source.read_bytes()).hexdigest()

df = pd.read_csv(source)
df.columns = df.columns.str.strip()

features = [
    "Age",
    "SystolicBP",
    "DiastolicBP",
    "BS",
    "BodyTemp",
    "HeartRate",
]

target = "RiskLevel"

if set(df.columns) != set(features + [target]):
    raise ValueError("Unexpected dataset schema")

original_count = len(df)

df[target] = df[target].str.strip().str.lower()

label_map = {
    "low risk": 0,
    "mid risk": 1,
    "high risk": 2,
}

if not df[target].isin(label_map).all():
    raise ValueError("Unexpected risk label")

if df.isna().any().any():
    raise ValueError("Unexpected missing values")

if not np.isfinite(df[features].to_numpy()).all():
    raise ValueError("Non-finite numerical values")

original_distribution = df[target].value_counts()

print("\n===== ORIGINAL DATASET =====\n")
print("Original Records:", original_count)
print(original_distribution)

# STEP 1: Remove exact duplicates.

clean = df.drop_duplicates().copy()

duplicates_removed = original_count - len(clean)

print("\n===== DUPLICATE REMOVAL =====\n")
print("Duplicates Removed:", duplicates_removed)
print("Remaining Records:", len(clean))

# STEP 2: Exclude identical inputs with conflicting labels.

label_counts = clean.groupby(features)[target].transform("nunique")

conflict_mask = label_counts > 1

conflicting = clean.loc[conflict_mask].copy()

conflict_groups = len(
    conflicting[features].drop_duplicates()
)

conflicting.to_csv(
    EVALUATION / "excluded_conflicting_records.csv",
    index=False,
)

clean = clean.loc[~conflict_mask].copy()

print("\n===== CONFLICTING LABEL REMOVAL =====\n")
print("Conflicting Groups:", conflict_groups)
print("Conflicting Records Removed:", len(conflicting))
print("Remaining Records:", len(clean))

# STEP 3: Exclude clearly suspicious measurements.
# These are research data-quality checks,
# not clinical diagnostic thresholds.

invalid_mask = (
    (clean["HeartRate"] < 20)
    | (clean["HeartRate"] > 250)
    | (clean["Age"] <= 0)
    | (clean["BS"] <= 0)
    | (clean["SystolicBP"] <= clean["DiastolicBP"])
    | (clean["DiastolicBP"] <= 0)
)

invalid = clean.loc[invalid_mask].copy()

invalid.to_csv(
    EVALUATION / "excluded_suspicious_records.csv",
    index=False,
)

clean = clean.loc[~invalid_mask].copy()

print("\n===== MEASUREMENT QUALITY CHECK =====\n")
print("Suspicious Records Removed:", len(invalid))
print("Remaining Records:", len(clean))

# Preserve unusual ages for transparent review.

flagged_ages = clean.loc[
    (clean["Age"] < 15) | (clean["Age"] > 50)
]

flagged_ages.to_csv(
    EVALUATION / "flagged_age_records.csv",
    index=False,
)

print("Age Records Flagged:", len(flagged_ages))

# STEP 4: Convert temperature from Fahrenheit to Celsius.

clean["BodyTemp"] = (
    (clean["BodyTemp"] - 32) * 5 / 9
).round(6)

clean = clean.rename(columns={
    "Age": "age",
    "SystolicBP": "systolic_bp",
    "DiastolicBP": "diastolic_bp",
    "BS": "blood_sugar",
    "BodyTemp": "body_temperature",
    "HeartRate": "heart_rate",
    "RiskLevel": "risk_label",
})

clean["risk_class"] = clean["risk_label"].map(label_map)

model_features = [
    "age",
    "systolic_bp",
    "diastolic_bp",
    "blood_sugar",
    "body_temperature",
    "heart_rate",
]

clean = clean.reset_index(drop=True)

# STEP 5: Final integrity validation.

assert not clean.isna().any().any()
assert not clean.duplicated().any()
assert not clean.duplicated(subset=model_features).any()
assert set(clean["risk_class"].unique()) == {0, 1, 2}

assert len(clean) == (
    original_count
    - duplicates_removed
    - len(conflicting)
    - len(invalid)
)

assert hashlib.sha256(
    source.read_bytes()
).hexdigest() == source_hash

output = PROCESSED / "maternal_cleaned.csv"

clean.to_csv(output, index=False)

distribution = clean["risk_label"].value_counts()

print("\n===== CLEANED DATASET =====\n")
print("Final Records:", len(clean))
print("Final Columns:", clean.columns.tolist())
print("Missing Values:", clean.isna().sum().sum())
print("Duplicate Rows:", clean.duplicated().sum())

print("\n===== CLEANED CLASS DISTRIBUTION =====\n")
print(distribution)

print("\n===== CLEANED FEATURE STATISTICS =====\n")
print(
    clean[model_features]
    .describe()
    .round(2)
    .to_string()
)

# STEP 6: Save EDA visualizations.

sns.set_theme(style="whitegrid")

order = ["low risk", "mid risk", "high risk"]

colors = ["#15803D", "#EA580C", "#DC2626"]

# Graph 1: Original vs cleaned class distribution.

comparison = pd.DataFrame({
    "Original": original_distribution.reindex(order),
    "Cleaned": distribution.reindex(order),
})

ax = comparison.plot(
    kind="bar",
    figsize=(9, 5),
    color=["#94A3B8", "#15803D"],
    rot=0,
)

ax.set_title("Maternal Risk Class Distribution")
ax.set_xlabel("Risk Class")
ax.set_ylabel("Number of Records")

for container in ax.containers:
    ax.bar_label(container)

plt.tight_layout()
plt.savefig(
    EVALUATION / "class_distribution.png",
    dpi=200,
)
plt.close()

# Graph 2: Correlation matrix.

plt.figure(figsize=(10, 8))

sns.heatmap(
    clean[model_features].corr(),
    annot=True,
    fmt=".2f",
    cmap="RdYlGn",
    center=0,
    vmin=-1,
    vmax=1,
    square=True,
)

plt.title("Maternal Feature Correlation Matrix")
plt.tight_layout()

plt.savefig(
    EVALUATION / "correlation_matrix.png",
    dpi=200,
)
plt.close()

# Graph 3: Numerical feature distributions.

fig, axes = plt.subplots(2, 3, figsize=(15, 9))

for feature, ax in zip(model_features, axes.flat):

    sns.histplot(
        data=clean,
        x=feature,
        bins=20,
        color="#15803D",
        ax=ax,
    )

    ax.set_title(feature.replace("_", " ").title())

fig.suptitle("Maternal Health Feature Distributions")

plt.tight_layout()

plt.savefig(
    EVALUATION / "feature_distributions.png",
    dpi=200,
)
plt.close()

# Graph 4: Feature distributions by risk class.

fig, axes = plt.subplots(2, 3, figsize=(15, 9))

for feature, ax in zip(model_features, axes.flat):

    sns.boxplot(
        data=clean,
        x="risk_label",
        y=feature,
        hue="risk_label",
        order=order,
        hue_order=order,
        palette=colors,
        legend=False,
        ax=ax,
    )

    ax.set_title(feature.replace("_", " ").title())
    ax.set_xlabel("")

fig.suptitle("Maternal Features by Risk Class")

plt.tight_layout()

plt.savefig(
    EVALUATION / "risk_class_boxplots.png",
    dpi=200,
)
plt.close()

# STEP 7: Save preprocessing metadata.

metadata = {
    "dataset": "UCI Maternal Health Risk",
    "source_url": (
        "https://archive.ics.uci.edu/dataset/863/"
        "maternal+health+risk"
    ),
    "source_sha256": source_hash,
    "original_records": original_count,
    "duplicates_removed": duplicates_removed,
    "conflicting_groups": conflict_groups,
    "conflicting_records_removed": len(conflicting),
    "suspicious_records_removed": len(invalid),
    "age_records_flagged": len(flagged_ages),
    "cleaned_records": len(clean),
    "features": model_features,
    "label_mapping": label_map,
    "class_distribution": {
        key: int(value)
        for key, value in distribution.items()
    },
    "units": {
        "age": "years",
        "systolic_bp": "mmHg",
        "diastolic_bp": "mmHg",
        "blood_sugar": "mmol/L",
        "body_temperature": "Celsius",
        "heart_rate": "bpm",
    },
    "clinical_validation": False,
    "intended_use": "Research prototype only",
}

with open(
    EVALUATION / "preprocessing_metadata.json",
    "w",
    encoding="utf-8",
) as file:
    json.dump(metadata, file, indent=4)

print("\n===== FINAL PREPROCESSING SUMMARY =====\n")

print("Original Records:", original_count)
print("Duplicates Removed:", duplicates_removed)
print("Conflicting Records Removed:", len(conflicting))
print("Suspicious Records Removed:", len(invalid))
print("Final Cleaned Records:", len(clean))
print("Original Dataset Preserved: True")
print("Cleaned Dataset:", output)
print("EDA Directory:", EVALUATION)
print("EDA Graphs Created: 4")

print("\nALL MATERNAL PREPROCESSING CHECKS PASSED")

