CREATE TABLE cleaned_taxi_trips AS
SELECT LEAST(lpep_pickup_datetime, lpep_dropoff_datetime) AS pickup_clean,
GREATEST(lpep_pickup_datetime, lpep_dropoff_datetime) AS dropoff_clean,
DATEDIFF ('minute', LEAST(lpep_pickup_datetime, lpep_dropoff_datetime), 
GREATEST(lpep_pickup_datetime, lpep_dropoff_datetime)) / 60.0 AS duration_hours,
CASE WHEN passenger_count = 0 OR passenger_count IS NULL 
THEN 1 ELSE passenger_count END AS passenger_count_clean,
CASE WHEN (trip_distance = 0 OR trip_distance IS NULL) AND ABS(fare_amount) > 0
THEN (ABS(fare_amount) - 2.5) / 2.5 ELSE trip_distance END AS trip_distance_clean,
CASE WHEN (fare_amount = 0 OR fare_amount IS NULL) AND trip_distance > 0
THEN 2.5 + (trip_distance * 2.5) ELSE ABS(fare_amount) END AS fare_amount_clean,
ABS(extra) AS extra_clean,
ABS(mta_tax) AS mta_tax_clean,
ABS(tip_amount) AS tip_amount_clean,
ABS(tolls_amount) AS tolls_amount_clean,
ABS(improvement_surcharge) AS improvement_surcharge,
ABS(total_amount) AS total_amount_clean, 
ABS(COALESCE(congestion_surcharge, 0)) AS congestion_surcharge_clean,
PULocationID, DOLocationID, store_and_fwd_flag, payment_type, RatecodeID
FROM read_csv_auto('data/taxi_trips.csv')
WHERE store_and_fwd_flag = 'N'
AND payment_type IN (1, 2)
AND RatecodeID = 1
AND LEAST(lpep_pickup_datetime, lpep_dropoff_datetime) >= '2017-01-01'
AND LEAST(lpep_pickup_datetime, lpep_dropoff_datetime) < '2021-01-01'
AND PULocationID NOT IN (264, 265) AND PULocationID IS NOT NULL
AND DOLocationID NOT IN (264, 265) AND DOLocationID IS NOT NULL
AND DATEDIFF ('minute', LEAST(lpep_pickup_datetime, lpep_dropoff_datetime), 
GREATEST(lpep_pickup_datetime, lpep_dropoff_datetime)) > 0
AND DATEDIFF ('minute', LEAST(lpep_pickup_datetime, lpep_dropoff_datetime), 
GREATEST(lpep_pickup_datetime, lpep_dropoff_datetime)) <= 1440
AND (CASE WHEN (trip_distance = 0 OR trip_distance IS NULL) AND ABS(fare_amount) > 0
THEN (ABS(fare_amount) - 2.5) / 2.5 ELSE trip_distance END) > 0
AND (CASE WHEN (fare_amount = 0 OR fare_amount IS NULL) AND trip_distance > 0
THEN 2.5 + (trip_distance * 2.5) ELSE ABS(fare_amount) END) > 0
