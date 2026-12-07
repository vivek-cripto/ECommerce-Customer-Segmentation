--After successfully creating a procedure then RUN command: CALL bronze.load_bronze();
-- If windows shows network error then: icacls "C:\Users\vivek\Downloads\Sales-Data-Analysis-main\dataset" /grant "NETWORK SERVICE":(OI)(CI)RX /T


CREATE OR REPLACE PROCEDURE bronze.load_bronze()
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
		RAISE NOTICE 'Loading Bronze Layer';
		RAISE NOTICE '===========================================';

		RAISE NOTICE '----------------------------------------------------------';

		RAISE NOTICE 'TRUNCATE TABLE country_code ';
		start_time := clock_timestamp();
		
		TRUNCATE TABLE bronze.country_code;
		RAISE NOTICE 'INSERT INTO TABLE country_code';
		COPY bronze.country_code 
		FROM 'C:\Users\vivek\Downloads\Sales-Data-Analysis-main\dataset\countries_code.csv' 
		WITH (FORMAT csv, HEADER true, DELIMITER ',');
		end_time := clock_timestamp();
		RAISE NOTICE 'Load Duration: % seconds', EXTRACT(EPOCH FROM (end_time - start_time));

		RAISE NOTICE '----------------------------------------------------------';
		
		RAISE NOTICE 'TRUNCATE TABLE customer';
		start_time := clock_timestamp();
		
		TRUNCATE TABLE bronze.customer;
		RAISE NOTICE 'INSERT INTO TABLE customer';
		COPY bronze.customer 
		FROM 'C:\Users\vivek\Downloads\Sales-Data-Analysis-main\dataset\customer.csv'
		WITH (FORMAT csv, HEADER true, DELIMITER ',');
		end_time := clock_timestamp();
		RAISE NOTICE 'Load Duration: % seconds', EXTRACT(EPOCH FROM (end_time - start_time));

		RAISE NOTICE '----------------------------------------------------------';

		RAISE NOTICE 'TRUNCATE TABLE product';
		start_time := clock_timestamp();
		
		TRUNCATE TABLE bronze.product;
		RAISE NOTICE 'INSERT INTO TABLE product';
		COPY bronze.product
		FROM 'C:\Users\vivek\Downloads\Sales-Data-Analysis-main\dataset\product.csv'
		WITH (FORMAT csv, HEADER true, DELIMITER ',');
		end_time := clock_timestamp();
		RAISE NOTICE 'Load Duration: % seconds', EXTRACT(EPOCH FROM (end_time - start_time));

		RAISE NOTICE '----------------------------------------------------------';

		RAISE NOTICE 'TRUNCATE TABLE sales';
		start_time := clock_timestamp();
		
		TRUNCATE TABLE bronze.sales;
		RAISE NOTICE 'INSERT INTO TABLE sales';
		COPY bronze.sales
		FROM 'C:\Users\vivek\Downloads\Sales-Data-Analysis-main\dataset\sales.csv' 
		WITH (FORMAT csv, HEADER true, DELIMITER ',');
		end_time := clock_timestamp();
		RAISE NOTICE 'Load Duration: % seconds', EXTRACT(EPOCH FROM (end_time - start_time));
		batch_end_time := clock_timestamp();
		RAISE NOTICE 'Batch Load Duration: % second', EXTRACT(EPOCH FROM (batch_end_time - batch_start_time));
		RAISE NOTICE '----------------------------------------------------------';	
	END;
$$

CALL bronze.load_bronze();





	
