# Untitled-1.py
import datetime
import pyodbc
from typing import List, Dict, Any

def query_sql_server_for_orders(partner_ids: List[str]) -> List[Dict[str, Any]]:
    if not partner_ids:
        raise ValueError("partner_ids cannot be empty")
    placeholders = ",".join("?" for _ in partner_ids)

    server = 'masked-server.example.local'
    database = 'tagnet'
    username = 'masked_user'
    password = '********'
 
    cnxn = pyodbc.connect(
            'DRIVER={ODBC Driver 17 for SQL Server};'
            f'SERVER={server};DATABASE={database};UID={username};PWD={password}',
            timeout=0,
            autocommit=True
        )

 
    sql = f'''
   SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

Select
Partners.PartnerName,
Headers.ShipperName,
CASE WHEN Ref.Reference Is NULL THEN Headers.ShipperName
ELSE Ref.Reference END [Customer],
Orders.PartnerPrimaryOrderID,
ld.Zipcode,
ul.zipcode,
UL.state,
Headers.DateAdded,
ISNULL(onbscan.onb, MAX(VP.puActualArrive)) as [Onboard],
MAX(ConfirmedDL.lastdl) as [Delivered],
CASE WHEN COUNT(DISTINCT returnservice.partnerprimaryorderid) > 0 THEN 'TRUE' ELSE 'FALSE' END AS [Return],
CASE WHEN COUNT(ld.ServiceProviderID) > 0 THEN 'TRUE' ELSE 'FALSE' END AS [Final Mile?]
FROM dbo.tagnet_appointmentSPN_Orders as Orders

INNER JOIN dbo.tagnet_AppointmentSPN_Partners as Partners
ON Partners.PartnerID = Orders.PartnerID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as Headers
ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, PUActualArrive
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'vendor_pickup'
AND OrderStatus !='Canceled/Ignore') as VP
ON VP.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN ( SELECT PartnerPrimaryOrderID, ReferenceType, Reference
FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences
WHERE ReferenceType = 'TG') as Ref
ON Orders.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) lastdl
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore'
AND Orderstatus IN('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed','Orginal Return','LINEHAUL_RETURN')
GROUP BY PartnerPrimaryOrderID) as ConfirmedDL
ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, DLZipcode, OrderStatus
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore') as DLstate
ON DLstate.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON
onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT origin.partnerprimaryorderid, origin.AddressType, origin.Name, origin.City, origin.State, origin.Zipcode, spn.ServiceProviderID, origin.Address1
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints origin
LEFT JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = LEFT(origin.Name, 5)
WHERE Addresstype = 'LD') as LD
ON headers.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'UL') as UL
ON headers.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, OrderStatus, servicelevel
FROM dbo.tagnet_appointmentSPN_Orders
WHERE ServiceLevel = 'return'
AND Orderstate NOT IN (10,50,82)
) as returnservice
ON returnservice.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
WHERE OrderState NOT IN (10,50,82)
AND Dateadded >= DATEADD(DAY, -365, GETDATE())
and orders.PartnerID in({placeholders})
GROUP BY
Partners.PartnerName,
Headers.ShipperName,
ld.Zipcode,
ul.zipcode,
UL.state,
Ref.Reference,
Orders.PartnerPrimaryOrderID,
Orders.PartnerID,
Headers.DateAdded,
onbscan.onb,
ConfirmedDL.lastdl
ORDER BY Headers.DateAdded DESC
'''
    cur = cnxn.cursor()
    cur.execute(sql, partner_ids)
        # Advance through any non-query result sets (e.g., DROP/CREATE/INSERT) until we find a SELECT
    while cur.description is None:
        if not cur.nextset():
            print('No result set with rows found')
            return []
    cols = [desc[0] for desc in cur.description] if cur.description else []
    results = cur.fetchall()
    cur.close()
    cnxn.close()
    return [dict(zip(cols, row)) for row in results]


# Example usage:
if __name__ == "__main__":
    conn_str = (
        "DRIVER={ODBC Driver 17 for SQL Server};"
        "SERVER=your_server;DATABASE=your_db;UID=your_user;PWD=your_password;"
    )
    partner_ids = ['213','208','209','212','210','211','272','355','274','553']

    rows = query_sql_server_for_orders(partner_ids)
    for r in rows:
        print(r)