#Imports
import datetime
from datetime import date, timedelta
import sys
import pyodbc
import unicodecsv as csv
import xlsxwriter
from xlsxwriter.utility import xl_rowcol_to_cell
import pandas as pd 
import numpy as np

import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.base import MIMEBase
from email.mime.text import MIMEText
from email import encoders
# Tagnet
tagserver = 'masked-server.example.local' 
tagdatabase = 'tagnet' 
tagusername = 'masked_user' 
tagpassword = '********'

# SQL Variables
fromdate = date.today() - timedelta(1)
todate =  date.today()
sqlprocedure = "tagnet_Parker_SPNCustomerInvoiceDetails4"
#sqlparams  =custid #[custid, fromdate, todate]
sql= '''
DECLARE   @PartnerID varchar(8000) = null
DECLARE   @Username varchar(30) = NULL

BEGIN
    -- SET NOCOUNT ON added to prevent extra result sets from
    -- interfering with SELECT statements.
    SET NOCOUNT ON;
    DECLARE @IsShipper int;

    SET @IsShipper = (
    SELECT COUNT(*)
    FROM tagnet_User2Shipper
    WHERE UserName = @Username AND ShipperName <> ' '
);
    if @IsShipper > 0
BEGIN
        -- Insert statements for procedure here
        if(@PartnerID IN (263, 9263, 999, 29))
   BEGIN
            SELECT
                partners.PartnerName AS [Customer Name]
, headers.DateAdded AS [Registration Date]
,headers.PartnerPrimaryOrderID AS [Tracking Number]
--, tracking.number as [Tracking Number]
-- , headers.DateAdded
,  (select top 1 vp.PUActualArrive) as [Pickup Date]
, (select top 1 ((CASE WHEN vp.DLActualArrive IS NULL then ob2.MovementDate ELSE vp.DLActualArrive END))) as [Onboard Date]
, doi.EventResourceDate as [Scheduled Delivery Date]
, (datediff(day, vp.DLActualArrive, getdate())) as [days]
-- , doi.DLActualArrive as [Delivery Date]
, (CASE
WHEN headers.ShipperName IN ('West Coast Distribution Center', 'Dan Daniel Distribution Center', 'Waco Distribution Center') THEN 'CONFIRMED'
WHEN oc.NoteCode IS NULL THEN 'PENDING' ELSE 'CONFIRMED' END) AsnStatus
, orders.ServiceProviderID
, orders.JobType
, orders.ServiceLevel
, (CASE
    WHEN orders.OrderState IN (14,10,22,13,82,23,53,32,50,19,83,72,44,84,45,46,47,55,48,4) THEN 'Email customer care'
    WHEN orders.OrderState IN (17,60, 12) THEN orders.OrderStatus
    --WHEN orders.OrderState IN (68,16,70,79) THEN 'Claim issues'
    WHEN orders.OrderState IN (9,5,7,20,54,73) THEN 'Delivery and approved'
    WHEN orders.OrderState IN (26) THEN 'Delivery attempted'
    WHEN orders.OrderState IN (1) THEN
(CASE
WHEN vp.PartnerPrimaryOrderID IS NULL
THEN 'Order Acknowledged'
ELSE 'In Linehaul Transit'
--Then 'In Linehaul Transit'
END)
    WHEN orders.OrderState IN (49,92,18,91,51,67,57,64,43,58,42,66,11,81,80,28,27,86,63,6,8,88) THEN 'Linehaul Transit'
    WHEN orders.OrderState IN (62) THEN 'N/A'
    WHEN orders.OrderState IN (40) THEN 'foo' /*Only show whats on delivery leg*/
WHEN orders.OrderState IN (37) THEN 'Ready for Pickup at Vendor'
WHEN orders.OrderState IN (85,61,2,24,15,36) THEN 'Ready to schedule'
WHEN orders.OrderState IN (3,34,35,33) THEN 'Scheduled for delivery'
WHEN orders.OrderState IN (39,71) THEN 'Vendor pickup is confirmed'
WHEN orders.OrderState IN (38,87,41) THEN 'Vendor pickup is scheduled'
        ELSE 'No Order State' 
        END) as Status
-- , orders.OrderStatus as State
, headers.ShipperName
, headers.Reference1 AS [Sales Order]
, headers.Reference2 AS [PO Number]
, orders.DLName AS [Consignee Name]
, orders.DLCity AS [Consignee City]
, orders.DLState AS [Consignee State]
, orders.DLZipcode AS [Consignee Zip]
, orders.DLPhone AS [Consignee Phone]
, orders.DLEmail AS [Consignee Email]
            FROM
                [dbo].[tagnet_AppointmentSPN_PartnerOrderHeaders] headers
                INNER JOIN
                [dbo].[tagnet_AppointmentSPN_Partners] partners
                ON
headers.PartnerID = partners.PartnerID
                INNER JOIN
                [dbo].[tagnet_AppointmentSPN_Orders] orders
                ON
orders.PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID
             /*   LEFT JOIN tagnet_AppointmentSPN_Orders vp
                ON
headers.PartnerPrimaryOrderID = vp.PartnerPrimaryOrderID
                    --AND vp.JobType  IN ('VENDOR_PICKUP','PICKUP')
                    AND vp.OrderState NOT IN (10, 50)
                    AND vp.DLActualArrive IS NOT NULL*/
                outer apply( select  top 1 * from dbo.tagnet_AppointmentSPN_Orders np
                where
                    headers.PartnerPrimaryOrderID = np.PartnerPrimaryOrderID
                    --AND vp.JobType  IN ('VENDOR_PICKUP','PICKUP')
                    AND np.OrderState NOT IN (10, 50)
                    AND np.DLActualArrive IS NOT NULL) as vp
                LEFT JOIN tagnet_AppointmentSPN_OrderNotes oc
                ON
headers.PartnerPrimaryOrderID = oc.PartnerPrimaryOrderID
                    AND oc.NoteCode = 'OC'

                LEFT JOIN tagnet_AppointmentDispatchSPN_OrderInfo doi on doi.JobRecID = orders.JobRecID
                    and doi.JobType = 'DELIVERY' AND doi.OrderState  IN (34, 3)
                OUTER APPLY (SELECT top 1 * FROM tagnet_AppointmentSPN_OrderMovementEvents WHERE JobRecID IN (SELECT JobRecID FROM tagnet_AppointmentSPN_Orders WHERE PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID AND MovementCode = 'SetOnboardScan')) ob2
                --outer apply (select top 1 max(PartnerprimaryorderID) as number from dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as head where head.PartnerprimaryorderID = orders.partnerprimaryorderID and head.PartnerID = orders.PartnerID ) Tracking
           
           WHERE
orders.OrderState NOT IN (5, 10, 50, 9, 7, 26, 82, 73, 13, 26, 54, 16)
                AND
                orders.Jobtype IN ('DELIVERY')
                AND
                ISNULL(orders.BillingStatusCode, '') = ''
                and doi.EventResourceDate is null
                and (datediff(day, vp.DLActualArrive, getdate())) > 20
                and headers.PartnerID in ('40')
                and orders.ServiceLevel not in ('Handling Fee', 'Return', 'Swap Out', 'Dock')
                AND
                -- (@PartnerID    IS NULL OR (headers.PartnerID = @PartnerID))
                
                (@PartnerID    IS NULL OR headers.PartnerID = @PartnerID OR headers.PartnerID IN (SELECT PartnerID
                FROM tagnet_User2Partner
                WHERE UserName = @Username))
                AND headers.ShipperName IN (
            SELECT ShipperName
                FROM tagnet_User2Shipper
                WHERE UserName = @Username
        )
        
        group by 
        partners.PartnerName,
        headers.DateAdded,
        vp.PUActualArrive,
        headers.PartnerPrimaryOrderID,
        --tracking.number,
        doi.EventResourceDate,
        orders.ServiceProviderID,
        orders.JobType,
        orders.ServiceLevel,
        headers.ShipperName,
        headers.Reference1,
        headers.Reference2,
        orders.DLName,
        orders.DLCity,
        orders.DLState,
        orders.DLZipcode,
        orders.DLPhone,
        orders.DLEmail,
        vp.DLActualArrive,
        ob2.MovementDate,
        orders.OrderState,
        orders.OrderStatus,
        oc.NoteCode,
        orders.PartnerPrimaryOrderID,
        vp.PartnerPrimaryOrderID
       
            ORDER BY DateAdded

    

            --having Status in('Linehaul Transit', 'In Linehaul Transit')
        END
   ELSE
    BEGIN
            SELECT distinct
                partners.PartnerName AS [Customer Name]
, headers.DateAdded AS [Registration Date]
,headers.PartnerPrimaryOrderID AS [Tracking Number]
--, tracking.number as [Tracking Number]
, (select top 1 vp.PUActualArrive) as [Pickup Date]
, (select top 1 ((CASE WHEN vp.DLActualArrive IS NULL then ob2.MovementDate ELSE vp.DLActualArrive END))) as [Onboard Date]
, doi.EventResourceDate as [Scheduled Delivery Date]
-- , doi.DLActualArrive as [Delivery Date]
-- , DATEDIFF(day,headers.DateAdded,getDate()) as 'Number Of Days'
, orders.ServiceProviderID
, orders.JobType
, orders.ServiceLevel
, (datediff(day, vp.DLActualArrive, getdate())) as [days]
, (CASE
        WHEN orders.OrderState IN (14,10,22,13,82,23,53,32,50,19,83,72,44,84,45,46,47,55,48,4) THEN 'Email customer care'
    WHEN orders.OrderState IN (17,60, 12) THEN orders.OrderStatus
    --WHEN orders.OrderState IN (68,16,70,79) THEN 'Claim issues'
    WHEN orders.OrderState IN (9,5,7,20,54,73) THEN 'Delivery and approved'
    WHEN orders.OrderState IN (26) THEN 'Delivery attempted'
    WHEN orders.OrderState IN (1) THEN
(CASE
WHEN vp.PartnerPrimaryOrderID IS NULL
THEN 'Order Acknowledged'
ELSE 'In Linehaul Transit'
--then 'In Linehaul Transit'
END)
    WHEN orders.OrderState IN (49,92,18,91,51,67,57,64,43,58,42,66,11,81,80,28,27,86,63,6,8,88) THEN 'Linehaul Transit'
    WHEN orders.OrderState IN (62) THEN 'N/A'
    WHEN orders.OrderState IN (40) THEN 'foo' /*Only show whats on delivery leg*/
WHEN orders.OrderState IN (37) THEN 'Ready for Pickup at Vendor'
WHEN orders.OrderState IN (85,61,2,24,15,36) THEN 'Ready to schedule'
WHEN orders.OrderState IN (3,34,35,33) THEN 'Scheduled for delivery'
WHEN orders.OrderState IN (39,71) THEN 'Vendor pickup is confirmed'
WHEN orders.OrderState IN (38,87,41) THEN 'Vendor pickup is scheduled'
        ELSE 'No Order State' END) as Status
         --end) as Status
-- , orders.OrderStatus as State
, headers.ShipperName
, headers.Reference1 AS [Sales Order]
, headers.Reference2 AS [PO Number]
, orders.DLName AS [Consignee Name]
, orders.DLCity AS [Consignee City]
, orders.DLState AS [Consignee State]
, orders.DLZipcode AS [Consignee Zip]
, orders.DLPhone AS [Consignee Phone]
, orders.DLEmail AS [Consignee Email]
            FROM
                [dbo].[tagnet_AppointmentSPN_PartnerOrderHeaders] headers
                INNER JOIN
                [dbo].[tagnet_AppointmentSPN_Partners] partners
                ON
headers.PartnerID = partners.PartnerID
                INNER JOIN
                [dbo].[tagnet_AppointmentSPN_Orders] orders
                ON
orders.PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID
             /*   LEFT JOIN tagnet_AppointmentSPN_Orders vp
                ON
headers.PartnerPrimaryOrderID = vp.PartnerPrimaryOrderID
                    --AND vp.JobType  IN ('VENDOR_PICKUP','PICKUP')
                    AND vp.OrderState NOT IN (10, 50)
                    AND vp.DLActualArrive IS NOT NULL*/
                outer apply( select  top 1 * from dbo.tagnet_AppointmentSPN_Orders np
                where
                    headers.PartnerPrimaryOrderID = np.PartnerPrimaryOrderID
                    --AND vp.JobType  IN ('VENDOR_PICKUP','PICKUP')
                    AND np.OrderState NOT IN (10, 50)
                    AND np.DLActualArrive IS NOT NULL) as vp
                LEFT JOIN tagnet_AppointmentDispatchSPN_OrderInfo doi on doi.JobRecID = orders.JobRecID
                    and doi.JobType = 'DELIVERY' AND doi.OrderState  IN (34, 3)
                    OUTER APPLY (SELECT top 1 * FROM tagnet_AppointmentSPN_OrderMovementEvents WHERE JobRecID IN (SELECT JobRecID FROM tagnet_AppointmentSPN_Orders WHERE PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID AND MovementCode = 'SetOnboardScan')) ob2
                    --outer apply (select top 1 max(PartnerprimaryorderID) as number from dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as head where head.PartnerprimaryorderID = orders.partnerprimaryorderID and head.PartnerID = orders.PartnerID ) Tracking
           
           WHERE
orders.OrderState NOT IN (5, 10, 50, 9, 7, 26, 82, 73, 13, 26, 54, 16)
                AND
                orders.Jobtype IN ('DELIVERY')
                AND
                ISNULL(orders.BillingStatusCode, '') = ''
                AND
                -- (@PartnerID    IS NULL OR (headers.PartnerID = @PartnerID))
                 doi.EventResourceDate is null
                and (datediff(day, vp.DLActualArrive, getdate())) > 20
                and headers.PartnerID in ('40')
                and orders.ServiceLevel not in ('Handling Fee', 'Return', 'Swap Out', 'Dock')

                 and
                (@PartnerID    IS NULL OR headers.PartnerID = @PartnerID OR headers.PartnerID IN (SELECT PartnerID
                FROM tagnet_User2Partner
                WHERE UserName = @Username))
                AND headers.ShipperName IN (
            SELECT ShipperName
                FROM tagnet_User2Shipper
                WHERE UserName = @Username
        )
    
            group by 
        partners.PartnerName,
        headers.DateAdded,
        vp.PUActualArrive,
        headers.PartnerPrimaryOrderID,
        doi.EventResourceDate,
        orders.ServiceProviderID,
        orders.JobType,
        orders.ServiceLevel,
        headers.ShipperName,
        headers.Reference1,
        headers.Reference2,
        --tracking.number,
        orders.DLName,
        orders.DLCity,
        orders.DLState,
        orders.DLZipcode,
        orders.DLPhone,
        orders.DLEmail,
        vp.DLActualArrive,
        ob2.MovementDate,
        orders.OrderState,
        orders.OrderStatus,
        --oc.NoteCode,
        orders.PartnerPrimaryOrderID,
        vp.PartnerPrimaryOrderID


            ORDER BY DateAdded
            --having status in('Linehaul Transit', 'In Linehaul Transit')
        END

    END
ELSE
BEGIN
        -- Insert statements for procedure here
        if(@PartnerID IN (263, 9263, 999, 29))
   BEGIN
            SELECT distinct
                partners.PartnerName AS [Customer Name]
, headers.DateAdded AS [Registration Date]
,headers.PartnerPrimaryOrderID AS [Tracking Number]
--, tracking.number as [Tracking Number]
, (select top 1 vp.PUActualArrive) as [Pickup Date]
, (select top 1 ((CASE WHEN vp.DLActualArrive IS NULL then ob2.MovementDate ELSE vp.DLActualArrive END))) as [Onboard Date]
, doi.EventResourceDate as [Scheduled Delivery Date]
-- , doi.DLActualArrive as [Delivery Date]
, (CASE
WHEN headers.ShipperName IN ('West Coast Distribution Center', 'Dan Daniel Distribution Center', 'Waco Distribution Center') THEN 'CONFIRMED'
WHEN oc.NoteCode IS NULL THEN 'PENDING' ELSE 'CONFIRMED' END) AsnStatus
-- , DATEDIFF(day,headers.DateAdded,getDate()) as 'Number Of Days'
, orders.ServiceProviderID
, orders.JobType
, orders.ServiceLevel
, (datediff(day, vp.DLActualArrive, getdate())) as [days]
, (CASE
       WHEN orders.OrderState IN (14,10,22,13,82,23,53,32,50,19,83,72,44,84,45,46,47,55,48,4) THEN 'Email customer care'
    WHEN orders.OrderState IN (17,60, 12) THEN orders.OrderStatus
    --WHEN orders.OrderState IN (68,16,70,79) THEN 'Claim issues'
    WHEN orders.OrderState IN (9,5,7,20,54,73) THEN 'Delivery and approved'
    WHEN orders.OrderState IN (26) THEN 'Delivery attempted'
    WHEN orders.OrderState IN (1) THEN
(CASE
WHEN vp.PartnerPrimaryOrderID IS NULL
THEN 'Order Acknowledged'
ELSE 'In Linehaul Transit'
--Then 'In Linehaul Transit'
END)
    WHEN orders.OrderState IN (49,92,18,91,51,67,57,64,43,58,42,66,11,81,80,28,27,86,63,6,8,88) THEN 'Linehaul Transit'
    WHEN orders.OrderState IN (62) THEN 'N/A'
    WHEN orders.OrderState IN (40) THEN 'foo' /*Only show whats on delivery leg*/
WHEN orders.OrderState IN (37) THEN 'Ready for Pickup at Vendor'
WHEN orders.OrderState IN (85,61,2,24,15,36) THEN 'Ready to schedule'
WHEN orders.OrderState IN (3,34,35,33) THEN 'Scheduled for delivery'
WHEN orders.OrderState IN (39,71) THEN 'Vendor pickup is confirmed'
WHEN orders.OrderState IN (38,87,41) THEN 'Vendor pickup is scheduled'
        ELSE 'No Order State' END) as Status
        --end) as Status
-- , orders.OrderStatus as State
, headers.ShipperName
, headers.Reference1 AS [Sales Order]
, headers.Reference2 AS [PO Number]
, orders.DLName AS [Consignee Name]
, orders.DLCity AS [Consignee City]
, orders.DLState AS [Consignee State]
, orders.DLZipcode AS [Consignee Zip]
, orders.DLPhone AS [Consignee Phone]
, orders.DLEmail AS [Consignee Email]
            FROM
                [dbo].[tagnet_AppointmentSPN_PartnerOrderHeaders] headers
                INNER JOIN
                [dbo].[tagnet_AppointmentSPN_Partners] partners
                ON
headers.PartnerID = partners.PartnerID
                INNER JOIN
                [dbo].[tagnet_AppointmentSPN_Orders] orders
                ON
orders.PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID
             /*   LEFT JOIN tagnet_AppointmentSPN_Orders vp
                ON
headers.PartnerPrimaryOrderID = vp.PartnerPrimaryOrderID
                    --AND vp.JobType  IN ('VENDOR_PICKUP','PICKUP')
                    AND vp.OrderState NOT IN (10, 50)
                    AND vp.DLActualArrive IS NOT NULL*/
                outer apply( select  top 1 * from dbo.tagnet_AppointmentSPN_Orders np
                where
                    headers.PartnerPrimaryOrderID = np.PartnerPrimaryOrderID
                    --AND vp.JobType  IN ('VENDOR_PICKUP','PICKUP')
                    AND np.OrderState NOT IN (10, 50)
                    AND np.DLActualArrive IS NOT NULL) as vp
                LEFT JOIN tagnet_AppointmentSPN_OrderNotes oc
                ON
headers.PartnerPrimaryOrderID = oc.PartnerPrimaryOrderID
                    AND oc.NoteCode = 'OC'
                LEFT JOIN tagnet_AppointmentDispatchSPN_OrderInfo doi on doi.JobRecID = orders.JobRecID
                    and doi.JobType = 'DELIVERY' AND doi.OrderState  IN (34, 3)
                    OUTER APPLY (SELECT top 1 * FROM tagnet_AppointmentSPN_OrderMovementEvents WHERE JobRecID IN (SELECT JobRecID FROM tagnet_AppointmentSPN_Orders WHERE PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID AND MovementCode = 'SetOnboardScan')) ob2
                    --outer apply (select top 1 max(PartnerprimaryorderID) as number from dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as head where head.PartnerprimaryorderID = orders.partnerprimaryorderID and head.PartnerID = orders.PartnerID ) Tracking
           
           WHERE
orders.OrderState NOT IN (5, 10, 50, 9, 7, 26, 82, 73, 13, 26, 54, 16)
                AND
                orders.Jobtype IN ('DELIVERY')
                AND
                ISNULL(orders.BillingStatusCode, '') = ''
                AND
                (@PartnerID    IS NULL OR (headers.PartnerID = @PartnerID) OR (headers.PartnerID IN (SELECT PartnerID FROM tagnet_User2Partner
                WHERE UserName = @Username)))
                and 
                doi.EventResourceDate is null
                and (datediff(day, vp.DLActualArrive, getdate())) > 20
                and headers.PartnerID in ('40')
                and orders.ServiceLevel not in ('Handling Fee', 'Return', 'Swap Out', 'Dock')
                
    

            group by 
        partners.PartnerName,
        headers.DateAdded,
        vp.PUActualArrive,
        headers.PartnerPrimaryOrderID,
        doi.EventResourceDate,
        orders.ServiceProviderID,
        orders.JobType,
        orders.ServiceLevel,
        headers.ShipperName,
        headers.Reference1,
        headers.Reference2,
        --tracking.number,
        orders.DLName,
        orders.DLCity,
        orders.DLState,
        orders.DLZipcode,
        orders.DLPhone,
        orders.DLEmail,
        vp.DLActualArrive,
        ob2.MovementDate,
        orders.OrderState,
        orders.OrderStatus,
        oc.NoteCode,
        orders.PartnerPrimaryOrderID,
        vp.PartnerPrimaryOrderID



            ORDER BY DateAdded
            --having status in('Linehaul Transit', 'In Linehaul Transit')
        END
        ELSE
        BEGIN
            SELECT distinct
                partners.PartnerName AS [Customer Name]
, headers.DateAdded AS [Registration Date]
,headers.PartnerPrimaryOrderID AS [Tracking Number]
--, tracking.number as [Tracking Number]
, (select top 1 vp.PUActualArrive) as [Pickup Date]
, (select top 1 ((CASE WHEN vp.DLActualArrive IS NULL then ob2.MovementDate ELSE vp.DLActualArrive END))) as [Onboard Date]
, doi.EventResourceDate as [Scheduled Delivery Date]
-- , doi.DLActualArrive as [Delivery Date]
-- , DATEDIFF(day,headers.DateAdded,getDate()) as 'Number Of Days'
, orders.ServiceProviderID
, orders.JobType
, orders.ServiceLevel
, (datediff(day, vp.DLActualArrive, getdate())) as [days]
, (CASE
       WHEN orders.OrderState IN (14,10,22,13,82,23,53,32,50,19,83,72,44,84,45,46,47,55,48,4) THEN 'Email customer care'
    WHEN orders.OrderState IN (17,60, 12) THEN orders.OrderStatus
    --WHEN orders.OrderState IN (68,16,70,79) THEN 'Claim issues'
    WHEN orders.OrderState IN (9,5,7,20,54,73) THEN 'Delivery and approved'
    WHEN orders.OrderState IN (26) THEN 'Delivery attempted'
    WHEN orders.OrderState IN (1) THEN
(CASE
WHEN vp.PartnerPrimaryOrderID IS NULL
THEN 'Order Acknowledged'
ELSE 'In Linehaul Transit'
--then 'In Linehaul Transit'
END)
    WHEN orders.OrderState IN (49,92,18,91,51,67,57,64,43,58,42,66,11,81,80,28,27,86,63,6,8,88) THEN 'Linehaul Transit'
    WHEN orders.OrderState IN (62) THEN 'N/A'
    WHEN orders.OrderState IN (40) THEN 'foo' /*Only show whats on delivery leg*/
WHEN orders.OrderState IN (37) THEN 'Ready for Pickup at Vendor'
WHEN orders.OrderState IN (85,61,2,24,15,36) THEN 'Ready to schedule'
WHEN orders.OrderState IN (3,34,35,33) THEN 'Scheduled for delivery'
WHEN orders.OrderState IN (39,71) THEN 'Vendor pickup is confirmed'
WHEN orders.OrderState IN (38,87,41) THEN 'Vendor pickup is scheduled'
        ELSE 'No Order State' END) as Status
        -- end) as status
-- , orders.OrderStatus as State
, headers.ShipperName
, headers.Reference1 AS [Sales Order]
, headers.Reference2 AS [PO Number]
, orders.DLName AS [Consignee Name]
, orders.DLCity AS [Consignee City]
, orders.DLState AS [Consignee State]
, orders.DLZipcode AS [Consignee Zip]
, orders.DLPhone AS [Consignee Phone]
, orders.DLEmail AS [Consignee Email]
            FROM
                [dbo].[tagnet_AppointmentSPN_PartnerOrderHeaders] headers
                INNER JOIN
                [dbo].[tagnet_AppointmentSPN_Partners] partners
                ON
headers.PartnerID = partners.PartnerID
                INNER JOIN
                [dbo].[tagnet_AppointmentSPN_Orders] orders
                ON
orders.PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID
             /*   LEFT JOIN tagnet_AppointmentSPN_Orders vp
                ON
headers.PartnerPrimaryOrderID = vp.PartnerPrimaryOrderID
                    --AND vp.JobType  IN ('VENDOR_PICKUP','PICKUP')
                    AND vp.OrderState NOT IN (10, 50)
                    AND vp.DLActualArrive IS NOT NULL*/
                outer apply( select  top 1 * from dbo.tagnet_AppointmentSPN_Orders np
                where
                    headers.PartnerPrimaryOrderID = np.PartnerPrimaryOrderID
                    --AND vp.JobType  IN ('VENDOR_PICKUP','PICKUP')
                    AND np.OrderState NOT IN (10, 50)
                    AND np.DLActualArrive IS NOT NULL) as vp
              LEFT JOIN tagnet_AppointmentDispatchSPN_OrderInfo doi on doi.JobRecID = orders.JobRecID
                    and doi.JobType = 'DELIVERY' AND doi.OrderState  IN (34, 3)
                    OUTER APPLY (SELECT top 1 * FROM tagnet_AppointmentSPN_OrderMovementEvents WHERE JobRecID IN (SELECT JobRecID FROM tagnet_AppointmentSPN_Orders WHERE PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID AND MovementCode = 'SetOnboardScan')) ob2
                    --outer apply (select top 1 max(PartnerprimaryorderID) as number from dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as head where head.PartnerprimaryorderID = orders.partnerprimaryorderID and head.PartnerID = orders.PartnerID ) Tracking
           
           WHERE
orders.OrderState NOT IN (5, 10, 50, 9, 7, 26, 82, 73, 13, 26, 54, 16)
                AND
                orders.Jobtype IN ('DELIVERY')
                AND
                ISNULL(orders.BillingStatusCode, '') = ''
                AND
                (@PartnerID    IS NULL OR (headers.PartnerID = @PartnerID) OR (headers.PartnerID IN (SELECT PartnerID FROM tagnet_User2Partner
                WHERE UserName = @Username)))
                and doi.EventResourceDate is null

                and (datediff(day, vp.DLActualArrive, getdate())) > 20
                and headers.PartnerID in ('40')
                and orders.ServiceLevel not in ('Handling Fee', 'Return', 'Swap Out', 'Dock')

        group by 
        partners.PartnerName,
        headers.DateAdded,
        vp.PUActualArrive,
        headers.PartnerPrimaryOrderID,
        doi.EventResourceDate,
        orders.ServiceProviderID,
        orders.JobType,
        --tracking.number,
        orders.ServiceLevel,
        headers.ShipperName,
        headers.Reference1,
        headers.Reference2,
        orders.DLName,
        orders.DLCity,
        orders.DLState,
        orders.DLZipcode,
        orders.DLPhone,
        orders.DLEmail,
        vp.DLActualArrive,
        ob2.MovementDate,
        orders.OrderState,
        orders.OrderStatus,
        --oc.NoteCode,
        orders.PartnerPrimaryOrderID,
        vp.PartnerPrimaryOrderID
                
                
            ORDER BY DateAdded
          --having status in('Linehaul Transit', 'In Linehaul Transit')
        END
    END

END



'''

# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'
#Date Variables 
today = date.today()
yesterday = today - timedelta(days=1)
#eightdaysago = yesterday - timedelta(days=6)

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_6d686e@example.com'
recipients = ['user_17a4fe@example.com', 'user_f374a7@example.com', 'user_a988d9@example.com']
subject = "FP Tracking Report "
tabname = "Data"
body = " "
attachmentname = subject+'.xlsx'

class TagnetData:
	def __init__(self, server, database, username, password, sqlprocedure):
		self.server = server
		self.database = database
		self.username = username
		self.password = password
		self.sqlprocedure = sqlprocedure
		#self.params = params

	def StoredProcedure2Csv(self):
		cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER=' +
			self.server + ';DATABASE=' + self.database + ';UID=' + self.username + ';PWD=' + self.password)
		cursor = cnxn.cursor()
		cursor.execute(sql) 
		columns = [column[0] for column in cursor.description]
		rows = cursor.fetchall()
		cursor.close()

		my_file = open(csvfile, 'wb')
		wr = csv.writer(my_file, dialect='excel')
		wr.writerow(columns)

		if not rows:
			sys.exit()
		else:
			for row in rows:
				wr.writerow(row)

		return csvfile

class Email:
	def __init__(self, smtp, port, fromaddr , recipients , subject , body , attachmentname):
		self.smtp = smtp
		self.port = port
		self.fromaddr = fromaddr
		self.recipients = recipients
		self.subject = subject
		self.body = body
		self.attachmentname = attachmentname

	def Email_data(self):
	    msg = MIMEMultipart()
	    msg['From'] = fromaddr
	    msg['To'] = ', '.join(recipients)
	    msg['Subject'] = subject
	    
	    part = MIMEBase('application', 'octet-stream')
	    part.set_payload(open(excelfile, 'rb').read())
	    encoders.encode_base64(part)
	    part.add_header('Content-Disposition', 'attachment; filename='+attachmentname)
	    msg.attach(part)
	    msg.attach(MIMEText(body, 'plain'))

	    server = smtplib.SMTP(smtp, port)
	    text = msg.as_string()
	    server.sendmail(fromaddr, recipients, text)
	    server.quit()

