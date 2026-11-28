/*
===============================================================================
Stored Procedure: Load Silver Layer (Bronze -> Silver)
===============================================================================

Script Purpose:
    This stored procedure performs the ETL (Extract, Transform, Load) process to
    populate the 'silver' schema tables from the 'bronze' schema.

Actions Performed:
    - Truncates Silver tables.
    - Inserts transformed and cleansed data from Bronze into Silver tables.

Parameters:
    None.
    This stored procedure does not accept any parameters or return any values.

Usage Example:
    EXEC Silver.load_silver;

===============================================================================
*/


create or alter procedure  sliver.load_sliver as 
begin
declare @start_time date , @end_time date ,@batch_start_time date, @batch_end_time date
  begin try
  Set @batch_start_time = Getdate()
  print '==================================';
  print 'loading sliver layer';
  print '==================================';
  
  print '==================================';
  print 'loading crm tables';
  print '==================================';
  --loading sliver.crm_cust_info
  set @start_time = getdate()
		print '<< Truncating Table: sliver.crm_cust_info'
		Truncate table sliver.crm_cust_info
		print'<< inserting data into : sliver.crm_cust_info'
		insert into sliver.crm_cust_info
		( 
			cst_id,
			cst_key,
			cst_firstname,
			cst_lastname,
			cst_marital_status,
			cst_gndr,
			cst_create_date
		)

		select 
		cst_id,
		cst_key,
		trim(cst_firstname) as cst_firstname,
		trim(cst_lastname) as cst_lastname,
		case 
		when cst_marital_status = upper(trim('m')) then 'Married' 
		when cst_marital_status = upper(trim('s')) then 'Single'
		else 'n/a' 
		end as cst_marital_status,
		case 
		when cst_gndr = upper(trim('M')) then 'Male' 
		when cst_gndr  = upper(trim('f')) then 'Female' 
		else 'n/a'
		end as cst_gndr,
		cst_create_date
		from
		(
			select 
			*,
			rank() over(partition by cst_id order by cst_create_date desc) as flag
			from bronze.crm_cust_info
			where cst_id is not null
		) 
		t
		where flag = 1 
		set @end_time = getdate()
		print 'Load duration: ' + cast(datediff(second,@start_time, @end_time) as varchar)
		print '----------------------'



		set @start_time = getdate()
		print '<< Truncating Table: sliver.crm_pdf_info'
		Truncate table sliver.crm_pdf_info
		print'<< inserting data into : sliver.crm_pdf_info'

		insert into sliver.crm_pdf_info(
		prd_id,
		cat_id,
		prd_key,
		prd_nm,
		prd_cost,
		prd_line,
		prd_start_dt,
		prd_end_dt
		)
		select 
		prd_id,
		replace(substring(prd_key,1,5),'-','_') as cat_id, --extract cat_id
		SUBSTRING(prd_key,7,len(prd_key)) as prd_key, --extract product key
		prd_nm,
		coalesce(prd_cost,0) as prd_cost,
		case upper(trim(prd_line)) 
		when upper('m') then 'Mountain'
		when upper('r') then 'Road'
		when upper('s') then 'Other States'
		when upper('t') then 'Touring'
		else 'n/a'
		end prd_line, --map product line codes to descriptive values
		cast(prd_start_dt as date) as prd_start,
		cast(
		lead(prd_start_dt) over(partition by prd_key order by prd_start_dt) 
		- 1 as date
		) as prd_end_dt --calculate end date as one day before the next start date
		from bronze.crm_pdf_info
		set @end_time = getdate()
		
		print '<<Load Time : ' + cast(datediff(second,@start_time, @end_time) as varchar)
		print '----------------------'

		set @start_time = getdate()
		print '<< Truncating Table: sliver.crm_sales_details'
		Truncate table sliver.crm_sales_details
		print'<< inserting data into : sliver.crm_sales_details'

		insert into sliver.crm_sales_details(
		sls_ord_num,
		sls_prd_key,
		sls_cst_id,
		sls_order_dt,
		sls_ship_dt,
		sls_due_dt,
		sls_sales,
		sls_quantity,
		sls_price
		)
		select
		sls_ord_num,
		sls_prd_key,
		sls_cst_id, 
		case 
		when sls_order_dt <= 0 or len(sls_order_dt) != 8 then null
		else cast(cast(sls_order_dt as varchar) as date) 
		end as sls_order_dt,
		case 
		when sls_ship_dt <= 0 or len(sls_ship_dt) != 8 then null
		else cast(cast(sls_ship_dt as varchar) as date) 
		end as sls_ship_dt,
		case 
		when sls_due_dt <= 0 or len(sls_due_dt) != 8 then null
		else cast(cast(sls_due_dt as varchar) as date) 
		end as sls_due_dt,
		case 
		when sls_sales is null or sls_sales <= 0 or sls_sales != sls_quantity * abs(sls_price)
		then sls_quantity * abs(sls_price) 
		else sls_sales 
		end as sls_sales,
		sls_quantity,
		case 
		when sls_price is null or sls_price <= 0 then  sls_sales / nullif(sls_quantity,0)
		else sls_price 
		end as sls_price
		from bronze.crm_sales_details
		set @end_time = getdate()

		print'Load time : ' + cast(datediff(second,@start_time, @end_time)as varchar)
		print '----------------------'

		set @start_time = Getdate()
		print '<< Truncating Table: sliver.erp_cust_az12'
		Truncate table sliver.erp_cust_az12
		print'<< inserting data into : sliver.erp_cust_az12'

		insert into sliver.erp_cust_az12
		(
			cid,
			bdate,
			gen
		)
		select 
			case when cid like 'NAS%' then substring(cid,4,len(cid)) else cid --remove 'nas' prefix is present
			end as cid,
			case when bdate > getdate() then null else cast(bdate as date) --set future birthdates null
			end as bdate,
			case when Upper(trim(gen)) in ('F', 'FEMALE') then 'Female' 
			when upper(trim(gen)) in ('M', 'MALE') then 'Male' else 'n/a' --normalize the gender values and unknow the cases
			end gen
		from bronze.erp_cust_az12
		set @end_time = getdate()
		print 'Load time : ' + cast(datediff(second,@start_time,@end_time)as varchar)
	    print '----------------------'

		set @start_time = getdate()
		print '<< Truncating Table: sliver.erp_loc_a101'
		Truncate table sliver.erp_cust_az12
		print'<< inserting data into : sliver.erp_loc_a101'

		insert into sliver.erp_loc_a101
		(
		 cid,
		 cntry
		)
		select 
		replace(cid,'-','') as cid,
		case when upper(trim(cntry)) = 'DE' Then 'Germany'
		when upper(trim(cntry)) in('US','USA') Then 'United State'
		when cntry = ' ' or cntry is null then 'n/a'
		else cntry 
		end as cntry --normalize and handle the missing data 
		from bronze.erp_loc_a101
        set @end_time = getdate()
        print 'Load time : ' + cast(datediff(second,@start_time, @end_time)as varchar)
    	print '----------------------'


		set @start_time = getdate()
		print '<< Truncating Table: sliver.erp_px_cat_g1v2'
		Truncate table sliver.erp_px_cat_g1v2
		print'<< inserting data into : erp_px_cat_g1v2'

		insert into sliver.erp_px_cat_g1v2(
		id,
		cat,
		subcat,
		maintain
		)
		select 
		* from bronze.erp_px_cat_g1v2
		set @end_time = getdate()
		print'load time :' + cast(datediff(second,@start_time,@end_time) as varchar)
		print '----------------------'

  set @batch_end_time = getdate()
    print('Total Time to load entire layer : ' + cast(datediff(second,@batch_start_time, @batch_end_time) as varchar))
  end try

  begin catch
  print('error' + error_message())
  end catch


end

--exec 
exec [sliver].[load_sliver]
