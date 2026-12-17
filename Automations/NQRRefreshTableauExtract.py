import tableauserverclient as TSC
import time

# === CONFIGURATION ===
server_url = 'https://us-west-2b.online.tableau.com/'
site_id = 'fragilepaktableau'
token_name = 'NQR'
token_secret = '********'
flow_id = '962cf2a6-a944-483f-a6fc-cb1c9c7991e9'
workbook_id = '0b688d5c-7ce8-47be-a8a8-995d9166e897'  # NQR Dashboard

def refresh_prep_flow():
    print("Starting Prep flow refresh...")

    tableau_auth = TSC.PersonalAccessTokenAuth(token_name, token_secret, site_id)
    server = TSC.Server(server_url)
    server.version = '3.21'

    try:
        with server.auth.sign_in(tableau_auth):
            print("Authenticated with Tableau Cloud")

            # === Trigger flow refresh ===
            print("Triggering flow refresh...")
            
            # Get the flow item
            flow_item = server.flows.get_by_id(flow_id)
            print("Flow Name: " + flow_item.name)
            
            # Trigger refresh
            job_item = server.flows.refresh(flow_item)
            print("Refresh triggered! Job ID: " + job_item.id)
            
            # === Wait for completion with robust status checking ===
            print("Waiting for flow refresh to complete...")
            timeout = 30 * 60  # 30 minutes
            start_time = time.time()
            poll_count = 0

            while time.time() - start_time < timeout:
                poll_count += 1
                current_job = server.jobs.get_by_id(job_item.id)
                
                # === ROBUST STATUS CHECKING ===
                status = None
                finish_code = None
                
                # Try multiple possible status attributes
                if hasattr(current_job, 'finish_code') and current_job.finish_code is not None:
                    finish_code = current_job.finish_code
                    status = "Finish Code: " + str(finish_code)
                elif hasattr(current_job, 'status') and current_job.status is not None:
                    status = current_job.status
                elif hasattr(current_job, 'job_status') and current_job.job_status is not None:
                    status = current_job.job_status
                
                # Get progress if available
                progress = getattr(current_job, "progress", "Unknown")
                
                print("Poll #" + str(poll_count) + " | Progress: " + str(progress) + " | Status: " + str(status))
                
                # === CHECK COMPLETION CONDITIONS ===
                # Check by finish_code
                if finish_code is not None:
                    if finish_code == 0 or finish_code == '0':
                        print("Flow refresh completed successfully!")
                        return True
                    elif finish_code == 1 or finish_code == '1':
                        print("Flow refresh failed!")
                        return False
                    elif finish_code == 2 or finish_code == '2':
                        print("Flow refresh was cancelled.")
                        return False
                
                # Check by status text (backup method)
                if status and any(complete_term in str(status).lower() for complete_term in ['success', 'completed', 'failed', 'error', 'cancelled']):
                    if any(success_term in str(status).lower() for success_term in ['success', 'completed']):
                        print("Flow refresh completed successfully!")
                        return True
                    else:
                        print("Flow refresh ended with status: " + str(status))
                        return False

                # Check if job is no longer in pending/running state
                if status and any(running_term in str(status).lower() for running_term in ['pending', 'running', 'inprogress', '-1']):
                    # Still running, continue waiting
                    pass
                elif status is None:
                    # Can't determine status, continue waiting
                    pass
                else:
                    # Unknown status, assume still running
                    pass

                time.sleep(30)  # Check every 30 seconds

            print("Timeout reached - refresh may still be running")
            return False

    except TSC.ServerResponseError as e:
        if "already be running" in str(e):
            print("Flow is already running. Try again in a few minutes.")
        else:
            print("Server error: " + str(e))
        return False
    except Exception as e:
        print("Error: " + str(e))
        return False

def refresh_workbook():
    print("Starting workbook refresh...")
    
    tableau_auth = TSC.PersonalAccessTokenAuth(token_name, token_secret, site_id)
    server = TSC.Server(server_url)
    server.version = '3.21'

    try:
        with server.auth.sign_in(tableau_auth):
            print("Authenticated with Tableau Cloud for workbook refresh")
            
            # Get the workbook item
            workbook_item = server.workbooks.get_by_id(workbook_id)
            print("Workbook Name: " + workbook_item.name)
            
            # Trigger workbook refresh
            job_item = server.workbooks.refresh(workbook_item)
            print("Workbook refresh triggered! Job ID: " + job_item.id)
            
            # Wait for workbook refresh completion
            print("Waiting for workbook refresh to complete...")
            timeout = 15 * 60  # 15 minutes for workbook refresh
            start_time = time.time()
            poll_count = 0

            while time.time() - start_time < timeout:
                poll_count += 1
                current_job = server.jobs.get_by_id(job_item.id)
                
                # Status checking for workbook job
                status = None
                finish_code = None
                
                if hasattr(current_job, 'finish_code') and current_job.finish_code is not None:
                    finish_code = current_job.finish_code
                    status = "Finish Code: " + str(finish_code)
                elif hasattr(current_job, 'status') and current_job.status is not None:
                    status = current_job.status
                
                progress = getattr(current_job, "progress", "Unknown")
                print("Workbook Poll #" + str(poll_count) + " | Progress: " + str(progress) + " | Status: " + str(status))
                
                # Check completion
                if finish_code is not None:
                    if finish_code == 0 or finish_code == '0':
                        print("Workbook refresh completed successfully!")
                        return True
                    elif finish_code == 1 or finish_code == '1':
                        print("Workbook refresh failed!")
                        return False
                    elif finish_code == 2 or finish_code == '2':
                        print("Workbook refresh was cancelled.")
                        return False
                
                if status and any(complete_term in str(status).lower() for complete_term in ['success', 'completed', 'failed', 'error', 'cancelled']):
                    if any(success_term in str(status).lower() for success_term in ['success', 'completed']):
                        print("Workbook refresh completed successfully!")
                        return True
                    else:
                        print("Workbook refresh ended with status: " + str(status))
                        return False

                time.sleep(30)

            print("Workbook refresh timeout reached")
            return False

    except Exception as e:
        print("Workbook refresh error: " + str(e))
        return False

# === MAIN EXECUTION ===
print("=== Starting Tableau Refresh Process ===")
print("Step 1: Refreshing Flow...")

# First refresh the flow
flow_success = refresh_prep_flow()

if flow_success:
    print("Flow refresh successful. Proceeding to workbook refresh.")
    print("Step 2: Refreshing Workbook...")
    
    # Only refresh workbook if flow was successful
    workbook_success = refresh_workbook()
    
    if workbook_success:
        print("SUCCESS: Both flow and workbook refreshes completed successfully!")
    else:
        print("FAILED: Flow refresh succeeded but workbook refresh failed.")
else:
    print("FAILED: Flow refresh did not complete successfully. Workbook refresh will not be triggered.")

print("=== Process Complete ===")