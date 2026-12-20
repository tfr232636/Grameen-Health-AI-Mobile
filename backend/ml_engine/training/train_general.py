import json
import hashlib
from pathlib import Path
from datetime import datetime, timezone

import numpy as np
import pandas as pd
import joblib
import sklearn

import matplotlib
matplotlib.use("Agg")

import matplotlib.pyplot as plt
import seaborn as sns

from sklearn.base import clone
from sklearn.model_selection import (
    train_test_split,
    StratifiedKFold,
    cross_validate,
)
from sklearn.pipeline import Pipeline
from sklearn.impute import SimpleImputer
from sklearn.preprocessing import StandardScaler
from sklearn.dummy import DummyClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.tree import DecisionTreeClassifier
from sklearn.ensemble import (
    RandomForestClassifier,
    GradientBoostingClassifier,
)
from sklearn.metrics import (
    accuracy_score,
    balanced_accuracy_score,
    precision_score,
    recall_score,
    f1_score,
    classification_report,
    confusion_matrix,
    make_scorer,
)

ROOT = Path(__file__).resolve().parents[1]

DATASET = ROOT / "processed" / "general_cleaned.csv"
MODELS = ROOT / "models"
EVALUATION = ROOT / "evaluation" / "general"

MODELS.mkdir(parents=True, exist_ok=True)
EVALUATION.mkdir(parents=True, exist_ok=True)

SEED = 42

