# NYC Green Taxi Executive Dashboard (2017–2020)

An end-to-end analytics project on NYC Green Taxi trips: revenue dynamics, payment mix, tipping behavior, and demand patterns across **2017–2020**. Data was cleaned with **SQL (DuckDB)** and transformed, modeled, and visualized in **Power Query** and **Power BI**.

![NYC Green Taxi Executive Dashboard](images/NYC_taxi_trips_dashboard_preview.png)

**Source:** [Maven Analytics Taxi Challenge](https://mavenanalytics.io/challenges/maven-taxi-challenge) (NYC TLC Green Taxi trip records)   
**Data dictionary:** [NYC TLC Trip Record User Guide](https://www.nyc.gov/assets/tlc/downloads/pdf/trip_record_user_guide.pdf)   
**Tools:** DuckDB (SQL) via DBeaver · Power Query · Power BI Desktop (data modeling, DAX, interactive map switching)

---

## Business Questions
1. How did revenue and trip activity evolve from 2017 to 2020?
2. What share of revenue comes from credit card vs. cash payments?
3. How does tip percentage change with trip distance?
4. Which days, hours, and NYC zones generate the highest demand?

---

## Key Insights
- **Long-term decline and 2020 collapse:** Quarterly revenue fell steadily from ~$44M (fiscal Q1 2017) to ~$15M (fiscal Q4 2019), then collapsed in 2020, likely largely due to COVID-19.
- **Card payments dominate:** Credit card trips generate $247.65M (~64% of $387.11M total revenue) vs. $139.46M (~36%) for cash. *Note: TLC data does not record cash tips, so card revenue includes tips while cash revenue does not.*
- **Shorter trips, higher tips:** On credit card trips, the tip share is ~24% on the shortest rides and tapers to ~3% on the longest trips shown (under 25 miles).
- **Demand by day and hour:** On weekdays, demand peaks in the evening rush (17:00–19:00), with the highest volume on Fridays at 18:00 (~298K trips). Weekends differ: Saturday peaks at 18:00–19:00 (~259K and ~255K) and stays above ~225K until 23:00, while Sunday's highest volumes are at midnight (~205K, the tail of Saturday night) and 18:00 (~204K). The quietest hours are 03:00–05:00 on weekdays and 05:00–07:00 on weekends.
- **Geographic concentration:** Pickups are concentrated in Harlem and Queens. The top pickup zones are East Harlem North (~1.83M trips), East Harlem South (~1.58M), Central Harlem (~1.53M), Astoria (~1.27M), and Elmhurst (~1.17M), together accounting for about 28% of all trips.

---

## Business Recommendations
- **Align driver supply with demand peaks:** Weekday evenings (17:00–19:00, peaking Fridays at 18:00) and weekend evenings through midnight (especially Saturday evenings and around midnight on both Saturday and Sunday) are the busiest periods, while 03:00–05:00 on weekdays is the quietest. Scheduling more drivers for peak hours and reducing idle shifts during early-morning lulls would improve fleet utilization.
- **Focus on core outer-borough hubs:** NYC Green (Boro) Taxis may pick up street-hail passengers only outside Manhattan (airports excluded) and in Manhattan north of East 96th Street and West 110th Street. As a result, demand is heavily concentrated in northern Manhattan and Queens. Five zones in Harlem and Queens generate ~28% of pickups, so prioritizing vehicle positioning and driver outreach there targets the largest share of local demand.
- **Encourage card payments:** Cash is ~36% of revenue and cash tips are not recorded in the data, so shifting riders to card payment would make driver earnings more transparent and could increase tipped revenue.
- **Next steps:** Investigate the pre-COVID revenue decline (e.g., by benchmarking against app-based ride-hailing data) and analyze absolute tip amounts by distance alongside tip percentages.

---

## KPIs (01.01.2017 – 31.12.2020)

| KPI | Value |
|---|---|
| Total Revenue | $387.11M |
| Avg Weekly Trips | 125.44K |
| Avg Distance | 2.88 mi |
| Avg Fare | $14.84 |
| Revenue per Mile | $5.16 |

*Total Revenue is the sum of `total_amount` (fare, extras, taxes, tolls, surcharges, and tips), so Avg Fare and Revenue per Mile are based on the full amount paid per trip.*

---

## Data Preparation (SQL, `sql/01_data_cleaning.sql`)
Raw trip records were cleaned in DuckDB (`CREATE TABLE cleaned_taxi_trips AS ...`) before loading into Power BI.

**Filtering rules**
- **Date scope:** pickup timestamp from `2017-01-01` up to (not including) `2021-01-01`.
- **Rate and payment type:** standard metered fares (`RatecodeID = 1`) paid by credit card or cash (`payment_type IN (1, 2)`).
- **Valid zones:** removed `NULL` locations and unknown/outside-NYC zones (`264`, `265`).
- **Duration and transmission:** `store_and_fwd_flag = 'N'` and trip duration between 1 minute and 24 hours.
- **Positive values:** positive cleaned distance and fare.

**Cleaning assumptions (for transparency)**
1. **Swapped timestamps:** used `LEAST` / `GREATEST` of pickup and dropoff times to fix inverted records.
2. **Negative amounts:** applied `ABS()` to monetary fields, assuming sign errors rather than refunds.
3. **Passenger count:** replaced `0` / `NULL` with `1`.
4. **Imputation:** when distance was missing but fare was positive, distance was estimated as `(fare - 2.5) / 2.5`; when fare was missing but distance was positive, fare was estimated as `2.5 + distance * 2.5`. This assumes an approximate tariff ($2.50 base + $2.50 per mile), not real meter readings.

**Known limitations & visual-level filtering**
- **Calendar scope & blank values on date-based visuals:** The dimension table `454_calendar` follows a 4-5-4 fiscal calendar whose date range does not cover the earliest records in the dataset, so unmatched trips fall into a blank date group. Visuals grouped by calendar fields (the Weekly Demand Heatmap and Quarterly Revenue Trend) hide blank values, making their visual totals lower than the overall dataset totals. Quarters on the revenue chart represent fiscal quarters.
- **Outlier & scope handling (Tip Percentage chart only):** Cash trips are excluded from this chart because cash tips are not recorded in TLC data, and visual-level filters exclude trips of 25 miles or longer (`Distance_Rounded < 25`). These exclusions apply only to this visual; KPI cards and all other charts use the full cleaned dataset (apart from the calendar blank-value exclusions noted above).

---

## Power BI Data Modeling & DAX
After initial SQL cleaning in DuckDB (`sql/01_data_cleaning.sql`), data preparation and modeling were completed in **Power Query** and **Power BI Desktop**:

- **Power Query Transformations:** Imported cleaned Parquet data, removed unnecessary columns, adjusted data types, extracted pickup hour (`Inserted Hour`), filtered invalid rows in `taxi_zones`, and merged zone lookup fields (`Borough` and `Zone` for pickup/dropoff locations).
- **Data Model:** Star schema connecting the fact table `NYC_taxi_trips` (`1:*`) with dimension tables `454_calendar` and `taxi_zones`, alongside `Map_Location` (field parameter switching the map between Pickup and Dropoff zones) and `_Measures`.
- **Interactive Features:** Dynamic `Pickup / Dropoff` map toggle, custom borough tooltip (`Dynamic_Borough_Tooltip`), date range and time-period filtering, and conditional formatting on the weekly demand heatmap.

**Key DAX measures**

```dax
Total Revenue = SUM('NYC_taxi_trips'[total_amount_clean])

Avg Fare = DIVIDE([Total Revenue], [Total Trips], 0)

Revenue per Mile =
DIVIDE([Total Revenue], SUM('NYC_taxi_trips'[trip_distance_clean]), 0)

Avg Weekly Trips =
DIVIDE([Total Trips], DISTINCTCOUNT('454_calendar'[Date]) / 7, 0)
```
Other measures in _Measures: Total Trips, Avg Distance, Avg Tip, Avg_Tip_Percentage.

---

**Files:** `sql/01_data_cleaning.sql`, `images/NYC_taxi_trips_dashboard_preview.png` *(the `.pbix` report file is omitted due to GitHub file size limits)*.
