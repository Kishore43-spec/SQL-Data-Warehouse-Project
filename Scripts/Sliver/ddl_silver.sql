 /*


========================================================
DDL Script: Create sliver Tables
========================================================
script purpose:
This scrip create the tables in the 'sliver' schema, dropping the exiting table if they already exist.
Run these script to re-defined the DDL structure of 'sliver' Tables. 


*/
		

if object_id('silver.crm_cust_info','u') is not null
	drop table silver.crm_cust_info;
go

create table silver.crm_cust_info
(
	cst_id               int,
	cst_key             nvarchar(50),
	cst_firstname       nvarchar(50),
	cst_lastename       nvarchar(50),
	cst_material_status nvarchar(50),
	cst_gndr            nvarchar(50),
	cst_create_date     date,
	dwh_create_date     datetime2 default getdate()
);
go


if object_id('silver.crm_prd_info','u') is not null
	drop table silver.crm_prd_info;
go

create table silver.crm_prd_info
(
	prd_id       int,
	cat_id       nvarchar(50),
	prd_key      nvarchar(50),
	prd_nm       nvarchar(50),
	prd_cost     int,
	prd_line     nvarchar(50),
	prd_start_dt date,
	prd_end_dt   date,
	dwh_create_date     datetime2 default getdate()
);
go

if object_id('silver.crm_sales_details','u') is not null
	drop table silver.crm_sales_details;
go
create table silver.crm_sales_details
(
	sls_ord_num  nvarchar(50),
	sls_prd_key  nvarchar(50),
	sls_cust_id  int,
	sls_ord_dt   date,
	sls_ship_dt  date,
	sls_due_dt   date,
	sls_sales    int,
	sls_quantity int,
	sls_price    int,
	dwh_create_date     datetime2 default getdate()
);
go

--now create the erp tables to load the source raw data 
if object_id('silver.erp_cust_az12','u') is not null
	drop table silver.erp_cust_az12;
go
create table silver.erp_cust_az12
(
	cid   nvarchar(50),
	bdate date,
	gen   nvarchar(50),
	dwh_create_date     datetime2 default getdate()
);
go

if object_id('silver.erp_loc_a101','u') is not null
	drop table silver.erp_loc_a101;
go
create table silver.erp_loc_a101
(
	cid   nvarchar(50),
	cntry nvarchar(50),
	dwh_create_date     datetime2 default getdate()
);
go

if object_id('silver.erp_px_cat_g1v2','u') is not null
	drop table silver.erp_px_cat_g1v2;
go
create table silver.erp_px_cat_g1v2
(
	id          nvarchar(50),
	cat         nvarchar(50),
	subcat      nvarchar(50),
	maintenance nvarchar(50),
	dwh_create_date     datetime2 default getdate()
)
go

