import json
import hashlib
from pathlib import Path

import numpy as np
import pandas as pd
import joblib
import sklearn

import matplotlib
matplotlib.use("Agg")

import matplotlib.pyplot as plt

from sklearn.inspection import permutation_importance
from sklearn.metrics import f1_score, make_scorer
from sklearn.pipeline import Pipeline

ROOT = Path(__file__).resolve().parents[1]

MODELS = ROOT / "models"
PROCESSED = ROOT / "processed"
EVALUATION = ROOT / "evaluation"

COMBINED = EVALUATION / "combined"

COMBINED.mkdir(parents=True, exist_ok=True)

SEED = 42

scorer = make_scorer(
    f1_score,
    average="macro",
    zero_division=0,
)

configurations = [
    {
        "name": "Maternal",
        "key": "maternal",
        "model_file": "maternal_risk_v1.joblib",
        "dataset_file": "maternal_cleaned.csv",
        "dataset_type": "public_research",
    },
    {
        "name": "General",
        "key": "general",
        "model_file": "general_risk_v1.joblib",
        "dataset_file": "general_cleaned.csv",
        "dataset_type": "synthetic_rule_labelled",
    },
]

combined_results = []

for config in configurations:

    name = config["name"]
    key = config["key"]

    output_dir = EVALUATION / key

    print(f"\n===== {name.upper()} MODEL EXPLAINABILITY =====\n")

    model_path = MODELS / config["model_file"]
    dataset_path = PROCESSED / config["dataset_file"]

    # Only load locally generated trusted model files.

    artifact = joblib.load(model_path)

    model = artifact["model"]
    metadata = artifact["metadata"]

    assert metadata["sklearn_version"] == sklearn.__version__

    dataset_hash = hashlib.sha256(
        dataset_path.read_bytes()
    ).hexdigest()

    assert dataset_hash == metadata["dataset_sha256"]

    features = metadata["features"]

    df = pd.read_csv(dataset_path)

    split = json.loads(
        (output_dir / "dataset_split.json").read_text(
            encoding="utf-8"
        )
    )

    train_indices = split["training_indices"]
    test_indices = split["testing_indices"]

    assert set(train_indices).isdisjoint(test_indices)

    X_test = df.loc[test_indices, features].copy()

    y_test = df.loc[
        test_indices,
        "risk_class",
    ].astype(int)

    predictions = model.predict(X_test)

    baseline_f1 = float(
        f1_score(
            y_test,
            predictions,
            average="macro",
            zero_division=0,
        )
    )

    saved_metrics = json.loads(
        (output_dir / "final_test_metrics.json").read_text(
            encoding="utf-8"
        )
    )

    assert np.isclose(
        baseline_f1,
        saved_metrics["test_metrics"]["f1_macro"],
    )

    print("Algorithm:", metadata["algorithm"])
    print("Dataset Type:", config["dataset_type"])
    print("Test Records:", len(X_test))
    print("Dataset Integrity: PASS")
    print("Saved Metric Reproduction: PASS")
    print("Baseline Macro F1:", round(baseline_f1, 4))

    # STEP 1: Built-in feature importance.

    if isinstance(model, Pipeline):

        classifier = model.named_steps["classifier"]

        transformed_features = list(
            model[:-1].get_feature_names_out(features)
        )

    else:

        classifier = model
        transformed_features = features

    if hasattr(classifier, "feature_importances_"):

        values = classifier.feature_importances_

        assert len(values) == len(transformed_features)

        builtin = pd.DataFrame({
            "feature": transformed_features,
            "importance": values,
        }).sort_values(
            "importance",
            ascending=False,
        )

        builtin.to_csv(
            output_dir / "builtin_feature_importance.csv",
            index=False,
        )

        print("\n===== BUILT-IN FEATURE IMPORTANCE =====\n")

        print(
            builtin.round(6).to_string(index=False)
        )

        plot_df = builtin.sort_values("importance")

        plt.figure(figsize=(10, 7))

        plt.barh(
            plot_df["feature"],
            plot_df["importance"],
            color="#15803D",
        )

        plt.xlabel("Impurity-based Importance")
        plt.title(f"{name} Model: Built-in Feature Importance")
        plt.tight_layout()

        plt.savefig(
            output_dir / "builtin_feature_importance.png",
            dpi=200,
        )

        plt.close()

    # STEP 2: Permutation importance.
    # Held-out data is used for interpretation only.
    # No model fitting or selection occurs here.

    print("\nCalculating permutation importance...", flush=True)

    importance = permutation_importance(
        model,
        X_test,
        y_test,
        scoring=scorer,
        n_repeats=10,
        random_state=SEED,
        n_jobs=1,
    )

    permutation = pd.DataFrame({
        "feature": features,
        "importance_mean": importance.importances_mean,
        "importance_std": importance.importances_std,
    }).sort_values(
        "importance_mean",
        ascending=False,
    )

    permutation.to_csv(
        output_dir / "permutation_importance.csv",
        index=False,
    )

    print("\n===== PERMUTATION IMPORTANCE =====\n")

    print(
        permutation.round(6).to_string(index=False)
    )

    plot_df = permutation.sort_values(
        "importance_mean"
    )

    plt.figure(figsize=(10, 7))

    plt.barh(
        plot_df["feature"],
        plot_df["importance_mean"],
        xerr=plot_df["importance_std"],
        color="#15803D",
        capsize=3,
    )

    plt.axvline(
        0,
        color="#64748B",
        linewidth=1,
    )

    plt.xlabel("Decrease in Macro F1 After Permutation")
    plt.title(f"{name} Model: Permutation Importance")
    plt.tight_layout()

    plt.savefig(
        output_dir / "permutation_importance.png",
        dpi=200,
    )

    plt.close()

    # STEP 3: Save explainability metadata.

    top_features = permutation.head(5)[
        "feature"
    ].tolist()

    explanation = {
        "model_version": metadata["model_version"],
        "algorithm": metadata["algorithm"],
        "dataset_type": config["dataset_type"],
        "method": "permutation_importance",
        "scoring": "macro_f1",
        "repeats": 10,
        "test_records": len(X_test),
        "top_five_features": top_features,
        "feature_importance": permutation.to_dict(
            orient="records"
        ),
        "global_explanation_only": True,
        "causal_interpretation": False,
        "clinical_validation": False,
    }

    (output_dir / "explainability_summary.json").write_text(
        json.dumps(explanation, indent=4),
        encoding="utf-8",
    )

    print("\nTop Five Features:", top_features)

    print(f"{name.upper()} EXPLAINABILITY COMPLETE")

    combined_results.append({
        "model": name,
        "algorithm": metadata["algorithm"],
        "dataset_type": config["dataset_type"],
        "training_records": len(train_indices),
        "testing_records": len(test_indices),
        "input_features": len(features),
        **saved_metrics["test_metrics"],
        "clinical_validation": False,
        "deployment_mode": "shadow_only",
    })

# STEP 4: Combined model evaluation report.

summary = pd.DataFrame(combined_results)

summary.to_csv(
    COMBINED / "combined_model_evaluation.csv",
    index=False,
)

(COMBINED / "combined_model_evaluation.json").write_text(
    json.dumps(combined_results, indent=4),
    encoding="utf-8",
)

print("\n===== COMBINED MODEL EVALUATION =====\n")

print(
    summary[
        [
            "model",
            "algorithm",
            "dataset_type",
            "accuracy",
            "f1_macro",
            "balanced_accuracy",
        ]
    ].round(4).to_string(index=False)
)

print("\n===== FINAL EXPLAINABILITY SUMMARY =====\n")

print("Models Evaluated:", len(combined_results))
print("Maternal Feature Importance: COMPLETE")
print("General Feature Importance: COMPLETE")
print("Combined Evaluation Report: COMPLETE")
print("Explainability Graphs Created: 4")
print("Models Retrained: False")
print("Clinical Validation: False")
print("ALL ML EXPLAINABILITY CHECKS PASSED")

