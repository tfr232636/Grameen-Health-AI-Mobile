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

DATASET = ROOT / "processed" / "maternal_cleaned.csv"
MODELS = ROOT / "models"
EVALUATION = ROOT / "evaluation" / "maternal"

MODELS.mkdir(parents=True, exist_ok=True)
EVALUATION.mkdir(parents=True, exist_ok=True)

SEED = 42

FEATURES = [
    "age",
    "systolic_bp",
    "diastolic_bp",
    "blood_sugar",
    "body_temperature",
    "heart_rate",
]

LABELS = [0, 1, 2]

CLASS_NAMES = [
    "Low Risk",
    "Mid Risk",
    "High Risk",
]

df = pd.read_csv(DATASET)

X = df[FEATURES].copy()
y = df["risk_class"].astype(int)

assert not X.isna().any().any()
assert np.isfinite(X.to_numpy()).all()
assert not X.duplicated().any()
assert set(y.unique()) == set(LABELS)

print("\n===== MATERNAL TRAINING DATASET =====\n")
print("Total Records:", len(df))
print("Features:", FEATURES)
print("Target Distribution:")
print(y.value_counts().sort_index())

# STEP 1: Create independent test set.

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

print("\nTraining Class Distribution:")
print(y_train.value_counts().sort_index())

print("\nTesting Class Distribution:")
print(y_test.value_counts().sort_index())

# Save reproducible split indices.

split_info = {
    "random_state": SEED,
    "training_indices": X_train.index.tolist(),
    "testing_indices": X_test.index.tolist(),
}

(EVALUATION / "dataset_split.json").write_text(
    json.dumps(split_info, indent=4),
    encoding="utf-8",
)

# STEP 2: Define candidate models.

models = {
    "Dummy Classifier": DummyClassifier(
        strategy="most_frequent",
    ),

    "Logistic Regression": Pipeline([
        ("scaler", StandardScaler()),
        ("classifier", LogisticRegression(
            max_iter=2000,
            class_weight="balanced",
            random_state=SEED,
        )),
    ]),

    "Decision Tree": DecisionTreeClassifier(
        max_depth=6,
        min_samples_leaf=3,
        class_weight="balanced",
        random_state=SEED,
    ),

    "Random Forest": RandomForestClassifier(
        n_estimators=300,
        max_depth=10,
        min_samples_leaf=2,
        class_weight="balanced",
        random_state=SEED,
        n_jobs=1,
    ),

    "Gradient Boosting": GradientBoostingClassifier(
        n_estimators=150,
        learning_rate=0.05,
        max_depth=3,
        min_samples_leaf=3,
        random_state=SEED,
    ),
}

# STEP 3: Cross-validation on training data only.

cv = StratifiedKFold(
    n_splits=5,
    shuffle=True,
    random_state=SEED,
)

high_risk_recall = make_scorer(
    recall_score,
    labels=[2],
    average="macro",
    zero_division=0,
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
    "high_risk_recall": high_risk_recall,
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
        f"High-risk Recall: "
        f"{row['high_risk_recall']:.4f}"
    )

comparison = pd.DataFrame(results)

comparison = comparison.sort_values(
    by=["f1_macro", "high_risk_recall"],
    ascending=False,
).reset_index(drop=True)

comparison.to_csv(
    EVALUATION / "model_cv_comparison.csv",
    index=False,
)

display_columns = [
    "model",
    "accuracy",
    "balanced_accuracy",
    "precision_macro",
    "recall_macro",
    "f1_macro",
    "f1_macro_std",
    "high_risk_recall",
]

print("\n===== MODEL COMPARISON =====\n")

print(
    comparison[display_columns]
    .round(4)
    .to_string(index=False)
)

# STEP 4: Select best non-baseline candidate.
# Selection is based exclusively on CV results.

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
print("Selection Metric: Cross-validation Macro F1")
print("Selected CV Macro F1:", round(best_cv_f1, 4))
print("Baseline CV Macro F1:", round(baseline_f1, 4))
print("Beats Baseline:", best_cv_f1 > baseline_f1)

if best_cv_f1 <= baseline_f1:
    raise RuntimeError(
        "No candidate outperformed the baseline."
    )

best_model = clone(models[best_name])
best_model.fit(X_train, y_train)

# STEP 5: Final held-out test evaluation.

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
    "high_risk_recall": float(
        report["High Risk"]["recall"]
    ),
}

print("\n===== FINAL HELD-OUT TEST METRICS =====\n")

