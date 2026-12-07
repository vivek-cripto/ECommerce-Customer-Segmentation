/*
===============================================================================
  PROCEDURE:      silver.proc_load_silver()
  PURPOSE:        Load and transform data from Bronze layer to Silver layer.
  LOAD STRATEGY:  Full Load (TRUNCATE + INSERT)
===============================================================================

  TABLES PROCESSED:
  -----------------------------------------------------------------------------

  1. silver.country_code
     - Trim whitespace from country names.
     - Replace 'Unspecified' with 'N/A'.

  2. silver.customer
     - Remove records with NULL customer IDs.
     - Remove duplicate customer-country combinations using ROW_NUMBER().
     - Standardize country names.
     - Replace 'Unspecified' with 'N/A'.

  3. silver.product
     - Combine product master records with products found in sales.
     - Standardize product IDs and descriptions.
     - Remove duplicate product IDs using ROW_NUMBER().
     - Prioritize records with valid descriptions and available unit prices.
     - Replace NULL or empty descriptions with 'UNKNOWN PRODUCT'.

  4. silver.sales
     - Standardize invoice numbers and product IDs.
     - Clean and normalize product descriptions.
     - Replace NULL or empty descriptions with 'UNKNOWN PRODUCT'.
     - Convert invoice date strings into TIMESTAMP format.
     - Retain NULL invoice dates and customer IDs.
     - Standardize country names.
     - Exclude records with quantity <= 0.
     - Exclude records with unit_price <= 0.

  EXECUTION LOGGING:
  -----------------------------------------------------------------------------
  - Display loading progress using RAISE NOTICE.
  - Capture start and end time for each table load.
  - Calculate individual table loading durations.
  - Calculate total execution time.

  EXECUTION:
      CALL silver.proc_load_silver();

===============================================================================
*/

