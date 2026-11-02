/* 
=========================================================================
Stored Procedure: Load Bronze Layer (Source -> Bronze)
=========================================================================
Script Purpose:
  This stored procedure loadss data into the bronze schema. Loading the 
  data from external CSV files.
  It first truncates the tables.
  Then loads the data
  It uses the 'Bulk Insert' method to load the data. 
  This method is faster (as it blocks the entire table) but other 
  users will not be able to use the table during the load

Paratmers:
  None

Usages:
  To use the code script, run the command: EXEC bronze.load_bronze;
=========================================================================
*/

CREATE OR ALTER PROCEDURE bronze.load_bronze AS
BEGIN

	DECLARE @start_time DATETIME, @end_time DATETIME;
	DECLARE @start_time_batch DATETIME, @end_time_batch DATETIME;
	BEGIN TRY

		SET @start_time_batch = GETDATE();
		PRINT '==========================================================';
		PRINT 'Main Job: Loading the complete Bronze Layer';
		PRINT '==========================================================';

		PRINT '----------------------------------------------------------';
		PRINT 'Part 1 / 2: Loading the CRM Tables';
		PRINT '----------------------------------------------------------';
		-- Loading the bronze.crm_cust_info table

		SET @start_time = GETDATE();
		PRINT '>> Truncating Table: bronze.crm_cust_info';
		TRUNCATE TABLE bronze.crm_cust_info; /* empty table (remove content, do not remove table) */

		PRINT '>> Inserting data into Table: bronze.crm_cust_info';
		BULK INSERT bronze.crm_cust_info
		FROM 'C:\Users\Rogier\Documents\Courses\SQL_datawarehouse_Course\sql-data-warehouse-project\sql-data-warehouse-project\datasets\source_crm\cust_info.csv'
		WITH (
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			TABLOCK /* zorgt voor een snellere load, vanwege een complete lock op de tabel, eventuele gelijktijdige processen worden hierdoor gehindert */
		);
		SET @end_time = GETDATE();
		PRINT '>>Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + ' seconds' ;
		PRINT '----------------------------------------------------------';

		-- Loading the bronze.crm_prd_info table

		SET @start_time = GETDATE();
		PRINT '>> Truncating Table: bronze.crm_prd_info';
		TRUNCATE TABLE bronze.crm_prd_info; /* empty table (remove content, do not remove table) */

		PRINT '>> Inserting data into Table: bronze.crm_prd_info';
		BULK INSERT bronze.crm_prd_info
		FROM 'C:\Users\Rogier\Documents\Courses\SQL_datawarehouse_Course\sql-data-warehouse-project\sql-data-warehouse-project\datasets\source_crm\prd_info.csv'
		WITH (
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			TABLOCK
		);
		SET @end_time = GETDATE();
		PRINT '>>Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + ' seconds' ;
		PRINT '----------------------------------------------------------';

		-- Loading the bronze.crm_sales_details table

		SET @start_time = GETDATE();
		PRINT '>> Truncating Table: bronze.crm_sales_details';
		TRUNCATE TABLE bronze.crm_sales_details;

		PRINT '>> Inserting data into Table: bronze.crm_sales_details';
		BULK INSERT bronze.crm_sales_details
		FROM 'C:\Users\Rogier\Documents\Courses\SQL_datawarehouse_Course\sql-data-warehouse-project\sql-data-warehouse-project\datasets\source_crm\sales_details.csv'
		WITH (
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			TABLOCK 
		);
		SET @end_time = GETDATE();
		PRINT '>>Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + ' seconds' ;
		PRINT '----------------------------------------------------------';

		PRINT '----------------------------------------------------------';
		PRINT 'Part 2 / 2: Loading the ERP Tables';
		PRINT '----------------------------------------------------------';
		-- Loading the bronze.erp_cust_as12 table

		SET @start_time = GETDATE();
		PRINT '>> Truncating Table: bronze.erp_cust_az12';
		TRUNCATE TABLE bronze.erp_cust_az12; /* empty table (remove content, do not remove table) */
	
		PRINT '>> Inserting data into Table: bronze.erp_cust_az12';
		BULK INSERT bronze.erp_cust_az12
		FROM 'C:\Users\Rogier\Documents\Courses\SQL_datawarehouse_Course\sql-data-warehouse-project\sql-data-warehouse-project\datasets\source_erp\cust_az12.csv'
		WITH (
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			TABLOCK /* zorgt voor een snellere load, vanwege een complete lock op de tabel, eventuele gelijktijdige processen worden hierdoor gehindert */
		);
		SET @end_time = GETDATE();
		PRINT '>>Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + ' seconds' ;
		PRINT '----------------------------------------------------------';

		-- Loading the bronze.erp_loc_a101 table

		SET @start_time = GETDATE();
		PRINT '>> Truncating Table: bronze.erp_loc_a101';
		TRUNCATE TABLE bronze.erp_loc_a101; /* empty table (remove content, do not remove table) */

		PRINT '>> Inserting data into Table: bronze.erp_loc_a101';
		BULK INSERT bronze.erp_loc_a101
		FROM 'C:\Users\Rogier\Documents\Courses\SQL_datawarehouse_Course\sql-data-warehouse-project\sql-data-warehouse-project\datasets\source_erp\loc_a101.csv'
		WITH (
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			TABLOCK /* zorgt voor een snellere load, vanwege een complete lock op de tabel, eventuele gelijktijdige processen worden hierdoor gehindert */
		);
		SET @end_time = GETDATE();
		PRINT '>>Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + ' seconds' ;
		PRINT '----------------------------------------------------------';

		-- Loading the bronze.erp_px_cat_g1v2 table

		SET @start_time = GETDATE();
		PRINT '>> Truncating Table: bronze.erp_px_cat_g1v2';
		TRUNCATE TABLE bronze.erp_px_cat_g1v2; /* empty table (remove content, do not remove table) */
	
		PRINT '>> Inserting data into Table: bronze.erp_px_cat_g1v2';
		BULK INSERT bronze.erp_px_cat_g1v2
		FROM 'C:\Users\Rogier\Documents\Courses\SQL_datawarehouse_Course\sql-data-warehouse-project\sql-data-warehouse-project\datasets\source_erp\px_cat_g1v2.csv'
		WITH (
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			TABLOCK /* zorgt voor een snellere load, vanwege een complete lock op de tabel, eventuele gelijktijdige processen worden hierdoor gehindert */
		);
		SET @end_time = GETDATE();
		PRINT '>>Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + ' seconds' ;
		PRINT '----------------------------------------------------------';

		PRINT '----------------------------------------------------------';
		PRINT 'Basic manual checks: first 5 rows as previews';
		PRINT '----------------------------------------------------------';

		/* Basic checks */
		SELECT top 5 * FROM bronze.crm_cust_info;
		SELECT top 5 * FROM bronze.crm_prd_info;
		SELECT top 5 * FROM bronze.crm_sales_details;
		SELECT top 5 * FROM bronze.erp_cust_az12;
		SELECT top 5 * FROM bronze.erp_loc_a101;
		SELECT top 5 * FROM bronze.erp_px_cat_g1v2;


		SET @end_time_batch = GETDATE();
		PRINT '==========================================================';
		PRINT 'DONE Main Job: Loading the complete Bronze Layer';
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