for metric, value in metrics.items():
    print(f"{metric}: {value:.4f} ({value:.2%})")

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

print(
    "High-risk Records Predicted as Low Risk:",
    int(matrix[2, 0]),
)

print(
    "High-risk Records Predicted as Mid Risk:",
    int(matrix[2, 1]),
)

# STEP 6: Save evaluation results.

evaluation = {
    "selected_model": best_name,
    "training_records": len(X_train),
    "testing_records": len(X_test),
    "selection_metric": "cv_macro_f1",
    "test_metrics": metrics,
    "classification_report": report,
    "confusion_matrix": matrix.tolist(),
    "high_risk_predicted_low": int(matrix[2, 0]),
    "high_risk_predicted_mid": int(matrix[2, 1]),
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

# STEP 7: Generate evaluation graphs.

sns.set_theme(style="whitegrid")

plt.figure(figsize=(8, 6))

sns.heatmap(
    matrix,
    annot=True,
    fmt="d",
    cmap="Greens",
    xticklabels=CLASS_NAMES,
    yticklabels=CLASS_NAMES,
)

plt.xlabel("Predicted Risk")
plt.ylabel("Actual Risk")
plt.title(f"Maternal Risk: {best_name}")

plt.tight_layout()
plt.savefig(
    EVALUATION / "confusion_matrix.png",
    dpi=200,
)
plt.close()

plot_data = comparison.set_index("model")[
    ["accuracy", "f1_macro", "high_risk_recall"]
]

ax = plot_data.plot(
    kind="bar",
    figsize=(12, 6),
    color=["#15803D", "#64748B", "#EA580C"],
    rot=20,
)

ax.set_ylim(0, 1.1)
ax.set_ylabel("Cross-validation Score")
ax.set_title("Maternal ML Algorithm Comparison")

plt.tight_layout()
plt.savefig(
    EVALUATION / "model_comparison.png",
    dpi=200,
)
plt.close()

# STEP 8: Save experimental model artifact.

metadata = {
    "model_version": "maternal-v1",
    "algorithm": best_name,
    "created_at": datetime.now(timezone.utc).isoformat(),
    "sklearn_version": sklearn.__version__,
    "dataset_sha256": hashlib.sha256(
        DATASET.read_bytes()
    ).hexdigest(),
    "features": FEATURES,
    "class_mapping": {
        "0": "Low Risk",
        "1": "Mid Risk",
        "2": "High Risk",
    },
    "units": {
        "age": "years",
        "systolic_bp": "mmHg",
        "diastolic_bp": "mmHg",
        "blood_sugar": "mmol/L",
        "body_temperature": "Celsius",
        "heart_rate": "bpm",
    },
    "training_feature_ranges": {
        feature: {
            "min": float(X_train[feature].min()),
            "max": float(X_train[feature].max()),
        }
        for feature in FEATURES
    },
    "test_metrics": metrics,
    "clinical_validation": False,
    "deployment_mode": "shadow_only",
    "emergency_override_required": True,
}

model_path = MODELS / "maternal_risk_v1.joblib"

joblib.dump(
    {
        "model": best_model,
        "metadata": metadata,
    },
    model_path,
)

(MODELS / "maternal_risk_v1_metadata.json").write_text(
    json.dumps(metadata, indent=4),
    encoding="utf-8",
)

# STEP 9: Verify locally saved model.

loaded = joblib.load(model_path)

reloaded_predictions = loaded["model"].predict(X_test)

assert np.array_equal(
    predictions,
    reloaded_predictions,
)

assert list(loaded["model"].classes_) == LABELS
assert int(matrix.sum()) == len(X_test)

print("\n===== MODEL ARTIFACT VERIFICATION =====\n")

print("Model Saved:", model_path)
print("Model Reloaded: True")
print("Prediction Integrity: PASS")
print("Train-Test Exact Overlap: 0")
print("Clinical Validation: False")
print("Deployment Mode: Shadow Only")

print("\n===== FINAL MATERNAL TRAINING SUMMARY =====\n")

print("Selected Algorithm:", best_name)
print("Training Records:", len(X_train))
print("Testing Records:", len(X_test))
print("Test Accuracy:", f"{metrics['accuracy']:.2%}")
print("Test Macro F1:", f"{metrics['f1_macro']:.2%}")
print("High-risk Recall:", f"{metrics['high_risk_recall']:.2%}")
print("High-risk Predicted Low:", int(matrix[2, 0]))
print("Evaluation Graphs Created: 2")
print("MODEL TRAINING AND EVALUATION COMPLETED")

