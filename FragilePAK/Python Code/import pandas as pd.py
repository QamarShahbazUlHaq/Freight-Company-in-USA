import pandas as pd
import random

# Load the dataset
file_path = r"C:\Users\user\Downloads\Sales data set.csv"
df = pd.read_csv(file_path)

# Define 15 UK cities and their corresponding regions
uk_cities_regions = {
    "London": "Greater London",
    "Manchester": "North West",
    "Birmingham": "West Midlands",
    "Leeds": "Yorkshire and the Humber",
    "Glasgow": "Scotland",
    "Liverpool": "North West",
    "Bristol": "South West",
    "Sheffield": "Yorkshire and the Humber",
    "Edinburgh": "Scotland",
    "Newcastle": "North East",
    "Nottingham": "East Midlands",
    "Southampton": "South East",
    "Cardiff": "Wales",
    "Leicester": "East Midlands",
    "Oxford": "South East"
}

# Replace City column with UK cities
uk_cities = list(uk_cities_regions.keys())
df['City'] = [random.choice(uk_cities) for _ in range(len(df))]

# Map Region based on new City values
df['Region'] = df['City'].map(uk_cities_regions)

# Define 15 realistic UK suppliers
uk_suppliers = [
    "Unilever UK", "Reckitt Benckiser", "Diageo PLC", "GlaxoSmithKline", "Associated British Foods",
    "Premier Foods", "Tate & Lyle", "British American Tobacco", "JCB", "Rolls-Royce Holdings",
    "Smiths Group", "Imperial Brands", "Johnson Matthey", "Babcock International", "GKN PLC"
]

# Replace Supplier column with random UK suppliers
df['Supplier'] = [random.choice(uk_suppliers) for _ in range(len(df))]

# Optional: Save the updated dataset
# df.to_csv(r"C:\Users\user\Downloads\Sales data updated.csv", index=False)

# Preview the updated DataFrame
df.to_csv(r"C:\Users\user\Downloads\Sales data updated.csv", index=False)
