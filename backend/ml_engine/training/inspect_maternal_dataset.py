from pathlib import Path
import pandas as pd

root = Path(__file__).resolve().parents[1]
dataset_dir = root / "datasets" / "maternal_uci"

files = list(dataset_dir.rglob("*.csv"))

if len(files) != 1:
    raise RuntimeError(
        f"Expected one CSV dataset, found: {files}"
    )

path = files[0]

df = pd.read_csv(path)
df.columns = df.columns.str.strip()

expected_columns = [
    "Age",
    "SystolicBP",
    "DiastolicBP",
    "BS",
    "BodyTemp",
    "HeartRate",
    "RiskLevel",
]

print("\n===== MATERNAL DATASET INFORMATION =====\n")

print("Dataset:", path.name)
print("Total Records:", len(df))
print("Total Columns:", len(df.columns))
print("Columns:", df.columns.tolist())

if set(df.columns) != set(expected_columns):
    raise ValueError("Unexpected dataset columns")

print("\n===== FIRST 5 RECORDS =====\n")
print(df.head().to_string(index=False))

print("\n===== DATA TYPES =====\n")
print(df.dtypes)

print("\n===== MISSING VALUES =====\n")
print(df.isna().sum())
print("Total Missing Values:", df.isna().sum().sum())

print("\n===== DUPLICATE RECORDS =====\n")
print("Duplicate Rows:", df.duplicated().sum())
print("Unique Rows:", len(df.drop_duplicates()))

print("\n===== RISK CLASS DISTRIBUTION =====\n")
print(df["RiskLevel"].value_counts(dropna=False))

print("\n===== CLASS PERCENTAGES =====\n")
print(
    df["RiskLevel"]
    .value_counts(normalize=True)
    .mul(100)
    .round(2)
)

print("\n===== NUMERICAL FEATURE STATISTICS =====\n")
print(df.describe().round(2).to_string())

features = expected_columns[:-1]

conflicts = (
    df.groupby(features, dropna=False)["RiskLevel"]
    .nunique()
)

print("\n===== LABEL CONSISTENCY =====\n")
print(
    "Identical feature groups with conflicting labels:",
    int((conflicts > 1).sum()),
)

print("\n===== DATASET INSPECTION SUMMARY =====\n")

print("Dataset Loaded: True")
print("Required Columns Found: True")
print("Original Dataset Modified: False")
print("DATASET INSPECTION COMPLETE")