CREATE OR REPLACE PROCEDURE silver.proc_load_silver()
LANGUAGE plpgsql
AS $$
	DECLARE
		start_time TIMESTAMP;
		end_time TIMESTAMP;
		batch_start_time TIMESTAMP;
		batch_end_time TIMESTAMP;

	BEGIN

		batch_start_time := clock_timestamp();

		RAISE NOTICE '===========================================';
		RAISE NOTICE 'Loading Analytic Layer';
		RAISE NOTICE '===========================================';

		RAISE NOTICE '----------------------------------------------------------';

		RAISE NOTICE 'TRUNCATE TABLE country_code';
		start_time := clock_timestamp();
		
		TRUNCATE TABLE silver.country_code;
		RAISE NOTICE 'INSERT INTO TABLE country_code';

		INSERT INTO silver.country_code(
			country_id,
			country
		)
		SELECT country_id,
			CASE
				WHEN TRIM(country) = 'Unspecified' THEN 'N/A'
				ELSE TRIM(country)
			END AS country
		FROM bronze.country_code;

		
		end_time := clock_timestamp();
		RAISE NOTICE 'Load Duration: % seconds', EXTRACT(EPOCH FROM (end_time - start_time));

		RAISE NOTICE '----------------------------------------------------------';

		
		RAISE NOTICE 'TRUNCATE TABLE customer';
		start_time := clock_timestamp();
		
		TRUNCATE TABLE silver.customer;
		RAISE NOTICE 'INSERT INTO TABLE customer';
		INSERT INTO silver.customer(
			customer_id,
			country
		)
		SELECT customer_id,
			CASE
				WHEN TRIM(country) = 'Unspecified' THEN 'N/A'
				ELSE TRIM(country)
			END AS country
		FROM(
			SELECT *, 
				ROW_NUMBER() OVER (PARTITION BY customer_id,country ORDER BY customer_id) AS flag
				FROM bronze.customer 
				WHERE customer_id IS NOT NULL
		)t
		WHERE flag = 1;

		end_time := clock_timestamp();
		RAISE NOTICE 'Load Duration: % seconds', EXTRACT(EPOCH FROM (end_time - start_time));

		RAISE NOTICE '----------------------------------------------------------';

		RAISE NOTICE 'TRUNCATE TABLE product';
		start_time := clock_timestamp();
		
		TRUNCATE TABLE silver.product;
		RAISE NOTICE 'INSERT INTO TABLE product';
		WITH all_products AS (
			    -- Original product master
			    SELECT
			        product_id,
			        description,
			        unit_price
			    FROM bronze.product
			
			    UNION ALL
			
			    -- Products discovered in sales
			    SELECT
			        product_id,
			        description,
			        NULL AS unit_price
			    FROM bronze.sales
			),cleaned_products AS (
			    SELECT
			        UPPER(TRIM(product_id)) AS product_id,
			
			        REGEXP_REPLACE(
			            TRIM(UPPER(description)),
			            '\s+',
			            ' ',
			            'g'
			        ) AS description,
			
			        unit_price
			
			    FROM all_products
			    WHERE product_id IS NOT NULL
			),ranked_products AS (
			    SELECT *,
			        ROW_NUMBER() OVER (
			            PARTITION BY product_id
			            ORDER BY
			                CASE
			                    WHEN description IS NOT NULL
			                     AND description <> ''
			                    THEN 1
			                    ELSE 2
			                END,
			                unit_price DESC NULLS LAST
			        ) AS flag
			    FROM cleaned_products
		)
		INSERT INTO silver.product(
			product_id,
			description,
			unit_price
		)
		SELECT
		    product_id,
		    COALESCE(
		        NULLIF(description, ''),
		        'UNKNOWN PRODUCT'
		    ) description,
		    unit_price
		FROM ranked_products
		WHERE flag = 1;
		
		end_time := clock_timestamp();
		RAISE NOTICE 'LOAD DURATION: % seconds', EXTRACT(EPOCH FROM (end_time-start_time));

		RAISE NOTICE '----------------------------------------------------------';

		RAISE NOTICE 'TRUNCATE TABLE sales';
		start_time := clock_timestamp();
		
		TRUNCATE TABLE silver.sales;
		RAISE NOTICE 'INSERT INTO TABLE sales';

		INSERT INTO silver.sales (
		    sales_id,
		    invoice_no,
		    product_id,
		    description,
		    quantity,
		    invoice_date,
		    unit_price,
		    customer_id,
		    country,
		    country_id
		)
		SELECT 
		    sales_id, 
		    UPPER(TRIM(invoice_no)) AS invoice_no, 
		    UPPER(TRIM(product_id)) AS product_id, 
		    COALESCE(
		        NULLIF(
		            REGEXP_REPLACE(
		                UPPER(TRIM(description)), 
		                '\s+', ' ', 'g'
		            ), 
		            ''
		        ), 
		        'UNKNOWN PRODUCT'
		    ) AS description, 
		    quantity, 
		    CASE 
		        WHEN invoice_date IS NOT NULL AND TRIM(invoice_date) <> '' 
		        THEN TO_TIMESTAMP(invoice_date, 'MM-DD-YYYY HH24.MI') 
		        ELSE NULL 
		    END AS invoice_date, 
		    unit_price, 
		    customer_id, 
		    CASE 
		        WHEN TRIM(country) = 'Unspecified' THEN 'N/A' 
		        ELSE TRIM(country) 
		    END AS country, 
		    country_id 
		FROM bronze.sales 
		WHERE quantity > 0 
		  AND unit_price > 0;

		end_time := clock_timestamp();
		RAISE NOTICE 'LOAD DURATION: % seconds', EXTRACT(EPOCH FROM (end_time-start_time));

		RAISE NOTICE '----------------------------------------------------------';

		batch_end_time := clock_timestamp();
		RAISE NOTICE 'Load Duration: % seconds', EXTRACT(EPOCH FROM (batch_end_time - batch_start_time));

	END;
$$

--CALL silver.proc_load_silver()
		
