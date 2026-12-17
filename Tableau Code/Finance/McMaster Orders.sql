-- Custom SQL extracted from Tableau workbook: McMaster Orders
-- Project: Finance   Workbook ID: 058e279f-3605-45c7-8b66-edfcba00454e
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (CopsReportingDb) | Custom SQL query: Custom SQL Query =====
SELECT
	o.driver1 as IdpNumber
	,o.control_no as ControlNumber
    
    --,o.pickup_req_arrive_datetime as OrderDate
    ,o.customer_type as CustomerType
	,o.customer_no as CustomerNumber
   -- ,o.customer_reference as Reference
    ,isnull(isnull(o.actual_miles, o.rate_miles), 0) actual_miles
    
   -- ,o.bill_to_customer_name as CustomerName
   -- ,o.service_type as ServiceType
   -- ,isnull(st.service_description, st.service_long_name) as ServiceTypeName
    
  -- ,o.pickup_act_arrive_datetime as PickupActualArrive
    --,o.pickup_act_depart_datetime as PickupActualDepart
    --,o.deliver_act_arrive_datetime as DeliverActualArrive
    --,o.deliver_act_depart_datetime as DeliverActualDepart
	,o.deliver_act_arrive_datetime as DeliverDate
   -- ,o.order_status_code as OrderStatus
--ActualPOD
   , CASE WHEN jc.IDPCost = 0 AND osbd.Charges01D1 << 0 THEN osbd.Charges01D1
            WHEN jc.IsNegotiated = 0 AND osbd.Charges01D1 >> 0 AND o.customer_type = 'M' and jc.IDPDriverNumber NOT IN (8500, 5257) THEN (osbd.Charges01D1 + osbd.Charges02D1 + osbd.Charges03D1 + osbd.Charges04D1 + osbd.Charges05D1 + osbd.Charges06D1)
	       ELSE jc.IDPCost
	  END Cost
    ,(case when o.order_status_code NOT IN ('C','S') AND (o.no_bill_order IS NULL OR o.no_bill_order != 'Y') THEN dbo.tagnet_SumCOPSRevenue(o.no_bill_order, o.rate_bucket1, o.rate_bucket2, o.rate_bucket3, o.rate_bucket4, o.rate_bucket5, o.rate_bucket6, o.rate_bucket7, o.rate_bucket8, o.rate_bucket9, o.rate_bucket10, o.rate_bucket11) else 0 end) as Revenue
   -- ,(case when o.order_status_code NOT IN ('C','S') AND (o.no_bill_order IS NULL OR o.no_bill_order != 'Y') THEN dbo.tagnet_SumCOPSRevenue(o.no_bill_order, o.rate_bucket1, o.rate_bucket2, o.rate_bucket3, o.rate_bucket4, o.rate_bucket5, o.rate_bucket6, o.rate_bucket7, o.rate_bucket8, o.rate_bucket9, o.rate_bucket10, o.rate_bucket11) else 0 end) as Revenue
	--,jc.COPSQuoteRateRevenue as Revenue
	--,(case when o.order_status_code NOT IN ('C','S') AND (o.no_bill_order IS NULL OR o.no_bill_order != 'Y') THEN (o.rate_bucket1 + o.rate_bucket2 + o.rate_bucket3 + o.rate_bucket4 + o.rate_bucket5 + o.rate_bucket6 + o.rate_bucket7 + o.rate_bucket8 + o.rate_bucket9 + o.rate_bucket10 + o.rate_bucket11) else 0 end) as Revenue2
	--,jc.IDPCost as Cost
	
	
	
	
	
	--,jc.COPSQuoteRateRevenue as Revenue
    --,(case when o.order_status_code NOT IN ('C','S') AND (o.no_bill_order IS NULL OR o.no_bill_order != 'Y') THEN (o.rate_bucket1 + o.rate_bucket2 + o.rate_bucket3 + o.rate_bucket4 + o.rate_bucket5 + o.rate_bucket6 + o.rate_bucket7 + o.rate_bucket8 + o.rate_bucket9 + o.rate_bucket10 + o.rate_bucket11) else 0 end) as Revenue2
    --,jc.IDPCost as Cost
   
   -- ,isnull(jc.IsNegotiated, 0) as IsNegotiated
   -- ,isnull(jc.IsRated,0) as IsRated
   -- ,isnull(jc.IsDelivered,0) as IsDelivered
   -- ,brand.customer_type_description as BrandNameLong
   -- ,dbo.tagnet_CalcDriverPercent(jc.IDPCost,jc.COPSQuoteRateRevenue) as DriverPercent
    
FROM cops_reporting.orders o
    INNER JOIN cops_reporting.service_types st
        ON o.system_no = st.system_no AND o.company_no = st.company_no AND o.service_type = st.service_type
    INNER JOIN cops_reporting.customer_type_codes brand
        ON o.system_no = brand.system_no AND o.company_no = brand.company_no AND o.customer_type = brand.customer_type_code
    LEFT OUTER JOIN [tagnet].[dbo].[tagnet_JobCosting_ControlNumbers] jc ON o.company_no = jc.CompanyNumber 
                                                                                     AND o.control_no = jc.ControlNumber
    INNER JOIN [tagnet].[dbo].[tagnet_OrderAndSettlementBothDrivers] osbd ON jc.CompanyNumber = osbd.CompanyNumber 
                                                                                      AND jc.ControlNumber = osbd.ControlNumber


    join [tagnet].[dbo].[tagnet_COPS_OrderFile] ofi on ofi.ControlNumber = o.control_no and ofi.CompanyNumber = o.company_no
    /*LEFT JOIN [tagnet].dbo.tagnet_AppointmentSPN_JobRecID2COPSControlNumber jrc
ON o.control_no = jrc.COPSControlNumber AND o.company_no = jrc.COPSCompanyNumber

LEFT JOIN [tagnet].dbo.tagnet_AppointmentSPN_orders ord
ON jrc.JobRecID = ord.JobRecID*/


WHERE o.system_no = 1
    AND o.order_status_code <<>> 'C'
    AND brand.customer_type_description NOT IN('TAG', 'DEC EXPRESS')
    --AND o.pickup_req_arrive_datetime >>= '2023-01-01'
    AND o.deliver_act_arrive_datetime >>= <[Parameters].[Parameter 1]>
   AND o.deliver_act_arrive_datetime << = <[Parameters].[Parameter 2]>
    --AND ofi.HIInvoiceDate >>= '2023-01-01'
    --AND ofi.HIInvoiceDate <<= getdate()-1
        --AND o.pickup_req_arrive_datetime >>= '2023-08-31'
    --AND o.pickup_req_arrive_datetime <<= '2023-09-07'
    --AND o.company_no = COALESCE(@companyNumber, o.company_no) 
	--and o.control_no = '3171637'
    --AND o.customer_type = 'M' 
    AND o.customer_no in ('82000', '75440', '76750', '90260')

