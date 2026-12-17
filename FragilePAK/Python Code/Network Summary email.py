import xlwings as xw
import os
from datetime import date, datetime
import time
from datetime import timedelta

def ProcessNetworkSummaryForToday(filepath: str):
    app = xw.App(visible=False, add_book=False)
    app.display_alerts = False
    app.screen_updating = False

    wb = app.books.open(filepath)
    ws = wb.sheets["Daily-Summary"]
    c1_value = ws.range("C1").value
    if isinstance(c1_value, datetime):
        c1_value = c1_value.date()
    delta = date.today() - c1_value
    print(delta)
    for i in range(delta.days - 1):
        print(i)
    wb = app.books.open(filepath)
    ws = wb.sheets["Daily-Summary"]
    ws.range("C:C").insert(shift="right")
    ws.range("D:D").copy(ws.range("C:C"))
    #ws.range("D255:D329").value = ws.range("D255:D329").value
    ws.range("D256:D330").copy()
    ws.range("D256:D330").paste(paste='values')
    print ('Adding one column to Daily onboards ')

    ws = wb.sheets["Daily-Onboards"]
    ws.range("C:C").insert(shift="right")
    ws.range("D:D").copy(ws.range("C:C"))
    print ('Refreshing data from SQL Server ')
    wb.api.RefreshAll()
    print ('waiting for 5 minutes for the queries to complete' )
    app.api.CalculateUntilAsyncQueriesDone()
    time.sleep(400)
    while app.api.CalculationState != 0:  # 0 = xlDone
        print ('sleeping for 5 seconds' )
        time.sleep(5)

    
    if date.today().weekday() == 0:  #   (Monday=0)
        print ('Adding Two More columns to Daily Summary ')
        ws = wb.sheets["Daily-Summary"]
        ws.range("C:C").insert(shift="right")
        ws.range("D:D").copy(ws.range("C:C"))
        #ws.range("D255:D329").value = ws.range("D255:D329").value
        ws.range("D256:D330").copy()
        ws.range("D256:D330").paste(paste='values')
    
        ws.range("C:C").insert(shift="right")
        ws.range("D:D").copy(ws.range("C:C"))
        #ws.range("D255:D329").value = ws.range("D255:D329").value
        ws.range("D256:D330").copy()
        ws.range("D256:D330").paste(paste='values')
    
        print('Copying Monday formulas L8:M14 -> E8:F14')
        ws.range("L8:M14").api.Copy()
        ws.range("E8").api.PasteSpecial(Paste=-4123)  # xlPasteFormulas

        print ('Adding Two More columns to Daily onboards ')
        ws = wb.sheets["Daily-Onboards"]
        ws.range("C:C").insert(shift="right")
        ws.range("D:D").copy(ws.range("C:C"))
        #ws.range("D16:D198").value = ws.range("D16:D198").value
        ws.range("C:C").insert(shift="right")
        ws.range("D:D").copy(ws.range("C:C"))
        #ws.range("D16:D198").value = ws.range("D16:D198").value
        print('Copying Monday formulas L8:M14 -> E8:F14')
        ws.range("L8:M14").api.Copy()
        ws.range("E8").api.PasteSpecial(Paste=-4123)  # xlPasteFormulas
        print ('Adding one column to weekly Summary ')
        ws = wb.sheets["Weekly-Summary"]
        ws.range("D:D").insert(shift="right")
        ws.range("E:E").copy(ws.range("D:D"))
        ws.range("E:E").copy()
        ws.range("E:E").paste(paste='values')
        print ('Adding one column to weekly onboards ')
        ws = wb.sheets["Weekly-Onboards"]
        ws.range("D:D").insert(shift="right")
        ws.range("E:E").copy(ws.range("D:D"))
        ws.range("E:E").copy()
        ws.range("E:E").paste(paste='values')
        
    #Refresh data from SQL Server 
#    wb = app.books.open(filepath)
  
    folder, filename = os.path.split(filepath)
    #new_path = os.path.join(folder, f"BKP {filename}")
    #wb.save(new_path)

    today = date.today()
    date_str = today.strftime('%m.%d.%y')
    new_path = rf"C:\Users\user\Documents\FragilePAK\Daily Emails\Network Summary Daily\Network Summary {date_str} Formulas.xlsx"
    wb.save(new_path)
    new_path = rf"C:\Users\user\Documents\FragilePAK\Daily Emails\Network Summary Daily\Network Summary {date_str} Final.xlsx"
    wb.save(new_path)
    wb.close()
    app.quit()

if date.today().weekday() == 0:  # Monday
    delta_days = 3
else:
    delta_days = 1

yesterday = date.today() - timedelta(days=delta_days)
date_str = yesterday.strftime('%m.%d.%y')
filepath = rf"C:\Users\user\Documents\FragilePAK\Daily Emails\Network Summary Daily\Network Summary {date_str} Formulas.xlsx"

ProcessNetworkSummaryForToday(filepath)

# Path to your file
today = date.today()
date_str = today.strftime('%m.%d.%y')
new_path = rf"C:\Users\user\Documents\FragilePAK\Daily Emails\Network Summary Daily\Network Summary {date_str} Final.xlsx"

# Sheets to process
target_sheets = [
    "Daily-Summary",
    "Daily-Onboards",
    "Weekly-Summary",
    "Weekly-Onboards",
    "Snapshot"
]
 
# Sheets to delete
delete_sheets = [
    "Network Summary Data",
    "Order Details",
    "Resource",
    "Scheduling (2)",
    "Deliveries",
    "Deliveries (2)"
]

# Open workbook
with xw.App(visible=False) as app:  # invisible Excel instance
    wb = app.books.open(new_path)
    for sheet_name in target_sheets:
        try:
            sht = wb.sheets[sheet_name]
            used_range = sht.used_range
            # Copy values only (removes formulas)
            used_range.value = used_range.value
            print(f"Formulas removed from sheet: {sheet_name}")
        except Exception as e:
            print(f"Error processing {sheet_name}: {e}")
      # Delete unwanted sheets
    for sheet_name in delete_sheets:
        try:
            wb.sheets[sheet_name].delete()
            print(f"Deleted sheet: {sheet_name}")
        except Exception as e:
            print(f"Error deleting {sheet_name}: {e}")
    # Save changes
    wb.save()
    wb.close()
