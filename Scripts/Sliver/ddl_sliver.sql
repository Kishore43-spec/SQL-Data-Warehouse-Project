 /*


========================================================
DDL Script: Create sliver Tables
========================================================
script purpose:
This scrip create the tables in the 'sliver' schema, dropping the exiting table if they already exist.
Run these script to re-defined the DDL structure of 'sliver' Tables. 


*/
		
		
		print'---------------------------------------';
		print 'creating crm tables';
		print '---------------------------------------';

		if object_id('sliver.crm_cust_info','U') is not null
		drop table sliver.crm_cust_info
		Begin
		create table sliver.crm_cust_info(
			cst_id               int,
			cst_key              varchar(50),
			cst_firstname        varchar(50),
			cst_lastname         varchar(50),
			cst_marital_status   varchar(50),
			cst_gndr             varchar(50),
			cst_create_date      date,
			dwh_create_date      datetime2 default getdate()
		)
		end


		if object_id('sliver.crm_pdf_info','U') is not null
		drop table sliver.crm_pdf_info
		Begin
			create table sliver.crm_pdf_info(
			prd_id          int,
			cat_id          varchar(50),
			prd_key         varchar(50),
			prd_nm          varchar(50),
			prd_cost        int,
			prd_line        varchar(50),
			prd_start_dt    date,
			prd_end_dt      date,
			dwh_create_date datetime2 default getdate()
			)
		end

		if OBJECT_ID('sliver.crm_sales_details','U') is not null
		drop table sliver.crm_sales_details
		begin
		create table sliver.crm_sales_details
		(
			sls_ord_num     varchar(50),
			sls_prd_key      varchar(50),
			sls_cst_id       int,
			sls_order_dt     date,
			sls_ship_dt      date,
			sls_due_dt       date,
			sls_sales        int,
			sls_quantity     int,
			sls_price        int,
			dwh_create_date  datetime2 default getdate()

		)
		end

		print'---------------------------------------';
		print 'Creating erp tables';
		print '---------------------------------------';



		--erp tables 
		if object_id('sliver.erp_cust_az12','U') is not null
		drop table sliver.erp_cust_az12
		begin
		create table sliver.erp_cust_az12
		(
			cid             varchar(50),
			bdate           date,
			gen             varchar(50),
			dwh_create_date datetime2 default getdate()
		)
		end

		if object_id('sliver.erp_loc_a101','U') is not null
		drop table sliver.erp_loc_a101
		Begin
		create table sliver.erp_loc_a101
		(
			cid             varchar(50),
			cntry           varchar(50),
			dwh_create_date datetime2 default getdate()
		)
		end

		if OBJECT_ID('sliver.erp_px_cat_g1v2','U') is not null
		drop table sliver.erp_px_cat_g1v2
		begin
		create table sliver.erp_px_cat_g1v2
		(
			id              varchar(50),
			cat             varchar(50),
			subcat          varchar(50),
			maintain        varchar(50),
			dwh_create_date datetime2 default getdate()
		)
		end
