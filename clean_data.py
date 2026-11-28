from pathlib import Path
import pandas as pd

# Defining project folders
BASE_DIR = Path(__file__).resolve().parent
DATA_DIR = BASE_DIR / "data"

# Mapping CSV filenames to their respective market names
market_files = {
    "Nifty 50 Historical Data.csv": "NIFTY 50",
    "S&P 500 Historical Data.csv": "S&P 500",
    "Nikkei 225 Historical Data.csv": "Nikkei 225",
    "Gold Futures Historical Data.csv": "Gold",
    "Brent Oil Futures Historical Data.csv": "Brent Oil",
}

required_columns = [
    "Date", "Price", "Open", "High", "Low", "Change %"
]

cleaned_frames = []

# Reading and cleaning each CSV file
for filename, market_name in market_files.items():

    file_path = DATA_DIR / filename

    if not file_path.exists():
        raise FileNotFoundError(
            f"File not found: {file_path}\n"
            "Check the filename in market_files."
        )

    df = pd.read_csv(file_path, encoding="utf-8-sig")

    # Removing extra spaces from column names
    df.columns = df.columns.str.strip()

    # Checking if all required columns are present
    missing_columns = set(required_columns) - set(df.columns)

    if missing_columns:
        raise ValueError(
            f"{filename} is missing columns: {missing_columns}"
        )

    # Keeping only the required columns
    df = df[required_columns].copy()

    # Converting dates into a standard format
    date_text = (
        df["Date"]
        .astype("string")
        .str.strip()
        .str.replace("-", "/", regex=False)
    )

    df["Date"] = pd.to_datetime(
        date_text,
        format="%m/%d/%Y",
        errors="coerce"
    )

    # Converting price columns into numeric values
    numeric_columns = ["Price", "Open", "High", "Low"]

    for column in numeric_columns:
        df[column] = pd.to_numeric(
            df[column]
            .astype("string")
            .str.replace(",", "", regex=False)
            .str.strip(),
            errors="coerce"
        )

    # Converting Change % column into numeric values
    df["Change %"] = pd.to_numeric(
        df["Change %"]
        .astype("string")
        .str.replace("%", "", regex=False)
        .str.replace(",", "", regex=False)
        .str.strip(),
        errors="coerce"
    )

    # Adding market name to identify each dataset
    df["Market"] = market_name

    # Checking for missing or invalid values
    invalid_rows = df[required_columns].isna().any(axis=1).sum()

    print(f"\nMarket: {market_name}")
    print(f"Rows read: {len(df)}")
    print(f"Rows with missing/invalid required values: {invalid_rows}")

    # Removing rows with missing or invalid values
    df = df.dropna(subset=required_columns)

    # Arranging columns in a consistent order
    df = df[
        ["Date", "Market", "Price", "Open", "High", "Low", "Change %"]
    ]

    cleaned_frames.append(df)

# Combining all five market datasets
master = pd.concat(cleaned_frames, ignore_index=True)

# Checking for duplicate dates within each market
duplicate_count = master.duplicated(
    subset=["Date", "Market"]
).sum()

print(f"\nDuplicate market-date records: {duplicate_count}")

if duplicate_count > 0:
    raise ValueError(
        "Duplicate dates exist for a market. "
        "Inspect them before proceeding."
    )

# Sorting data by date and market
master = master.sort_values(
    ["Date", "Market"]
).reset_index(drop=True)

output_path = DATA_DIR / "market_data_clean.csv"

# Converting dates into YYYY-MM-DD format for database import
master["Date"] = master["Date"].dt.strftime("%Y-%m-%d")

# Saving the cleaned dataset
master.to_csv(output_path, index=False)

print("\nCleaning completed successfully.")
print(f"Total rows: {len(master)}")
print(f"Date range: {master['Date'].min()} to {master['Date'].max()}")
print("\nRows per market:")
print(master["Market"].value_counts())
print(f"\nOutput saved to: {output_path}")
print("\nPreview:")
print(master.head(10).to_string(index=False))