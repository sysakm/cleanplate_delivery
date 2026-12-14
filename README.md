# CleanPlate Delivery — NYC Restaurant Inspections

CyberProAI Data Analyst capstone by Team 5. CleanPlate Delivery is a fictional food delivery platform deciding which New York City restaurants should earn a **Clean Kitchen** badge and qualify for automatic onboarding approval.

The team recommended piloting automatic approval for badge holders. The proposed rule requires an **A on the two most recent inspections**, at least one inspection in the latest 12 months of the dataset, and no critical violations in that same period.

[Executive summary](docs/Team5_Executive_Summary.pdf) | [Presentation](docs/Team5_Presentation.pdf) | [Power BI dashboard](Team5_Dashboard.pbix)

## Findings

- **1,604 of 31,463 restaurants (5.1%)** qualified for the badge in the historical snapshot.
- **3.8 reviewer hours per month** is the estimated time saved in the base case. The Excel model assumes 100 new restaurant applications per month and 45 minutes per manual review. The low and high scenarios estimate 1.5 and 7.0 hours per month.
- The share of graded inspections earning an A ranged from **84.6% in Queens to 89.0% in Manhattan** across the five boroughs. Across cuisine categories, the A-grade rate and the mean number of critical violations per inspection had a Pearson correlation of **-0.74**.

The estimated savings depend on how many actual applicants qualify. A pilot would measure the number of manual reviews skipped and the staff time saved.

## Analysis files

| Artifact | What it contains |
| --- | --- |
| [Python notebook](Team5_Notebook.ipynb) | Data cleaning and validation in pandas, including date normalization, violation description cleanup, and inspection-level aggregation. The input has 295,002 rows. The cleaned inspection table has 83,940 inspections across 27,465 restaurants with dated inspections. A separate clean-row version of input with the original number of 295,002 is also saved and used for further analysis. |
| [PostgreSQL queries](Team5_Queries.sql) | Table setup, validation checks, and analysis of grades by cuisine and borough, common violations, and badge eligibility. |
| [SQL result tables](data/) | Four CSV exports used by the Excel model and available to inspect directly. |
| [Power BI dashboard](Team5_Dashboard.pbix) | Two report pages covering the key metrics, the badge funnel, and inspection and violation trends. |

## Rerun the analysis

- [Download the original data snapshot (Nov 8, 2026)](https://github.com/sysakm/cleanplate_delivery/releases/download/v1.0/nyc_restaurant_inspections_2026-11-08.zip). Extract `nyc_restaurant_inspections.csv` into `data/`.
- [Download the Excel impact model](https://github.com/sysakm/cleanplate_delivery/releases/download/v1.0/Team5_Impact_Model.xlsx). Place the workbook in the project root, next to `Team5_Notebook.ipynb`.

Use the November 8, 2026 data snapshot to reproduce the submitted figures. A fresh export from NYC Open Data can produce different results.

1. From the repository root, run the notebook in Jupyter with Python, pandas, and NumPy to generate the cleaned tables in `data/`.
2. Create `restaurant_inspection_rows` in PostgreSQL using the SQL script. Import `data/rows_clean.csv` as a UTF-8 CSV with a header and verify that the table contains 295,002 rows.
3. Run the analysis queries and save the results in order as `data/data-q1-1.csv`, `data/data-q1-2.csv`, `data/data-q2.csv`, and `data/data-q3.csv`.
4. Open the locally saved workbook in desktop Excel for Windows. The formula `CELL("filename", $A$1)` in `Config!B1` lets Power Query locate the workbook's folder and read the CSV files from its `data/` subfolder. If `Config!B1` still shows a previous location, press `F9` to recalculate. Then select **Data → Refresh All** and save the workbook.
5. In Power BI Desktop, point the report's Excel data source to that local workbook and refresh the report.

The [original submission notes](docs/Team5_README.pdf) include more detail on the cleaning steps and pgAdmin import.

## Data and credits

Source - NYC Department of Health and Mental Hygiene, Restaurant Inspection Results, NYC Open Data (8 Nov 2026). [Dataset](https://data.cityofnewyork.us/Health/DOHMH-New-York-City-Restaurant-Inspection-Results/43nn-pn8j) | [NYC Open Data terms of use](https://data.cityofnewyork.us/stories/s/Terms-of-Use/k9k7-3cje)

- **Iliya Fadeev** led data cleaning and checked the SQL logic.
- **Mikhail Sysak** led the PostgreSQL analysis and checked the data cleaning.
- **Vladimir Leus** led the presentation and checked pipeline reproducibility.

The team used ChatGPT to help draft DAX for inspection aggregation and the badge funnel, then checked the results against the Python and SQL outputs.
