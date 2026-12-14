-- Run this script in pgAdmin's Query Tool for the target database.
-- Then right-click restaurant_inspection_rows and choose Import/Export Data.
-- Choose Import, select rows_clean.csv, and set Format to csv and Encoding to UTF8.
-- On the Options tab, turn Header on and set the delimiter to a comma.
-- Include all 30 columns in table order. Leave the NULL string at its CSV default.
-- After importing, run the count query below. Expected row count: 295002.

BEGIN;
CREATE TABLE restaurant_inspection_rows (
    camis text,
    dba text,
    boro text,
    building text,
    street text,
    zip text,
    phone text,
    cuisine text,
    insp_date date,
    action text,
    viol_code text,
    viol_desc text,
    critical_flag text,
    score numeric,
    grade text,
    grade_date date,
    record_date date,
    insp_type text,
    latitude double precision,
    longitude double precision,
    community_board text,
    council_district text,
    census_tract text,
    bin text,
    bbl text,
    nta text,
    location text,
    has_critical boolean,
    is_pest boolean,
    is_temp_abuse boolean
);
COMMIT;

SELECT COUNT(*) AS rows_loaded FROM restaurant_inspection_rows;


-- 1.

-- Check that any inspection produced only up to one meaningful grade. 
SELECT DISTINCT un_grades
FROM (
	SELECT camis, insp_date, STRING_AGG(DISTINCT COALESCE(grade, 'empty'), ', ' ORDER BY COALESCE(grade, 'empty')) as un_grades
	FROM restaurant_inspection_rows
	GROUP BY camis, insp_date
) t;

-- How do grades and critial violations differ by cuisine?
WITH inspections AS (
	SELECT
		camis,
		insp_date,
		cuisine,
		CASE MIN(grade)
			WHEN 'A' THEN 'A'
			WHEN 'B' THEN 'B'
			WHEN 'C' THEN 'C'
			ELSE 'no grade'
		END AS insp_grade,
		COUNT(CASE WHEN critical_flag = 'Critical' THEN 1 ELSE NULL END) AS n_critical
	FROM restaurant_inspection_rows
	GROUP BY camis, insp_date, cuisine
	HAVING insp_date IS NOT NULL -- remove un-inspected rows
)
SELECT
	cuisine,
	COUNT(CASE WHEN insp_grade != 'no grade' THEN 1 ELSE NULL END) AS n_graded_inspections,
	ROUND((100. * COUNT(CASE WHEN insp_grade = 'A' THEN 1 ELSE NULL END) /
		COUNT(CASE WHEN insp_grade != 'no grade' THEN 1 ELSE NULL END)), 1) AS freq_a,
	ROUND((100. * COUNT(CASE WHEN insp_grade = 'B' THEN 1 ELSE NULL END) /
		COUNT(CASE WHEN insp_grade != 'no grade' THEN 1 ELSE NULL END)), 1) AS freq_b,
	ROUND((100. * COUNT(CASE WHEN insp_grade = 'C' THEN 1 ELSE NULL END) /
		COUNT(CASE WHEN insp_grade != 'no grade' THEN 1 ELSE NULL END)), 1) AS freq_C,
	PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY n_critical) AS n_critical_median,
	ROUND(AVG(n_critical), 2) AS n_critical_mean
FROM inspections
GROUP BY cuisine
HAVING (cuisine IS NOT NULL) AND (cuisine != 'Unknown')
ORDER BY n_graded_inspections DESC;

-- How do grades and critial violations differ by borough?
WITH inspections AS (
	SELECT
		camis,
		insp_date,
		boro,
		CASE MIN(grade)
			WHEN 'A' THEN 'A'
			WHEN 'B' THEN 'B'
			WHEN 'C' THEN 'C'
			ELSE 'no grade'
		END AS insp_grade,
		COUNT(CASE WHEN critical_flag = 'Critical' THEN 1 ELSE NULL END) AS n_critical
	FROM restaurant_inspection_rows
	GROUP BY camis, insp_date, boro
	HAVING insp_date IS NOT NULL -- remove uninspected rows
)
SELECT
	boro,
	COUNT(CASE WHEN insp_grade != 'no grade' THEN 1 ELSE NULL END) AS n_graded_inspections,
	ROUND((100. * COUNT(CASE WHEN insp_grade = 'A' THEN 1 ELSE NULL END) /
		COUNT(CASE WHEN insp_grade != 'no grade' THEN 1 ELSE NULL END)), 1) AS freq_a,
	ROUND((100. * COUNT(CASE WHEN insp_grade = 'B' THEN 1 ELSE NULL END) /
		COUNT(CASE WHEN insp_grade != 'no grade' THEN 1 ELSE NULL END)), 1) AS freq_b,
	ROUND((100. * COUNT(CASE WHEN insp_grade = 'C' THEN 1 ELSE NULL END) /
		COUNT(CASE WHEN insp_grade != 'no grade' THEN 1 ELSE NULL END)), 1) AS freq_C,
	PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY n_critical) AS n_critical_median,
	ROUND(AVG(n_critical), 2) AS n_critical_mean
