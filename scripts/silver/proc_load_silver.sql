/* 
=========================================================================
Stored Procedure: Load Silver Layer (Source -> Bronze -> Silver)
=========================================================================
Script Purpose:
  This stored procedure loads data into the silver schema. Loading the 
  data from the bronze layer. And cleaning and standardising the data.
  It first truncates the tables.
  Then loads the data
  It uses the 'Bulk Insert' method to load the data. 
  This method is faster (as it blocks the entire table) but other 
  users will not be able to use the table during the load

Paratmers:
  None

Usages:
  To use the code script, run the command: EXEC silver.load_silver;
=========================================================================
*/

CREATE OR ALTER PROCEDURE silver.load_silver AS
BEGIN

	DECLARE @start_time DATETIME, @end_time DATETIME;
	DECLARE @start_time_batch DATETIME, @end_time_batch DATETIME;
	BEGIN TRY

		SET @start_time_batch = GETDATE();

		PRINT '==========================================================';
		PRINT 'Main Job: Loading the complete Silver Layer';
		PRINT '==========================================================';
		PRINT ' ';

		PRINT '----------------------------------------------------------';
		PRINT 'Part 1 / 2: Loading the CRM Tables';
		PRINT '----------------------------------------------------------';
		PRINT ' ';

		--------------------------------------------
		-- Loading the silver.crm_cust_info table --
		--------------------------------------------
		SET @start_time = GETDATE();

		PRINT '>> Truncate table: silver.crm_cust_info.';
		TRUNCATE TABLE silver.crm_cust_info;

		PRINT '>> Insert data into: silver.crm_cust_info table.';
		INSERT INTO silver.crm_cust_info(
			cst_id
		,	cst_key
		,	cst_firstname
		,	cst_lastname
		,	cst_marital_status
		,	cst_gndr
		,	cst_create_date

		)

		SELECT	cst_id
			,	TRIM(cst_key) as cst_key /* remove unwanted space in string columns */
			,	TRIM(cst_firstname) as cst_firstname
			,	TRIM(cst_lastname) as cst_lastname

			,	CASE	WHEN TRIM(lower(cst_marital_status)) = 'm'	then 'Married' 
						WHEN TRIM(lower(cst_marital_status)) = 's'	then 'Single'
						WHEN cst_marital_status is null				then 'Unknown'
																	ELSE 'Unknown'
				END as cst_marital_status

			,	CASE	WHEN TRIM(lower(cst_gndr)) = 'f'	then 'Female' 
						WHEN TRIM(lower(cst_gndr)) = 'm'	then 'Male'
						WHEN cst_gndr is null				then 'Unknown'
															ELSE 'Unknown'
				END as cst_gndr

			,	cst_create_date

			/* only select one record, the last known information, per cst_id */
		FROM (
			SELECT *
				,	ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) as flag_last
			FROM bronze.crm_cust_info
			WHERE cst_id is not null
			) t 
		WHERE t.flag_last = 1
		;

		
		SET @end_time = GETDATE();
		PRINT ' ';
		PRINT '----------------------------------------------------------';
		PRINT '>>Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + ' seconds' ;
		PRINT '----------------------------------------------------------';
		PRINT ' ';

		-------------------------------------------
		-- Loading the silver.crm_prd_info table --
		-------------------------------------------
		SET @start_time = GETDATE();

		PRINT '>> Truncate table: silver.crm_prd_info.';
		TRUNCATE TABLE silver.crm_prd_info;

		PRINT '>> Insert data into: silver.crm_prd_info.';
		INSERT INTO silver.crm_prd_info (
			prd_id
		,	cat_id
		,	prd_key
		,	prd_nm
		,	prd_cost
		,	prd_line
		,	prd_start_dt
		,	prd_end_dt

		)

		select prd_id
			,	replace(substring(prd_key,1,5),'-','_') as cat_id
			,	substring(prd_key,7,len(prd_key)) as prd_key
			,	TRIM(prd_nm) as prd_nm
			,	isnull(prd_cost,0) as prd_cost
			,	CASE	lower(TRIM(prd_line))
						WHEN 'm' then 'Mountain'
						WHEN 'r' then 'Road'
						WHEN 's' then 'Other Sales'
						WHEN 'T' then 'Touring'
						ELSE 'Unknown'
				END prd_line
			,	CAST(prd_start_dt as DATE) as prd_start_dt

			/* the 'lead' function looks at the next record, the 'lag' function at the previous record */
			/* the 'partition by'  function groups  records on a chose column and orders it by another to determine on which values we can look at the next record and in which order */
			,	CAST(DATEADD(day, -1, LEAD(prd_start_dt) OVER (
				PARTITION BY prd_nm 
				ORDER BY prd_start_dt
			)) AS DATE) AS prd_end_dt
		from bronze.crm_prd_info
		order by prd_nm, prd_start_dt asc
		;

		SET @end_time = GETDATE();
		PRINT ' ';
		PRINT '----------------------------------------------------------';
		PRINT '>>Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + ' seconds' ;
		PRINT '----------------------------------------------------------';
		PRINT ' ';

		------------------------------------------------
		-- Loading the silver.crm_sales_details table --
		------------------------------------------------
		SET @start_time = GETDATE();

		PRINT '>> Truncate table: silver.crm_sales_details.';
		TRUNCATE TABLE silver.crm_sales_details;

		PRINT '>> Insert data into: silver.crm_sales_details.';
		INSERT INTO silver.crm_sales_details (
			sls_ord_num
		,	sls_prd_key
		,	sls_cust_id
		,	sls_order_dt
		,	sls_ship_dt
		,	sls_due_dt
		,	sls_sales
		,	sls_quantity
		,	sls_price

		)

		SELECT sls_ord_num
		,	sls_prd_key
		,	sls_cust_id
		,	CASE	WHEN	sls_order_dt		<= 0 
					OR		len(sls_order_dt)	<> 8
					OR		sls_order_dt		< 20000101
					OR		sls_order_dt		> 20260101	
					THEN NULL
					ELSE CAST(CAST(sls_order_dt AS VARCHAR) AS DATE)
			END AS sls_order_dt

		,	CASE	WHEN	sls_ship_dt			<= 0 
					OR		len(sls_ship_dt)	<> 8
					OR		sls_ship_dt			< 20000101
					OR		sls_ship_dt			> 20260101	
					THEN NULL
					ELSE CAST(CAST(sls_ship_dt AS VARCHAR) AS DATE)
			END AS sls_ship_dt

		,	CASE	WHEN	sls_due_dt			<= 0 
					OR		len(sls_due_dt)		<> 8
					OR		sls_ship_dt			< 20000101
					OR		sls_due_dt			> 20260101	
					THEN NULL
					ELSE CAST(CAST(sls_due_dt AS VARCHAR) AS DATE)
			END AS sls_due_dt

		,	CASE	WHEN	(sls_sales <= 0 OR sls_sales is null)
						AND		sls_quantity is not null and sls_price is not null
						AND		sls_quantity > 0 and sls_price > 0
					THEN	sls_quantity * sls_price
					WHEN	sls_quantity is not null and sls_price is not null
						AND		sls_quantity > 0 and sls_price > 0
						AND		sls_sales <> (sls_quantity * sls_price)
					THEN	sls_quantity * sls_price
					ELSE	sls_sales
			END AS sls_sales

		, sls_quantity

		,	CASE	WHEN	(sls_price <= 0 OR sls_price is null)
					THEN	sls_sales / NULLIF(sls_quantity,0)
					ELSE sls_price
			END AS sls_price

		FROM bronze.crm_sales_details
		;

		SET @end_time = GETDATE();
		PRINT ' ';
		PRINT '----------------------------------------------------------';
		PRINT '>>Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + ' seconds' ;
		PRINT '----------------------------------------------------------';
		PRINT ' ';

		PRINT '----------------------------------------------------------';
		PRINT 'Part 2 / 2: Loading the ERP Tables';
		PRINT '----------------------------------------------------------';
		PRINT ' ';


		--------------------------------------------
		-- Loading the silver.erp_cust_az12 table --
		--------------------------------------------
		SET @start_time = GETDATE();

		PRINT '>> Truncate table: silver.erp_cust_az12.';
		TRUNCATE TABLE silver.erp_cust_az12;

		PRINT '>> Insert data into: silver.erp_cust_az12.';
		INSERT INTO silver.erp_cust_az12 (
			cid
		, 	bdate
		, 	gen
		)

		select case when cid like 'NAS%' then substring(cid, 4, len(cid))
					else cid
				end as cid
			,	case when bdate > GETDATE() then NULL
					when bdate < DATEADD(YEAR, -110, GETDATE()) then NULL
					else bdate
				end as bdate
			, CASE WHEN lower(gen) like '%female%'	then 'Female'
					WHEN lower(gen) like '%male%'	then 'Male'
					WHEN lower(gen) like '%f%'		then 'Female'
					WHEN lower(gen) like '%m%'		then 'Male'
					WHEN lower(gen) = ''			then 'Unknown'
					WHEN gen is null				then 'Unknown'
					ELSE 'Unknown'
					END as gen
		from bronze.erp_cust_az12 erp
		;

		SET @end_time = GETDATE();
		PRINT ' ';
		PRINT '----------------------------------------------------------';
		PRINT '>>Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + ' seconds' ;
		PRINT '----------------------------------------------------------';
		PRINT ' ';

		-------------------------------------------
		-- Loading the silver.erp_loc_a101 table --
		-------------------------------------------
		SET @start_time = GETDATE();

		INSERT INTO silver.erp_loc_a101 (
			cid
		,	cntry
		)
		select replace(cid,'-','') as cid
		, CASE WHEN cntry = '' then 'Unknown'
				WHEN cntry is null then 'Unknown'
				WHEN lower(cntry) = 'USA' then 'United States'
				WHEN lower(cntry) = 'US' then 'United States'
				WHEN lower(cntry) = 'DE' then 'Germany'
		ELSE TRIM(cntry)
		END as cntry
		from bronze.erp_loc_a101
		;

		SET @end_time = GETDATE();
		PRINT ' ';
		PRINT '----------------------------------------------------------';
		PRINT '>>Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + ' seconds' ;
		PRINT '----------------------------------------------------------';
		PRINT ' ';

		----------------------------------------------
		-- Loading the silver.erp_px_cat_g1v2 table --
		----------------------------------------------
		SET @start_time = GETDATE();

		PRINT '>> Truncate table: silver.erp_px_cat_g1v2.';
		TRUNCATE TABLE silver.erp_px_cat_g1v2;

		PRINT '>> Insert data into: silver.erp_px_cat_g1v2.';
		INSERT INTO silver.erp_px_cat_g1v2 (
			id
		,	cat
		,	subcat
		,	maintenance
		)
		select	id
			,	cat
			,	subcat
			,	maintenance
		from bronze.erp_px_cat_g1v2
		;

		SET @end_time = GETDATE();
		PRINT ' ';
		PRINT '----------------------------------------------------------';
		PRINT '>>Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + ' seconds' ;
		PRINT '----------------------------------------------------------';
		PRINT ' ';

		PRINT '----------------------------------------------------------';
		PRINT 'Basic manual checks: first 5 rows as previews';
		PRINT '----------------------------------------------------------';

		/* Basic checks */
		SELECT top 5 * FROM silver.crm_cust_info;
		SELECT top 5 * FROM silver.crm_prd_info;
		SELECT top 5 * FROM silver.crm_sales_details;
		SELECT top 5 * FROM silver.erp_cust_az12;
		SELECT top 5 * FROM silver.erp_loc_a101;
		SELECT top 5 * FROM silver.erp_px_cat_g1v2;


		SET @end_time_batch = GETDATE();
		PRINT '==========================================================';
		PRINT 'DONE Main Job: Loading the complete Silver Layer';
		PRINT '>>Main Job Duration:' + CAST(DATEDIFF(second,@start_time_batch,@end_time_batch) AS NVARCHAR) + ' seconds' ;
		PRINT '==========================================================';

	END TRY
	BEGIN CATCH
		PRINT '==========================================================';
		PRINT 'ERROR OCCURED DURING LOADING BRONZE LAYER';
		PRINT 'Error Message:' + ERROR_MESSAGE();
		PRINT 'Error Message:' + CAST (ERROR_NUMBER() AS NVARCHAR);
		PRINT 'Error Message:' + CAST (ERROR_STATE() AS NVARCHAR);
		PRINT '==========================================================';
	END CATCH

END