FEATURES = [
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

LABELS = [0, 1, 2, 3]

CLASS_NAMES = [
    "Low Risk",
    "Moderate Risk",
    "High Risk",
    "Emergency",
]

# STEP 1: Load and validate dataset.

df = pd.read_csv(DATASET)

X = df[FEATURES].copy()
y = df["risk_class"].astype(int)

assert len(df) == 20000
assert not X.duplicated().any()
assert set(y.unique()) == set(LABELS)

assert not X.drop(
    columns=["temperature"]
).isna().any().any()

assert not np.isinf(X.to_numpy()).any()

assert not {
    "risk_score",
    "emergency_override",
    "risk_label",
    "risk_class",
}.intersection(X.columns)

print("\n===== GENERAL TRAINING DATASET =====\n")

print("Total Records:", len(df))
print("Input Features:", len(FEATURES))
print("Dataset Type: Synthetic Rule-Labelled")
print("Missing Temperature:", X["temperature"].isna().sum())
print("Target Leakage Check: PASS")

# STEP 2: Independent test split.

X_train, X_test, y_train, y_test = train_test_split(
    X,
    y,
    test_size=0.20,
    random_state=SEED,
    stratify=y,
)

assert set(X_train.index).isdisjoint(X_test.index)

overlap = X_train.merge(
    X_test,
    on=FEATURES,
    how="inner",
)

assert overlap.empty

print("\n===== DATASET SPLIT =====\n")

print("Training Records:", len(X_train))
print("Testing Records:", len(X_test))
print("Exact Feature Overlap:", len(overlap))

print("\nTraining Distribution:")
print(y_train.value_counts().sort_index())

print("\nTesting Distribution:")
print(y_test.value_counts().sort_index())

(EVALUATION / "dataset_split.json").write_text(
    json.dumps({
        "random_state": SEED,
        "training_indices": X_train.index.tolist(),
        "testing_indices": X_test.index.tolist(),
    }, indent=4),
    encoding="utf-8",
)

# STEP 3: Candidate model pipelines.
# Imputation is fitted inside each training fold.

def build_pipeline(classifier, scale=False):

    steps = [
        ("imputer", SimpleImputer(
            strategy="median",
            add_indicator=True,
        )),
    ]

    if scale:
        steps.append(
            ("scaler", StandardScaler())
        )

    steps.append(("classifier", classifier))

    return Pipeline(steps)


models = {
    "Dummy Classifier": build_pipeline(
        DummyClassifier(
            strategy="most_frequent",
        )
    ),

    "Logistic Regression": build_pipeline(
        LogisticRegression(
            max_iter=2000,
            class_weight="balanced",
            random_state=SEED,
        ),
        scale=True,
    ),

    "Decision Tree": build_pipeline(
        DecisionTreeClassifier(
            max_depth=12,
            min_samples_leaf=5,
            class_weight="balanced",
            random_state=SEED,
        )
    ),

    "Random Forest": build_pipeline(
        RandomForestClassifier(
            n_estimators=150,
            max_depth=18,
            min_samples_leaf=2,
            class_weight="balanced",
            random_state=SEED,
            n_jobs=-1,
        )
    ),

    "Gradient Boosting": build_pipeline(
        GradientBoostingClassifier(
            n_estimators=100,
            learning_rate=0.1,
            max_depth=4,
            random_state=SEED,
        )
    ),
}

# STEP 4: Cross-validation.

cv = StratifiedKFold(
    n_splits=5,
    shuffle=True,
    random_state=SEED,
)

scoring = {
    "accuracy": "accuracy",
    "balanced_accuracy": "balanced_accuracy",

    "precision_macro": make_scorer(
        precision_score,
        average="macro",
        zero_division=0,
    ),

    "recall_macro": make_scorer(
        recall_score,
        average="macro",
        zero_division=0,
    ),

    "f1_macro": make_scorer(
        f1_score,
        average="macro",
        zero_division=0,
    ),

    "emergency_recall": make_scorer(
        recall_score,
        labels=[3],
        average="macro",
        zero_division=0,
    ),
}

results = []

print("\n===== 5-FOLD CROSS-VALIDATION =====\n")

for name, model in models.items():

    print(f"Evaluating: {name}", flush=True)

    scores = cross_validate(
        model,
        X_train,
        y_train,
        cv=cv,
        scoring=scoring,
        n_jobs=1,
        error_score="raise",
    )

    row = {"model": name}

    for metric in scoring:

        values = scores[f"test_{metric}"]

        row[metric] = float(np.mean(values))
        row[f"{metric}_std"] = float(np.std(values))

    results.append(row)

    print(
        f"Accuracy: {row['accuracy']:.4f} | "
        f"Macro F1: {row['f1_macro']:.4f} | "
        f"Emergency Recall: "
        f"{row['emergency_recall']:.4f}",
        flush=True,
    )

comparison = pd.DataFrame(results)

comparison = comparison.sort_values(
    by=["f1_macro", "emergency_recall"],
    ascending=False,
).reset_index(drop=True)

comparison.to_csv(
    EVALUATION / "model_cv_comparison.csv",
    index=False,
)

print("\n===== MODEL COMPARISON =====\n")

print(
    comparison[
        [
            "model",
            "accuracy",
            "balanced_accuracy",
            "precision_macro",
            "recall_macro",
            "f1_macro",
            "emergency_recall",
        ]
    ].round(4).to_string(index=False)
)

# STEP 5: Select using CV only.

candidates = comparison[
    comparison["model"] != "Dummy Classifier"
]

best_name = str(candidates.iloc[0]["model"])

baseline_f1 = float(
    comparison.loc[
        comparison["model"] == "Dummy Classifier",
        "f1_macro",
    ].iloc[0]
)

best_cv_f1 = float(candidates.iloc[0]["f1_macro"])

print("\n===== MODEL SELECTION =====\n")

print("Selected Model:", best_name)
print("Selection Metric: CV Macro F1")
print("Selected CV Macro F1:", round(best_cv_f1, 4))
print("Baseline CV Macro F1:", round(baseline_f1, 4))
print("Beats Baseline:", best_cv_f1 > baseline_f1)

if best_cv_f1 <= baseline_f1:
    raise RuntimeError("Model did not beat baseline")

best_model = clone(models[best_name])

best_model.fit(X_train, y_train)

# STEP 6: Held-out evaluation.

predictions = best_model.predict(X_test)

matrix = confusion_matrix(
    y_test,
    predictions,
    labels=LABELS,
)

report = classification_report(
    y_test,
    predictions,
    labels=LABELS,
    target_names=CLASS_NAMES,
    zero_division=0,
    output_dict=True,
)

metrics = {
    "accuracy": float(
        accuracy_score(y_test, predictions)
    ),

    "balanced_accuracy": float(
        balanced_accuracy_score(y_test, predictions)
    ),

    "precision_macro": float(
        precision_score(
            y_test,
            predictions,
            average="macro",
            zero_division=0,
        )
    ),

    "recall_macro": float(
        recall_score(
            y_test,
            predictions,
            average="macro",
            zero_division=0,
        )
    ),

    "f1_macro": float(
        f1_score(
            y_test,
            predictions,
            average="macro",
            zero_division=0,
        )
    ),

    "emergency_recall": float(
        report["Emergency"]["recall"]
    ),

    "high_risk_recall": float(
        report["High Risk"]["recall"]
    ),
}

print("\n===== FINAL HELD-OUT TEST METRICS =====\n")

for name, value in metrics.items():
    print(f"{name}: {value:.4f} ({value:.2%})")

print("\n===== CLASSIFICATION REPORT =====\n")

print(classification_report(
    y_test,
    predictions,
    labels=LABELS,
    target_names=CLASS_NAMES,
    zero_division=0,
))

print("\n===== CONFUSION MATRIX =====\n")

print(matrix)

# STEP 7: Emergency-specific evaluation.

override_mask = (
    (X_test["chest_pain"] == 1)
    & (X_test["breathing_problem"] == 1)
).to_numpy()

assert (y_test.to_numpy()[override_mask] == 3).all()

override_count = int(override_mask.sum())

override_correct = int(
    (predictions[override_mask] == 3).sum()
)

override_missed = override_count - override_correct

emergency_missed = int(matrix[3, :3].sum())

print("\n===== EMERGENCY CLASSIFICATION ANALYSIS =====\n")

print("Actual Emergency Records:", int(matrix[3].sum()))
print("Correct Emergency Predictions:", int(matrix[3, 3]))
print("Emergency Predicted Low:", int(matrix[3, 0]))
print("Emergency Predicted Moderate:", int(matrix[3, 1]))
print("Emergency Predicted High:", int(matrix[3, 2]))
print("Total Emergency Misclassifications:", emergency_missed)

print("Override Test Records:", override_count)
print("Override Correct Predictions:", override_correct)
print("Override Missed Predictions:", override_missed)

# Missing-temperature subgroup evaluation.

missing_mask = X_test["temperature"].isna().to_numpy()

missing_accuracy = float(
    accuracy_score(
        y_test.to_numpy()[missing_mask],
        predictions[missing_mask],
    )
)

print("\n===== MISSING TEMPERATURE EVALUATION =====\n")

print("Missing Temperature Test Records:", int(missing_mask.sum()))
print("Missing Temperature Accuracy:", f"{missing_accuracy:.2%}")

# STEP 8: Save evaluation files.

evaluation = {
    "selected_model": best_name,
    "dataset_type": "synthetic_rule_labelled",
    "training_records": len(X_train),
    "testing_records": len(X_test),
    "selection_metric": "cv_macro_f1",
    "test_metrics": metrics,
    "classification_report": report,
    "confusion_matrix": matrix.tolist(),
    "emergency_misclassifications": emergency_missed,
    "emergency_predicted_low": int(matrix[3, 0]),
    "override_test_records": override_count,
    "override_correct": override_correct,
    "override_missed": override_missed,
    "missing_temperature_accuracy": missing_accuracy,
    "clinical_validation": False,
}

(EVALUATION / "final_test_metrics.json").write_text(
    json.dumps(evaluation, indent=4),
    encoding="utf-8",
)

test_results = X_test.copy()

test_results["actual_class"] = y_test
test_results["predicted_class"] = predictions

test_results.to_csv(
    EVALUATION / "test_predictions.csv",
    index=False,
)

# STEP 9: Evaluation visualizations.

sns.set_theme(style="whitegrid")

plt.figure(figsize=(9, 7))

sns.heatmap(
    matrix,
    annot=True,
    fmt="d",
    cmap="Greens",
    xticklabels=CLASS_NAMES,
    yticklabels=CLASS_NAMES,
)

plt.xlabel("Predicted Rule Label")
plt.ylabel("Actual Rule Label")
plt.title(f"General Triage: {best_name}")

plt.tight_layout()

plt.savefig(
    EVALUATION / "confusion_matrix.png",
    dpi=200,
)

plt.close()

ax = comparison.set_index("model")[
    ["accuracy", "f1_macro", "emergency_recall"]
].plot(
    kind="bar",
    figsize=(12, 6),
    color=["#15803D", "#64748B", "#DC2626"],
    rot=20,
)

ax.set_ylim(0, 1.1)
ax.set_ylabel("Cross-validation Score")
ax.set_title("General Synthetic ML Algorithm Comparison")

plt.tight_layout()

plt.savefig(
    EVALUATION / "model_comparison.png",
    dpi=200,
)

plt.close()

# STEP 10: Save experimental model.

agent_path = (
    ROOT.parent
    / "ai_agents"
    / "general_triage_agent.py"
)

dataset_metadata = json.loads(
    (EVALUATION / "dataset_metadata.json").read_text(
        encoding="utf-8"
    )
)

dataset_hash = hashlib.sha256(
    DATASET.read_bytes()
).hexdigest()

agent_hash = hashlib.sha256(
    agent_path.read_bytes()
).hexdigest()

assert dataset_hash == dataset_metadata[
    "processed_dataset_sha256"
]

assert agent_hash == dataset_metadata[
    "rule_engine_sha256"
]

metadata = {
    "model_version": "general-v1",
    "algorithm": best_name,
    "created_at": datetime.now(timezone.utc).isoformat(),
    "sklearn_version": sklearn.__version__,
    "dataset_type": "synthetic_rule_labelled",
    "dataset_sha256": dataset_hash,
    "rule_engine_sha256": agent_hash,
    "features": FEATURES,
    "class_mapping": {
        str(i): name
        for i, name in enumerate(CLASS_NAMES)
    },
    "temperature_unit": "Fahrenheit",
    "missing_temperature_supported": True,
    "training_feature_ranges": {
        feature: {
            "min": float(X_train[feature].min()),
            "max": float(X_train[feature].max()),
        }
        for feature in FEATURES
    },
    "test_metrics": metrics,
    "real_patient_data": False,
    "clinical_validation": False,
    "deployment_mode": "shadow_only",
    "emergency_override_required": True,
}

model_path = MODELS / "general_risk_v1.joblib"

joblib.dump({
    "model": best_model,
    "metadata": metadata,
}, model_path)

(MODELS / "general_risk_v1_metadata.json").write_text(
    json.dumps(metadata, indent=4),
    encoding="utf-8",
)

# STEP 11: Model artifact verification.

loaded = joblib.load(model_path)

assert np.array_equal(
    predictions,
    loaded["model"].predict(X_test),
)

assert list(loaded["model"].classes_) == LABELS
assert int(matrix.sum()) == len(X_test)

print("\n===== MODEL ARTIFACT VERIFICATION =====\n")

print("Model Saved:", model_path)
print("Model Reloaded: True")
print("Prediction Integrity: PASS")
print("Dataset Provenance: PASS")
print("Rule Engine Provenance: PASS")
print("Train-Test Exact Overlap: 0")

print("\n===== FINAL GENERAL TRAINING SUMMARY =====\n")

print("Selected Algorithm:", best_name)
print("Training Records:", len(X_train))
print("Testing Records:", len(X_test))
print("Test Accuracy:", f"{metrics['accuracy']:.2%}")
print("Test Macro F1:", f"{metrics['f1_macro']:.2%}")
print("Emergency Recall:", f"{metrics['emergency_recall']:.2%}")
print("Emergency Predicted Low:", int(matrix[3, 0]))
print("Emergency Override Missed:", override_missed)
print("Evaluation Graphs Created: 2")
print("Clinical Validation: False")
print("Deployment Mode: Shadow Only")
print("GENERAL MODEL TRAINING AND EVALUATION COMPLETED")