class XlsxWriter:
	def __init__(self, csvfile, excelfile):
		self.csvfile = csvfile
		self.excelfile = excelfile

	def Excel(self):
		workbook  = xlsxwriter.Workbook(excelfile)
		workbook.close()
		writer = pd.ExcelWriter(excelfile, engine='xlsxwriter', datetime_format='mm/dd/yyyy hh:mm:ss', date_format='mm/dd/yyyy')
		workbook = writer.book

		format1 = workbook.add_format({'num_format': '0.00', 'bold': False})
		format2 = workbook.add_format({'num_format': 'mm/dd/yyyy'})
		format3 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'center', 'border':False})
		format4 = workbook.add_format({'num_format': '0', 'bold': False})
		format5 = workbook.add_format({'num_format': '$#,##0.00', 'bold': False})

		df = pd.read_csv(csvfile, encoding='utf-8')

		df2 = df[['Customer Name','Registration Date','Tracking Number','Pickup Date', 'Onboard Date', 'Scheduled Delivery Date', 'ServiceProviderID', 'JobType', 'ServiceLevel', 'days', 'Status', 'ShipperName', 'Sales Order', 'PO Number', 'Consignee Name', 'Consignee City', 'Consignee State', 'Consignee Zip', 'Consignee Phone', 'Consignee Email']]

		xd= ['Linehaul Transit', 'In Linehaul Transit']


		df2 = df2[df2['Status'].isin(xd)]

		df2.to_excel(writer, sheet_name=tabname, index=False, header=False, startrow=1)

		#Excel Formatting
		worksheet = writer.sheets[tabname]
		for col_num, value in enumerate(df.columns.values):
			worksheet.write(0, col_num, value, format3)
		worksheet.set_column('A:T', 25)
		worksheet.set_column('U:AA', 22.5, format5)
		#worksheet.set_column('V:X', 12.5)


		writer.save()

def Main():
	x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sqlprocedure)
	x.StoredProcedure2Csv()

	y = XlsxWriter(csvfile, excelfile)
	y.Excel()

	z = Email(smtp, port, fromaddr , recipients , subject , body , attachmentname)
	z.Email_data()

Main()