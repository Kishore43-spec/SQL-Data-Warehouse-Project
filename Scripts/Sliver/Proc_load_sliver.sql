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



create or alter procedure silver.load_silver 
as
begin
declare @start_time date , @end_time date , @batch_start_time date, @batch_end_time date
    begin try
    set @batch_start_time = getdate()
    print '---------------------------------------------------------';
    print' Loading data to sliver layer';
    print '---------------------------------------------------------';

    print '-----------------------------------------------------';
    print 'loading crm table';
    print'-----------------------------------------------------';

        --loading silver.crm_cust_info
        set @start_time = getdate()
        print '>> Truncating table: silver.crm_cust_info';
        Truncate table silver.crm_cust_info
        print '>> Inserting Data Into: silver.crm_cust_info';
        insert into silver.crm_cust_info
        (
            cst_id,
            cst_key,
            cst_firstname,
            cst_lastename,
            cst_material_status,
            cst_gndr,
            cst_create_date
            )

        select 
            cst_id,
            cst_key,
            trim(cst_firstname) as cst_firstname, --trimimg the extra spaces
            trim(cst_lastename) as cst_lastname, --trimimg the extra spaces
            case when upper(trim(cst_material_status)) = 'S' Then 'Single'
                 when upper(trim(cst_material_status)) = 'M' Then 'Married'
                 else 'n/a'
            end cst_material_status, -- standalization
            case when upper(trim(cst_gndr)) = 'M' Then 'Male'
                 when upper(trim(cst_gndr)) = 'F' Then 'Female'
                 else 'n/a' -- standalization
            end cst_gndr,
            cst_create_date
        from
        (
                select 
                *,
                row_number() over(partition by cst_id order by cst_create_date desc) flag
                from bronze.crm_cust_info
                where cst_id is not null
        )t
        where flag = 1 
        set @end_time = getdate()
        print'Data Load to silver.crm_cust_info :' + cast(datediff(second, @start_time, @end_time) as varchar)

        --loading silver.crm_prd_info
        set @start_time = getdate()
        print '>> Truncating table: silver.crm_prd_info';
        Truncate table silver.crm_prd_info
        print '>> Inserting Data Into: silver.crm_prd_info';
        insert into silver.crm_prd_info
        (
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
            replace(SUBSTRING(prd_key,1,5),'-','_') as cat_id,--extract the cat_id
            SUBSTRING(prd_key,7,len(prd_key)) as prd_key, --extract the prd_key
            prd_nm,
            isnull(prd_cost,0) as prd_cost,
            case upper(trim(prd_line)) 
             when 'M' Then 'Mountain'
             when 'R' Then 'Road'
             when 'S' Then 'Other sales'
             when 'T' Then 'Touring'
             else 'n/a'
            end prd_line,--map product line codes to descriptive values 
            cast(prd_start_dt as date) as prd_start_dt,
            cast(lead(prd_start_dt) 
            over(partition by prd_key order by prd_start_dt )- 1 as date) as prd_date  --calculate the end date as one day before the next start date 
        from bronze.crm_prd_info
        set @end_time = getdate()
        print'Data Load to silver.crm_prd_info :' + cast(datediff(second, @start_time, @end_time) as varchar)


        --loading silver.crm_sales_details
        set @start_time = getdate()
        print '>> Truncating table: silver.crm_sales_details';
        Truncate table silver.crm_sales_details
        print '>> Inserting Data Into: silver.crm_sales_details';
        insert into silver.crm_sales_details
        (
            sls_ord_num,
            sls_prd_key,
            sls_cust_id,
            sls_ord_dt,
            sls_ship_dt,
            sls_due_dt,
            sls_sales,
            sls_quantity,
            sls_price
        )
        select 
            sls_ord_num,
            sls_prd_key,
            sls_cust_id,
            case when sls_ord_dt = 0 or len(sls_ord_dt) != 8 then null
            else cast(cast(sls_ord_dt as varchar) as date) 
            end sls_ord_dt,
            case when sls_ship_dt = 0 or len(sls_ship_dt) != 8 then null
            else cast(cast(sls_ship_dt as varchar) as date) 
            end sls_ship_dt,
            case when sls_due_dt= 0 or len(sls_due_dt) != 8 then null
            else cast(cast(sls_due_dt as varchar) as date) 
            end sls_due_dt,
            case when sls_sales != sls_quantity * sls_price or sls_sales <=0  or sls_sales is null 
	                 then sls_quantity * abs(sls_price)
	            else sls_sales
	            end sls_new_sales,--recalculate sales if original values is missing or incorrect 
            sls_quantity,
            case when  sls_price <= 0 or sls_price is null 
	                 then sls_sales / nullif(sls_quantity,0)
	            else sls_price
	            end sls_new_price --derive price if original value is invalid
        from bronze.crm_sales_details
        set @end_time = getdate()
        print'Data Load to silver.crm_sales_details :' + cast(datediff(second, @start_time, @end_time) as varchar)


        print '-----------------------------------------------------';
        print 'loading erp table';
        print'-----------------------------------------------------';

        --loading silver.erp_cust_az12
        set @start_time = getdate()
        print '>> Truncating table: silver.erp_cust_az12';
        Truncate table silver.erp_cust_az12
        print '>> Inserting Data Into: silver.erp_cust_az12';
        insert into silver.erp_cust_az12
        (
            cid,
            bdate,
            gen
        )

        select
            case when cid  like 'NAS%' then substring(cid, 4,len(cid)) -- remove 'NAS' prefix if present
                 else cid
            end cid,
            case when bdate > getdate()   then null
                 else bdate
            end bdate, --set futures birth dates null
            case when upper(trim(gen)) in('M', 'MALE') then 'Male'
                 when upper(trim(gen)) in('F','FEMALE') then  'Female'
            else 'n/a'
            end gen --normalize unknow values and handle unknown values
        from bronze.erp_cust_az12
        set @end_time = getdate()
        print'Data Load to silver.erp_cust_az12 :' + cast(datediff(second, @start_time, @end_time) as varchar)

        --loading silver.erp_loc_a101
        set @start_time = getdate()
        print '>> Truncating table: silver.erp_loc_a101';
        Truncate table silver.erp_loc_a101
        print '>> Inserting Data Into: silver.erp_loc_a101';
        insert into silver.erp_loc_a101
        (
            cid,
            cntry
        )
        select
            replace(cid,'-','') as cid,
            case when trim(cntry) = 'DE'  then 'Germany'
                 when trim(cntry) in('US','USA') then 'United States'
	             when trim(cntry) = '' or cntry is null then 'n/a'
	             else trim(cntry) 
            end cntry--normalization and handle missing or blank country codes
        from bronze.erp_loc_a101
        set @end_time = getdate()
        print'Data Load to  silver.erp_loc_a101 :' + cast(datediff(second, @start_time, @end_time) as varchar)


        --loading silver.erp_px_cat_g1v2
        set @start_time = getdate()
        print '>> Truncating table: silver.erp_px_cat_g1v2';
        Truncate table silver.erp_px_cat_g1v2
        print '>> Inserting Data Into: silver.erp_px_cat_g1v2';
        insert into silver.erp_px_cat_g1v2
        (
            id,
            cat,
            subcat,
            maintenance
            )

        select 
            id,
            cat,
            subcat,
            maintenance
        from bronze.erp_px_cat_g1v2
        set @end_time = getdate()
        print'Data Load to  silver.erp_px_cat_g1v2 : ' + cast(datediff(second, @start_time, @end_time) as varchar)


        set @batch_end_time = getdate()
        print '-------------------------------------------------';
        print 'loading sliver layer is completed';
        print '<<Total time to load the data in silver layer : ' + cast(datediff(second,@batch_start_time , @batch_end_time) as varchar);
        print '-------------------------------------------------';

    end try
    begin catch
        print'<<Error occuring during loading the data to silver layer';
        print 'error message' + error_message();
        print 'error number' + cast(error_number() as varchar(10));
    end catch
end