FROM inspections
GROUP BY boro
ORDER BY n_graded_inspections DESC;


-- 2.

-- Check that each violation only has either critical or non-critical flags.
SELECT
	viol_code, viol_desc, STRING_AGG(DISTINCT critical_flag, ',' ORDER BY critical_flag) AS distinct_crit_flags
FROM restaurant_inspection_rows
WHERE insp_date IS NOT NULL
GROUP BY viol_code, viol_desc;
-- One violation description for code 09A explicitly says DO NOT USE and has mixed critical flags - remove it in the query.

-- What are the most common violations, and which of them are critical?
SELECT
	MIN(critical_flag) AS critical,
	viol_code,
	viol_desc, 
	COUNT(*) AS n_violations,
	ROUND(100. * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_violations,
	COUNT(DISTINCT camis) AS n_restaurants,
	ROUND(100. * COUNT(DISTINCT camis) / (SELECT COUNT(DISTINCT camis) FROM restaurant_inspection_rows), 1) AS pct_restaurants
FROM restaurant_inspection_rows
WHERE (insp_date IS NOT NULL)
AND (viol_desc IS NOT NULL) AND (viol_desc NOT ILIKE 'NAN')
AND (viol_code IS NOT NULL) AND (viol_code NOT ILIKE 'NAN')
AND NOT ((viol_desc ILIKE '%do not use%') AND (viol_code = '09A'))
GROUP BY viol_code, viol_desc
ORDER BY n_restaurants DESC, viol_code, viol_desc;


-- 3.

-- If the badge needs "grade A at the last two inspections and no critical violation in a year", how many
-- restaurants qualify?
WITH last_date AS (
	SELECT MAX(insp_date) AS max_insp_date
	FROM restaurant_inspection_rows
), inspections AS (
	SELECT
		camis,
		insp_date,
		CASE MIN(grade)
			WHEN 'A' THEN 'A'
			WHEN 'B' THEN 'B'
			WHEN 'C' THEN 'C'
			ELSE 'no grade'
		END AS insp_grade,
		BOOL_OR(has_critical) AS has_critical
	FROM restaurant_inspection_rows
	GROUP BY camis, insp_date, cuisine
), inspections_ranked AS (
	SELECT
		camis,
		insp_date,
		insp_date >= (SELECT * FROM last_date) - INTERVAL '1 year' AS insp_this_year,
		RANK() OVER (PARTITION BY camis ORDER BY insp_date DESC) AS insp_rank,
		insp_grade,
		has_critical
	FROM inspections
), restaurants_flagged AS (
	SELECT
		camis,
		COUNT(insp_date) AS total_inspections,
		COUNT(CASE WHEN insp_grade = 'A' AND insp_rank <= 2 THEN 1 ELSE NULL END) = 2 AS last_two_A,
		COALESCE(BOOL_OR(insp_this_year), FALSE) AS inspected_this_year,
		BOOL_OR(CASE WHEN insp_this_year THEN has_critical ELSE FALSE END) AS had_critical_this_year
	FROM inspections_ranked
	GROUP BY camis
), res AS (
	SELECT
		'Get the badge' AS "label",
		COUNT(CASE WHEN last_two_a AND inspected_this_year AND NOT had_critical_this_year THEN 1 ELSE NULL END) AS "count"
	FROM restaurants_flagged
	UNION ALL
	SELECT
		'Got A on last two inspections, had critical violation during last year' AS "label",
		COUNT(CASE WHEN last_two_a AND inspected_this_year AND had_critical_this_year THEN 1 ELSE NULL END) AS "count"
	FROM restaurants_flagged
	UNION ALL
	SELECT
		'Got A on last two inspections, did not get inspected during last year' AS "label",
		COUNT(CASE WHEN last_two_a AND NOT inspected_this_year THEN 1 ELSE NULL END) AS "count"
	FROM restaurants_flagged
	UNION ALL
	SELECT
		'Did not get A on both last inspections' AS "label",
		COUNT(CASE WHEN NOT last_two_a AND total_inspections >= 2 THEN 1 ELSE NULL END) AS "count"
	FROM restaurants_flagged
	UNION ALL
	SELECT
		'Did not get inspected twice yet' AS "label",
		COUNT(CASE WHEN NOT last_two_a AND total_inspections < 2 THEN 1 ELSE NULL END) AS "count"
	FROM restaurants_flagged
)
SELECT "label", "count", ROUND(100. * "count" / SUM("count") OVER(), 1) AS pct
FROM res;
