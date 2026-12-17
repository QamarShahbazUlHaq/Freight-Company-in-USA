using System;
using System.Collections;
using System.ComponentModel;
using System.Security.Principal;
using System.Web.Security;
using System.Data;
using System.Data.SqlClient;
using System.Drawing;
using System.Web;
using System.Web.SessionState;
using System.Web.UI;
using System.Web.UI.WebControls;
using System.Web.UI.HtmlControls;
using TechMonkeyDesign.TAGNET.Db;
using System.Configuration;
using System.Net.Mail;
using System.Text.RegularExpressions;
using System.Text;
using DataModel.tagnet.Model;
using System.Collections.Generic;
using System.Linq;
using System.Data.Entity.Core.Objects;
using Microsoft.Reporting.WebForms.Internal.Soap.ReportingServices2005.Execution;
using TechMonkeyDesign;
using TagnetRepository.Factories;
using System.Web.Services;
using tagnet.Api;

namespace tagnet
{
	/// <summary>
	/// </summary>
	public partial class AppointmentDispatchSPN_RouteScheduling : tagnet.TmdPageClass
	{
		#region Members

		protected string _dgSort;
		//protected tagnet.Controls.SPNDispatchMonthView SPNDispatchMonthView1;
		//protected tagnet.Controls.SPNDispatchWeekView SPNDispatchWeekView1;
		protected System.Web.UI.WebControls.Table Table2;
		protected string _dgSortDirection;
		
		#endregion


		#region Properties
		protected String DgSort
		{
			get { return _dgSort; }
			set
			{
				_dgSort = value;
				ViewState["DgSort"] = _dgSort;
			}
		}

		protected String DgSortDirection
		{
			get { return _dgSortDirection; }
			set
			{
				_dgSortDirection = value;
				ViewState["DgSortDirection"] = _dgSortDirection;
			}
		}
		#endregion


		#region Page Load
		protected void Page_Load(object sender, System.EventArgs e)
		{
            string pagePermission = GetUserPermission();

			// Handle July 4th confirmation postbacks
			if (Page.IsPostBack)
			{
				string eventTarget = Request["__EVENTTARGET"];
				string eventArgument = Request["__EVENTARGUMENT"];
				
				if (!string.IsNullOrEmpty(eventArgument) && 
					(eventArgument.StartsWith("ConfirmJuly4thWeek_") || eventArgument.StartsWith("ConfirmJuly4thMonth_")))
				{
					// Extract date from the event argument
					string dateStr = eventArgument.Substring(eventArgument.LastIndexOf('_') + 1);
					DateTime eventDate = DateTime.Parse(dateStr);
					
					// Proceed directly to resource creation
					this.pnlCalView.Visible = false;
					this.pnlResourceDetailView.Visible = true;
					this.pnlAuditLog.Visible = true;
					gvAuditLog.Visible = false;
					btnShowHideAuditLog.Text = "Show Audit Log";
					StartNewResource(eventDate);
					return;
				}
			}

			// Register for the Page Error Event
			this.Error += new System.EventHandler(this.Page_Error);
			// Register for the other critical events
			this._jobsGrid.SortCommand +=new DataGridSortCommandEventHandler(_jobsGrid_SortCommand);
			this._jobsGrid.PageIndexChanged +=new DataGridPageChangedEventHandler(_jobsGrid_PageIndexChanged);
			this._jobsGrid.ItemCreated += new DataGridItemEventHandler(_jobsGrid_ItemCreated);
			this._jobsGrid.PreRender +=new EventHandler(_jobsGrid_PreRender);
			
			this.SPNDispatchMonthView1.ResourceSelected +=new CommandEventHandler(SPNDispatchMonthView1_ResourceSelected);
			this.SPNDispatchMonthView1.DateSelected += new EventHandler(SPNDispatchMonthView1_DateSelected);
			this.SPNDispatchMonthView1.AddResourceClicked +=new CommandEventHandler(SPNDispatchMonthView1_AddResourceClicked);
			this.SPNDispatchMonthView1.ShowCheckBoxes = true;
			
			this.SPNDispatchWeekView1.ResourceSelected += new CommandEventHandler(SPNDispatchWeekView1_ResourceSelected);
			this.SPNDispatchWeekView1.DateSelected +=new EventHandler(SPNDispatchWeekView1_DateSelected);
			this.SPNDispatchWeekView1.AddResourceClicked += new CommandEventHandler(SPNDispatchWeekView1_AddResourceClicked);
            SPNDispatchWeekView1.WeekAdvanceClicked += SPNDispatchWeekView1_WeekAdvanceClicked;
            SPNDispatchWeekView1.WeekRetreatClicked += SPNDispatchWeekView1_WeekRetreatClicked;
			this.SPNDispatchWeekView1.ShowCheckBoxes = true;
			
			// Set or Load the ViewState for _dgSort
			if (ViewState["DgSort"] != null)
				_dgSort = (string)ViewState["DgSort"];
			else
				_dgSort = "VehicleLoadOrder";
			//Set or Load the Viewstate for _dgSortDirection
			if (ViewState["DgSortDirection"] != null)
				_dgSortDirection = (string)ViewState["DgSortDirection"];
			else
				_dgSortDirection = "Asc";

			//Set or Load the Filter From and To Dates
			if (!IsPostBack)
			{
				this.pnlResourceDetailView.Visible = false;
			    this.pnlAuditLog.Visible = false;

			} // if !IsPostBack for Filter

			if (!IsPostBack)
			{
				// First Load, the Calendar view is hidden. We'll show it the first time someone filters to their criteria
				this.SPNDispatchMonthView1.Visible = false;
				this.SPNDispatchWeekView1.Visible = false;
				this.pnlBulkActions.Visible = false;
				this.txtFilterFromDate.Text = DateTime.Today.ToString("MM/dd/yyyy");
				using (TAGNET db = new TAGNET())
				{
					LoadRegions(db);
					LoadFilterLists(db);
                    
				} // using db

				if (Request["resource"] != null && Request["resource"].Length > 0)
				{

					try
					{
						this.pnlCalView.Visible = false;
						this.pnlResourceDetailView.Visible = true;
					    this.pnlAuditLog.Visible = true;
						this.LoadResource(new Guid(Request["Resource"]));
					}
					catch (Exception ex)
					{
						this.TAGNET_PageTop1.ShowErrorMessage("Could not load resource: " + ex.Message);
					}

				} // resource specified

                gvAuditLog.Visible = false;
                btnShowHideAuditLog.Text = "Show Audit Log";
			    

            }

            if (pagePermission == "R")
            {
                btnBulkCopy.Enabled = false;
                btnDetailSave.Enabled = false;
                btnBulkEditAssign.Enabled = false;
                btnBulkEditLocked.Enabled = false;
                btnDetailCopyResourceCopy.Enabled = false;
                btnDetailResetSortOrder.Enabled = false;
                btnReschedule.Enabled = false;
                btnUnschedule.Enabled = false;
            }


		}

        protected void btnShowHideAuditLog_Click(object sender, EventArgs e)
        {
            if (!gvAuditLog.Visible)
            {
                gvAuditLog.Visible = true;
                btnShowHideAuditLog.Text = "Hide Audit Log";
                GetAuditLog();
            }
            else
            {
                gvAuditLog.Visible = false;
                btnShowHideAuditLog.Text = "Show Audit Log";
            }
        }

        private void GetAuditLog()
        {
            if (lblSelectedResourceID.Text != string.Empty)
            {
                using (TAGNET db = new TAGNET())
                {
                    DataTable dt = db.tagnet_AppointmentSPN_AuditLogCollection.GetAsDataTable(
                        string.Format("JobRecID = '{0}'", lblSelectedResourceID.Text),
                        "LogDate"
                        );
                    gvAuditLog.DataSource = dt;
                    gvAuditLog.DataBind();
                }
            }
            else
            {
                gvAuditLog.DataSource = null;
                gvAuditLog.DataBind();
            }
        }

	    //protected void btnShowHideRDAuditLog_Click(object sender, EventArgs e)
	    //{
	    //    if (!gvRDAuditLog.Visible)
	    //    {
	    //        gvRDAuditLog.Visible = true;
	    //        btnShowHideRDAuditLog.Text = "Hide RD Audit Log";
	    //        GetRDAuditLog();
	    //    }
	    //    else
	    //    {
	    //        gvRDAuditLog.Visible = false;
	    //        btnShowHideRDAuditLog.Text = "Show RD Audit Log";
	    //    }
	    //}

	    //private void GetRDAuditLog()
	    //{
	    //    if (lblSelectedResourceID.Text == string.Empty)
	    //    {
	    //        using (TAGNET db = new TAGNET())
	    //        {
                    

	    //            DataTable dt = db.tagnet_AppointmentSPN_AuditLogCollection.GetAsDataTable(
	    //                string.Format("LogCode = '{0}' and LogDate > Getdate() - 30", "Resource Delete"),
	    //                "LogDate"
	    //            );
	    //            gvRDAuditLog.DataSource = dt;
	    //            gvRDAuditLog.DataBind();
	    //        }
	    //    }
	    //    else
	    //    {
	    //        gvRDAuditLog.DataSource = null;
	    //        gvRDAuditLog.DataBind();
	    //    }
	    //}

        private void LoadDrivers(TAGNET db, string serviceProviderID)
        {
            listDetailDriverUsername.Items.Clear();
            listDetailCopyDriver.Items.Clear();

            SqlCommand cmd = new SqlCommand("exec tagnet_AppointmentDispatchSPN_GetActiveUsersWithIDP @serviceProviderID", (SqlConnection)db.Connection);
            if (db.Connection.State != ConnectionState.Open) db.Connection.Open();
            cmd.Parameters.AddWithValue("@serviceProviderID", serviceProviderID);
            SqlDataAdapter da = new SqlDataAdapter(cmd);
            DataTable dt = new DataTable();
            da.Fill(dt);

            if (dt != null && dt.Rows.Count > 0)
            {
                listDetailDriverUsername.Enabled = true;
                listDetailCopyDriver.Enabled = true;
                listDetailDriverUsername.Items.Add(new ListItem("Choose a Driver",""));
                listDetailCopyDriver.Items.Add(new ListItem("Choose a Driver", ""));
                foreach (DataRow dr in dt.Rows)
                {
                    listDetailDriverUsername.Items.Add(new ListItem(string.Format("{0}", dr["SPNDriverName"]), string.Format("{0}", dr["Username"])));
                    listDetailCopyDriver.Items.Add(new ListItem(string.Format("{0}", dr["SPNDriverName"]), string.Format("{0}", dr["Username"])));
                }
            }
            else
            {
                listDetailDriverUsername.Items.Add(new ListItem("You do not have any active drivers assigned at this time.",""));
                listDetailDriverUsername.Enabled = false;
                listDetailCopyDriver.Items.Add(new ListItem("You do not have any active drivers assigned at this time.", ""));
                listDetailCopyDriver.Enabled = false;
            }
        }

        private void SPNDispatchWeekView1_WeekAdvanceClicked(object sender, EventArgs e)
        {
            try
            {
                DateTime filterDate = DateTime.Parse(txtFilterFromDate.Text);
                txtFilterFromDate.Text = filterDate.AddDays(7).ToString("M/d/yyyy");
            }
            catch { }
        }

        private void SPNDispatchWeekView1_WeekRetreatClicked(object sender, EventArgs e)
        {
            try
            {
                DateTime filterDate = DateTime.Parse(txtFilterFromDate.Text);
                txtFilterFromDate.Text = filterDate.AddDays(-7).ToString("M/d/yyyy");
            }
            catch { }
        }

        #endregion


        #region Methods


        private void btnLoadData_Click(object sender, System.EventArgs e)
		{
			_jobsGrid.CurrentPageIndex = 0;
			SetCalendarFilter();
		}

#pragma warning disable CS0246 // The type or namespace name 'TAGNET' could not be found (are you missing a using directive or an assembly reference?)
		private void LoadFilterLists(TAGNET db)
#pragma warning restore CS0246 // The type or namespace name 'TAGNET' could not be found (are you missing a using directive or an assembly reference?)
		{


            tagnet_UserSPN2ServiceProviderIDRow[] spnIDs = null;
			tagnet_UsersRow user = db.tagnet_UsersCollection.GetByPrimaryKey(Page.User.Identity.Name);
			if (user.UserClass == "SPN")
            {
                spnIDs = db.tagnet_UserSPN2ServiceProviderIDCollection.GetAsArray(string.Format("Username = '{0}'", user.UserName), "ServiceProviderID");
                if (spnIDs != null && spnIDs.Length > 0)
                {
                    System.Text.StringBuilder sSPs = new System.Text.StringBuilder();
                    foreach (tagnet_UserSPN2ServiceProviderIDRow spnID in spnIDs)
                    {
                        sSPs.AppendFormat("{0}\n", spnID.ServiceProviderID);
                    }
                    lblFilterSPNList.Text = sSPs.ToString();
                }
            }

			
			this.listFilterRoutes.Items.Clear();
			tagnet_Geo_RoutesSPNRow[] routes = null;
            if (spnIDs != null && spnIDs.Length > 0)
            {
                System.Text.StringBuilder sSPs = new System.Text.StringBuilder();
                foreach (tagnet_UserSPN2ServiceProviderIDRow spnID in spnIDs)
                {
                    if (sSPs.Length > 0) sSPs.Append(", ");
                    sSPs.AppendFormat("'{0}'", spnID.ServiceProviderID);
                }

                routes = db.tagnet_Geo_RoutesSPNCollection.GetAsArray(string.Format("ServiceProviderID IN ({0})", sSPs.ToString()), "Region, RouteID");
            }
            else
            {
                routes = db.tagnet_Geo_RoutesSPNCollection.GetAsArray(string.Empty, "Region, RouteID");
            }

            if (routes == null || routes.Length == 0)
			{
				this.listFilterRoutes.Items.Add(new ListItem("No Routes Defined", "NONE"));
				this.listFilterRoutes.Enabled = false;
			}
			else
			{
				this.listFilterRoutes.Enabled = true;
				foreach (tagnet_Geo_RoutesSPNRow route in routes) this.listFilterRoutes.Items.Add(new ListItem(route.Region + " / " + route.RouteID, route.Region + "|" + route.RouteID));
			}

			this.listFilterWarehouses.Items.Clear();
			this.listDetailWarehouse.Items.Clear();
			tagnet_AppointmentSPN_ServiceProvidersRow[] warehouses = null;

            if (spnIDs != null && spnIDs.Length > 0)
            {
                System.Text.StringBuilder sSPs = new System.Text.StringBuilder();
                foreach (tagnet_UserSPN2ServiceProviderIDRow spnID in spnIDs)
                {
                    if (sSPs.Length > 0) sSPs.Append(", ");
                    sSPs.AppendFormat("'{0}'", spnID.ServiceProviderID);
                }

                warehouses = db.tagnet_AppointmentSPN_ServiceProvidersCollection.GetAsArray(string.Format("ServiceProviderID IN ({0})", sSPs.ToString()), "ServiceProviderID");
                
            }
            else
            {
                warehouses = db.tagnet_AppointmentSPN_ServiceProvidersCollection.GetAsArray(string.Empty, "ServiceProviderID");
            }


            if (warehouses == null || warehouses.Length == 0)
			{
				this.listFilterWarehouses.Enabled = false;
				this.listFilterWarehouses.Items.Add(new ListItem("No warehouses defined","NONE"));
				this.listDetailWarehouse.Enabled = false;
				this.listDetailWarehouse.Items.Add(new ListItem("No warehouses defined", "NONE"));
			}
			else
			{
				this.listFilterWarehouses.Enabled = true;
				this.listDetailWarehouse.Enabled = true;
				this.listDetailWarehouse.Items.Add(new ListItem("SELECT A WAREHOUSE", "NONE"));
				foreach (tagnet_AppointmentSPN_ServiceProvidersRow warehouse in warehouses) 
				{
					this.listFilterWarehouses.Items.Add(new ListItem(warehouse.ServiceProviderID + " - " + warehouse.SPShortName, warehouse.ServiceProviderID));
					this.listDetailWarehouse.Items.Add(new ListItem(warehouse.ServiceProviderID + " - " + warehouse.SPShortName, warehouse.ServiceProviderID));
				}
			}

			

		}

		

		#endregion
		

		#region DataGrid Methods (Load, Sort, Paging, Saving)

		protected void SwapDgSortDirection()
		{
			if (DgSortDirection != "Desc")
				DgSortDirection = "Desc";
			else
				DgSortDirection = "Asc";
		}

		

		/// <summary>
		/// This method is where all of the aggregate date is loaded. For the Detail Data, use the LoadDetailData method, which takes
		/// one DataRow object as a parameter from this method.
		/// </summary>
		/// <param name="editIndex">The row number of the row that is or is to become the edit row (0 based int)</param>
		private void LoadScheduledJobs(int editIndex)
		{
            gvAuditLog.Visible = false;
            btnShowHideAuditLog.Text = "Show Audit Log";
            if (this.lblSelectedResourceID.Text == null || this.lblSelectedResourceID.Text.Trim().Length == 0)
			{
				// we're only going to look for jobs associated with a selected resource.
				return;
			}

			try
			{
				this.panelJobSummary.Visible = true;

				using (TAGNET db = new TAGNET())
				{					
					int totalRows = 0;
					int startIndex = _jobsGrid.CurrentPageIndex * _jobsGrid.PageSize;
					int viewStateFirst = _jobsGrid.CurrentPageIndex * _jobsGrid.PageSize;
					int viewStateLast;
				
					// Because this table can be sorted many ways, we want to make sure its final sort is by a unique key
					string lastOrder = string.Empty;
					if (DgSort != null && DgSort.IndexOf("JobControlNumber") == -1) lastOrder = ", JobControlNumber";

                    //DataTable dt = db.tagnet_AppointmentDispatchSPN_OrderInfoCollection.GetAsDataTable(
                    //    string.Format("EventResourceID = '{0}'", this.lblSelectedResourceID.Text),
                    //    DgSort + " " + DgSortDirection + lastOrder,
                    //    startIndex,
                    //    _jobsGrid.PageSize,
                    //    ref totalRows);


                    string where = string.Format("EventResourceID = '{0}'", this.lblSelectedResourceID.Text);
                    string sort = DgSort + " " + DgSortDirection + lastOrder;
                    int length = _jobsGrid.PageSize;

                    string sqlCount = string.Format("SELECT Count(1) qty from tagnet_AppointmentDispatchSPN_OrderInfo WHERE {0}", where);
                    SqlConnection sqlConCount = (SqlConnection)db.Connection;
                    if (sqlConCount.State != ConnectionState.Open) sqlConCount.Open();
                    SqlCommand cmdCount = new SqlCommand(sqlCount, sqlConCount);
                    SqlDataAdapter daCount = new SqlDataAdapter(cmdCount);
                    DataTable jobsCount = new DataTable();
                    daCount.Fill(jobsCount);

                    totalRows = Convert.ToInt32(jobsCount.Rows[0]["qty"]);
                    if (sqlConCount.State == ConnectionState.Open) sqlConCount.Close();



                    string sql = string.Format("SELECT * from tagnet_AppointmentDispatchSPN_OrderInfo oinfo OUTER APPLY (SELECT TOP 1 poar.Reference TPLPRO FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences poar WHERE poar.ReferenceType = '3PL PRO' AND poar.PartnerID = oinfo.PartnerID AND poar.PartnerPrimaryOrderID = oinfo.PartnerPrimaryOrderID) TPLPRO WHERE {0} ORDER BY {1} OFFSET {2} ROWS FETCH NEXT {3} ROWS ONLY", where, sort, startIndex, length);
                    SqlConnection sqlCon = (SqlConnection)db.Connection;
                    if (sqlCon.State != ConnectionState.Open) sqlCon.Open();
                    SqlCommand cmd = new SqlCommand(sql, sqlCon);
                    SqlDataAdapter da = new SqlDataAdapter(cmd);
                    DataTable dt = new DataTable();
                    da.Fill(dt);

                    if (sqlCon.State == ConnectionState.Open) sqlCon.Close();

                    if (dt != null && dt.Rows.Count > 0)
					{
						dt.Columns.Add(new DataColumn("ControlNumberURL", typeof(string)));
						dt.Columns.Add(new DataColumn("DeliveryWindowFormatted", typeof(string)));
						dt.Columns.Add(new DataColumn("Icon"));

						string urlPrefix = "#";
						if (this.GetUserPermission("ASP.AppointmentSPN_OrderStatus_aspx").Equals("F") ||
							this.GetUserPermission("ASP.AppointmentSPN_OrderStatus_aspx").Equals("R"))
						{
							urlPrefix =  TechMonkeyDesign.Utility.GetApplicationPath(Request.ApplicationPath) + "AppointmentSPN_OrderStatus.aspx?show=detail";
						}
						

						foreach (DataRow row in dt.Rows)
						{
							row["ControlNumberURL"] = string.Format("{0}&pi={1}&ppoi={2}", urlPrefix, row["PartnerID"], row["PartnerPrimaryOrderID"]);

							row["DeliveryWindowFormatted"] = row["EventName"];

							var OrderNeedReschedule = false;

							string sqlNR = $"SELECT top 1 1 ShowClock, NoteID FROM tagnet_AppointmentSPN_OrderNotes WHERE PartnerID = {row["PartnerID"]} AND PartnerPrimaryOrderID = '{row["PartnerPrimaryOrderID"]}' AND NoteCode IN ('RH','SR','RI','WI','CC','ED','FM', 'TB')";
							SqlConnection sqlConNR = (SqlConnection)db.Connection;
							if (sqlConNR.State != ConnectionState.Open) sqlConNR.Open();
							SqlCommand cmdNR = new SqlCommand(sqlNR, sqlConNR);
							SqlDataAdapter daNR = new SqlDataAdapter(cmdNR);
							DataTable dtNR = new DataTable();
							daNR.Fill(dtNR);

							if (sqlConNR.State == ConnectionState.Open) sqlConNR.Close();

							if (dtNR != null && dtNR.Rows.Count > 0)
							{
								OrderNeedReschedule = true;
							}
							if (OrderNeedReschedule)
							{
								string sqlRescheduleCount = $"SELECT COUNT(*) AS ReschedulingCount FROM tagnet_AppointmentSPN_OrderNotes WHERE PartnerID = {row["PartnerID"]} AND PartnerPrimaryOrderID = '{row["PartnerPrimaryOrderID"]}' AND NoteCode IN ('RH','SR','RI','WI','CC','ED','FM', 'TB')";
								SqlConnection sqlConRC = (SqlConnection)db.Connection;
								if (sqlConRC.State != ConnectionState.Open) sqlConRC.Open();
								SqlCommand cmdRC = new SqlCommand(sqlRescheduleCount, sqlConRC);
								SqlDataAdapter daRC = new SqlDataAdapter(cmdRC);
								DataTable dtRC = new DataTable();
								daRC.Fill(dtRC);

								if (sqlConRC.State == ConnectionState.Open) sqlConRC.Close();
								var rescheduleCount = 0;
								try
								{
									rescheduleCount = int.Parse(dtRC.Rows[0]["ReschedulingCount"].ToString());

								}
								catch (Exception ex)
								{

								}


								row["Icon"] = "images/rescheduleClock.png";

								//If count = 2, use orange clock
								if(rescheduleCount == 2)
								{
									row["Icon"] = "images/rescheduleClockOrange.png";
								}
								if (rescheduleCount >= 3)
								{
									row["Icon"] = "images/rescheduleClockRed.png";
								}

								//If count = 3, use red clock
							}


						} // foreach row
					}
				
					if(_jobsGrid.AllowPaging)
						viewStateLast = Math.Min(viewStateFirst + _jobsGrid.PageSize, dt.Rows.Count);
					else
						viewStateLast = dt.Rows.Count;
									
					_jobsGrid.VirtualItemCount = totalRows;
					_jobsGrid.DataSource = dt;
					_jobsGrid.EditItemIndex = editIndex;
					_jobsGrid.DataBind();

					// only after we've confirmed that there's no jobs scheduled to this resource will we enable the delete resource button
					if (dt.Rows.Count > 0)
					{
						this.bntDeleteResource.Enabled = false;
						this.txtDetailEventDate.Enabled = false;
						this.listDetailEventWindow.Enabled = false;
						this.listDetailRegion.Enabled = false;
						this.listDetailWarehouse.Enabled = false;
						this.listDetailRoute.Enabled = false;
						//this.listDetailResourceType.Enabled = false;
					}
					else
					{
						this.bntDeleteResource.Enabled = true;
						this.txtDetailEventDate.Enabled = true;
						this.listDetailEventWindow.Enabled = true;
						this.listDetailRegion.Enabled = true;
						this.listDetailWarehouse.Enabled = true;
						this.listDetailRoute.Enabled = true;
						//this.listDetailResourceType.Enabled = true;
					}


                    string permissionLevel = this.GetUserPermission();
                    if (permissionLevel != "F")
                    {
                        // make sure normal users can not save changes to or delete resources
                        this.btnDetailSave.Enabled = false;
                        this.bntDeleteResource.Enabled = false;
                        this.btnDetailUpdateSortOrder.Enabled = false;
                    }

                } // using db
            }
			catch (Exception ex)
			{
				System.Diagnostics.Debug.WriteLine(ex.ToString());
				this.TAGNET_PageTop1.ShowErrorMessage(ex.Message);
			}
			
		}

		
		private void LoadWarehouses()
		{
			using (TAGNET db = new TAGNET())
			{
				this.listDetailWarehouse.Items.Clear();
                tagnet_AppointmentSPN_ServiceProvidersRow[] warehouses = db.tagnet_AppointmentSPN_ServiceProvidersCollection.GetAsArray("","ServiceProviderID");
				if (warehouses != null && warehouses.Length > 0)
				{
					this.listDetailWarehouse.Items.Add(new ListItem("SELECT A ServiceProvider", "NONE"));
					foreach (tagnet_AppointmentSPN_ServiceProvidersRow warehouse in warehouses)
					{
                        tagnet_AppointmentSPN_ServiceProvidersRow sp = db.tagnet_AppointmentSPN_ServiceProvidersCollection.GetByPrimaryKey(warehouse.ServiceProviderID);
                        if (sp != null)
    						this.listDetailWarehouse.Items.Add(new ListItem(warehouse.ServiceProviderID + " - " + sp.SPShortName, warehouse.ServiceProviderID));
					}
				}
			} // using db
		}

		

		

		

		

		private void _jobsGrid_SortCommand(object source, DataGridSortCommandEventArgs e)
		{
			if (e.SortExpression.Equals(DgSort))
				SwapDgSortDirection();
			else
				DgSortDirection = "Asc";

			DgSort = e.SortExpression;
			_jobsGrid.CurrentPageIndex = 0;
			this.LoadScheduledJobs(_jobsGrid.EditItemIndex);


		}

		private void _jobsGrid_PageIndexChanged(object source, DataGridPageChangedEventArgs e)
		{
			_jobsGrid.CurrentPageIndex = e.NewPageIndex;
			LoadScheduledJobs(_jobsGrid.EditItemIndex);

		} // Page Index Changed

		private void _jobsGrid_ItemCreated(object sender, DataGridItemEventArgs e)
		{
			// Get the newly created item
			ListItemType itemType = e.Item.ItemType;

			switch(itemType)
			{
				case ListItemType.Pager:
					// Change footer pagination links to read Page 1 [2] [3] and make links pretty
					TableCell pager = (TableCell) e.Item.Controls[0];
					if (pager != null)
					{
						// Enumerates all the items in the pager...
						for (int i=0; i<pager.Controls.Count; i+=2) 
						{
							Object o = pager.Controls[i];
							if (o is LinkButton) 
							{
								LinkButton h = (LinkButton) o;
								h.ToolTip = "Move to page " + h.Text;
								h.Text = "[ " + h.Text + " ]"; 
								h.CssClass = "dgPagerLinks"; 							
							} // is a page link 
							else
							{
								if (o is Label) 
								{
									Label l = (Label) o;
									l.Text = "Page " + l.Text; 
									l.CssClass = "dgPagerText";													
								}
							} // is the current page number
						} // for 
					}
					break;
				case ListItemType.Header:
					// Make sortable column headers look right and give them tool tips
					for (int i=0; i<_jobsGrid.Columns.Count; i++)
					{
						// Adds a tooltip with the sort expression
						TableCell cell = e.Item.Cells[i];

						if (_jobsGrid.Columns[i].SortExpression != "")
						{
							cell.ToolTip = "Sort by: " + _jobsGrid.Columns[i].HeaderText;

							// Make the link columns (the sortable ones) the same color as the others
							try
							{
								Object o = cell.Controls[0];
								if (o is LinkButton) {LinkButton h = (LinkButton) o; h.CssClass = "dgHeader"; }								
							}
							catch {}						
						} // if a sortable column
					
						LinkButton lb = (LinkButton) e.Item.FindControl("ClearSelect");
						if (lb != null) lb.CssClass = "dgHeader";

					} // for	
					break;
				
			} // switch		


		} // Item Create

		
		private void StartNewResource(DateTime eventDate)
		{
			this.pnlDetailCopyResource.Visible = false;
			this.lblSelectedResourceID.Text = string.Empty;
			this.bntDeleteResource.Visible = false;
			this.btnDetailSave.Text = "Add Resource";
			this.txtDetailTruckName.Text = string.Empty;
			this.txtDetailTotalSlots.Text = string.Empty;
			this.txtResourceSpecialInstructions.Text = string.Empty;
			this.listDetailDriverUsername.Text = string.Empty;
			this.txtDetailResourceNotes.Text = string.Empty;
			this.linkDriverRouteSheetPDF.Visible = false;
			this.linkDriverRouteSheetOnly.Visible = false;
			this.linkDriverRouteSheetMissingPaperwork.Visible = false;
			this.linkCargoPullSheet.Visible = false;
			this.lnkCargoPullSpreadsheet.Visible = false;
			this.bntDeleteResource.Enabled = true;
			this.txtDetailEventDate.Enabled = true;
			this.listDetailEventWindow.Enabled = true;
			this.listDetailRegion.Enabled = true;
			this.listDetailRoute.Enabled = true;
			this.listDetailWarehouse.Enabled = true;
            this.isReturn.SelectedValue = "No";
            this.isMilitary.SelectedValue = "No";
            //this.listDetailResourceType.Enabled = true;
            radioDetailResourceLocked.SelectedIndex = 0;
            radioDetailSyncToCOPS.SelectedIndex = 0;
            radioReadyToCall.SelectedIndex = 0;
            try
            {
                this.listDetailRegion.SelectedIndex = 0;
            }
            catch { }

            try
            {
                this.listDetailWarehouse.SelectedIndex = 0;
            }
            catch { }

            try
            {
                this.listDetailRoute.SelectedIndex = 0;
            }
            catch { }

            //try
            //{
            //    this.listDetailResourceType.SelectedIndex = 0;
            //}
            //catch { }

			this.panelJobSummary.Visible = false;
			

			using (TAGNET db = new TAGNET())
			{
				string trialRegion = string.Empty;
				string trialRoute = string.Empty;
				foreach (ListItem li in this.listFilterRoutes.Items)
				{
					if (li.Selected)
					{
						string[] routekey = li.Value.Split('|');
						if (routekey != null && routekey.Length > 1)
						{
							trialRegion = routekey[0];
							trialRoute = routekey[1];
						}
					}
				}
				if (trialRegion != string.Empty)
				{
					try
					{
						this.listDetailRegion.SelectedValue = trialRegion;
					}
					catch
					{
						this.listDetailRegion.SelectedIndex = 0;
					}
				}
				LoadDetailRoutes(db);

				if (trialRoute != string.Empty)
				{
					try
					{
                        listDetailRoute.SelectedValue = trialRoute;
					}
					catch
					{
                        if (listDetailRoute.Items.Count > 0) listDetailRoute.SelectedIndex = 0;
					}
				}

				string trialWarehouse = string.Empty;
				foreach (ListItem li in this.listFilterWarehouses.Items)
				{
					if (li.Selected)
					{
						trialWarehouse = li.Value;
					}
				}
				if (trialWarehouse != string.Empty)
				{
					try
					{
						this.listDetailWarehouse.SelectedValue = trialWarehouse;
					}
					catch
					{
						this.listDetailWarehouse.SelectedIndex = 0;
					}
				}


				string trialResourceType = string.Empty;
				//foreach (ListItem li in this.listFilterResourceTypes.Items)
				//{
				//	if (li.Selected)
				//	{
				//		trialResourceType = li.Value;
				//	}
				//}
				//if (trialResourceType != string.Empty)
				//{
				//	try
				//	{
				//		this.listDetailResourceType.SelectedValue = trialResourceType;
				//	}
				//	catch
				//	{
				//		this.listDetailResourceType.SelectedIndex = 0;
				//	}
				//}

				if (eventDate != DateTime.MinValue && eventDate != DateTime.MaxValue)
				{
					this.txtDetailEventDate.Text = eventDate.ToString("MM/dd/yyyy");
				}

				tagnet_AppointmentDispatch_EventWindowsRow[] eventWindows = db.tagnet_AppointmentDispatch_EventWindowsCollection.GetAsArray(
					string.Empty,
					"StartTime, EndTime");
				this.listDetailEventWindow.Items.Clear();
				if (eventWindows != null && eventWindows.Length > 0)
				{
					this.listDetailEventWindow.Items.Add(new ListItem("SELECT A WINDOW", "NONE"));
					foreach (tagnet_AppointmentDispatch_EventWindowsRow eventWindow in eventWindows)
					{
						this.listDetailEventWindow.Items.Add(new ListItem(eventWindow.EventName, eventWindow.EventWindowID.ToString()));

					} // foreach eventWindow
				} // eventWindows != null

				

				// set the default #of slots
				this.txtDetailTotalSlots.Text = "10";

				SetDefaultTruckName(db, this.listDetailRegion.SelectedValue, this.listDetailRoute.SelectedValue, eventDate);

                string permissionLevel = this.GetUserPermission();
                if (permissionLevel != "F")
                {
                    // make sure normal users can not save changes to or delete resources
                    this.btnDetailSave.Enabled = false;
                    this.bntDeleteResource.Enabled = false;
                    this.btnDetailUpdateSortOrder.Enabled = false;
                }



            } // using db


		}

#pragma warning disable CS0246 // The type or namespace name 'TAGNET' could not be found (are you missing a using directive or an assembly reference?)
		private void SetDefaultTruckName(TAGNET db, string region, string route, DateTime eventDate)
#pragma warning restore CS0246 // The type or namespace name 'TAGNET' could not be found (are you missing a using directive or an assembly reference?)
		{
			if ((this.txtDetailTruckName.Text == null || this.txtDetailTruckName.Text.Trim().Length == 0) &&
				this.listDetailRegion.SelectedIndex > 0 && this.listDetailRoute.SelectedIndex > 0)
			{
				tagnet_AppointmentDispatchSPN_DailyResourcesRow[] resources = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetAsArray(
					string.Format("Region = '{0}' AND Route = '{1}' AND EventDate = '{2:yyyy-MM-dd}'",region, route, eventDate),string.Empty);
				if (resources != null && resources.Length > 0)
				{
					this.txtDetailTruckName.Text = string.Format("Truck #{0}", resources.Length + 1);
				}
				else
				{
					this.txtDetailTruckName.Text = "Truck #1";
				}
			}
		}


	    private string GenerateTruckName(string region, string route, DateTime eventDate)
	    {
	        using (TAGNET db = new TAGNET())
	        {
	            var returnString = string.Empty;
	            tagnet_AppointmentDispatchSPN_DailyResourcesRow[] resources = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetAsArray(
	                string.Format("Region = '{0}' AND Route = '{1}' AND EventDate = '{2:yyyy-MM-dd}'", region, route, eventDate), string.Empty);
	            if (resources != null && resources.Length > 0)
	            {
	                returnString = string.Format("Truck #{0}", resources.Length + 1);
	            }
	            else
	            {
	                returnString = "Truck #1";
	            }

	            return returnString;
	        }

	    }

#pragma warning disable CS0246 // The type or namespace name 'TAGNET' could not be found (are you missing a using directive or an assembly reference?)
        private void LoadRegions(TAGNET db)
#pragma warning restore CS0246 // The type or namespace name 'TAGNET' could not be found (are you missing a using directive or an assembly reference?)
		{
			string regionFilter = this.GetUserRegionFilter();
			string where = string.Empty;
			if (regionFilter != null) where = string.Format("Region = '{0}'",regionFilter);

            tagnet_UserSPN2ServiceProviderIDRow[] spnIDs = null;
            tagnet_UsersRow user = db.tagnet_UsersCollection.GetByPrimaryKey(Page.User.Identity.Name);
            if (user.UserClass == "SPN")
            {
                spnIDs = db.tagnet_UserSPN2ServiceProviderIDCollection.GetAsArray(string.Format("Username = '{0}'", user.UserName), "ServiceProviderID");
                if (spnIDs != null && spnIDs.Length > 0)
                {
                    System.Text.StringBuilder sSPs = new System.Text.StringBuilder();
                    foreach (tagnet_UserSPN2ServiceProviderIDRow spnID in spnIDs)
                    {
                        sSPs.AppendFormat("{0}\n", spnID.ServiceProviderID);
                    }
                    lblFilterSPNList.Text = sSPs.ToString();
                }
            }


            this.listDetailRegion.Items.Clear();
			tagnet_Geo_RegionsSPNRow[] regions = db.tagnet_Geo_RegionsSPNCollection.GetAsArray(where, "Region");
			if (regions != null && regions.Length > 0)
			{
				this.listDetailRegion.Items.Add(new ListItem("SELECT A REGION", "NONE"));

				if (regionFilter == null)
				{
					this.listDetailRegion.Enabled = true;
				}
				else
				{
					this.listDetailRegion.Enabled = false;
				}

				foreach (tagnet_Geo_RegionsSPNRow region in regions)
				{
                    if (lblFilterSPNList.Text.Length == 0 || lblFilterSPNList.Text.IndexOf(region.ServiceProviderID) >= 0)
    					this.listDetailRegion.Items.Add(new ListItem(region.Region, region.Region));
				} // foreach region

				if (regionFilter != null)
				{
					try
					{
						this.listDetailRegion.SelectedValue = regionFilter;
					}
					catch{}
				}
			}
			else
			{
				this.listDetailRegion.Items.Add(new ListItem("No Regions Defined", ""));
				this.listDetailRegion.Enabled = false;

			}
		
		}
        private void LoadWindows(TAGNET db)
        {
            listDetailEventWindow.Items.Clear();
            listDetailCopyResourceWindow.Items.Clear();
            listDetailEventWindow.Enabled = false;
            listDetailCopyResourceWindow.Enabled = false;
            if (listDetailWarehouse.SelectedValue != null && (listDetailWarehouse.SelectedValue == "NONE" | listDetailWarehouse.SelectedValue == ""))
            {
                this.listDetailEventWindow.Items.Add(new ListItem("Select a Service Provider First"));
                this.listDetailCopyResourceWindow.Items.Add(new ListItem("Select a Service Provider First"));
            }
            else
            {
                tagnet_AppointmentDispatchSPN_EventWindowsRow[] windows = db.tagnet_AppointmentDispatchSPN_EventWindowsCollection.GetAsArray(
                    string.Format("ServiceProviderID = '{0}'", listDetailWarehouse.SelectedValue),
                    "StartTime"
                    );
                if (windows != null && windows.Length > 0)
                {
                    listDetailEventWindow.Enabled = true;
                    listDetailEventWindow.Items.Add(new ListItem("SELECT A TIME WINDOW", "NONE"));
                    listDetailCopyResourceWindow.Enabled = true;
                    listDetailCopyResourceWindow.Items.Add(new ListItem("SELECT A TIME WINDOW", "NONE"));
                    foreach (tagnet_AppointmentDispatchSPN_EventWindowsRow window in windows)
                    {
                        listDetailEventWindow.Items.Add(new ListItem(window.EventName, window.EventWindowID.ToString()));
                        listDetailCopyResourceWindow.Items.Add(new ListItem(window.EventName, window.EventWindowID.ToString()));
                    }
                }
                else
                {
                    listDetailEventWindow.Items.Add(new ListItem("No Windows Defined", "NONE"));
                    listDetailCopyResourceWindow.Items.Add(new ListItem("No Windows Defined", "NONE"));
                }
            }
        }

        private void LoadDetailRoutes(TAGNET db)
		{
			this.listDetailRoute.Items.Clear();
			this.listDetailRoute.Enabled = false;

			if (this.listDetailRegion.SelectedValue != null && (this.listDetailRegion.SelectedValue == "NONE" | this.listDetailRegion.SelectedValue == ""))
			{
				this.listDetailRoute.Items.Add(new ListItem("Select a specific Region first"));
			}
            else if (listDetailWarehouse.SelectedValue != null && ( listDetailWarehouse.SelectedValue == "NONE" | listDetailWarehouse.SelectedValue == "") )
            {
                this.listDetailRoute.Items.Add(new ListItem("Select a Service Provider First"));
            }
			else
			{
				
				tagnet_Geo_RoutesSPNRow[] routes = db.tagnet_Geo_RoutesSPNCollection.GetAsArray(
					string.Format("Region = '{0}' AND ServiceProviderID = '{1}'", 
                    TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.listDetailRegion.SelectedValue),
                    TechMonkeyDesign.Utility.SqlInjectionAttackCheck(listDetailWarehouse.SelectedValue)), "RouteID");
				if (routes != null && routes.Length > 0)
				{
					this.listDetailRoute.Enabled = true;
					this.listDetailRoute.Items.Add(new ListItem("SELECT A ROUTE", "NONE"));
					foreach (tagnet_Geo_RoutesSPNRow route in routes)
					{
						this.listDetailRoute.Items.Add(new ListItem(route.RouteID, route.RouteID));
					} // foreach route;
				}
				else
				{
					this.listDetailRoute.Items.Add(new ListItem("No Routes Defined", ""));
				}
			
			
			}
		}

		private void LoadResource (Guid recID)
		{
		    hdnOriginalRoute.Text = string.Empty;
		    hdnOriginalIsReturnFlag.Text = string.Empty;
            txtReasonUnscheduleOrder.Value = string.Empty;

			this.bntDeleteResource.Enabled = false;
			this.lblSelectedResourceID.Text = recID.ToString();
			this.bntDeleteResource.Visible = true;
			this.btnDetailSave.Text = "Save";
			this.pnlDetailCopyResource.Visible = true;
			this.txtDetailTruckName.Text = string.Empty;
			this.txtDetailTotalSlots.Text = string.Empty;
			this.txtResourceSpecialInstructions.Text = string.Empty;
            this.listDetailDriverUsername.SelectedIndex = -1;
			this.txtDetailResourceNotes.Text = string.Empty;
			this.linkDriverRouteSheetPDF.Visible = true;
			this.linkDriverRouteSheetPDF.NavigateUrl = "AppointmentDispatchSPN_DriverRouteSheetPDF.aspx?resource=" + recID.ToString();
			this.linkDriverRouteSheetOnly.Visible = true;
			this.linkDriverRouteSheetOnly.NavigateUrl = "AppointmentDispatchSPN_DriverRouteSheetPDF.aspx?resource=" + recID.ToString() + "&routeSheetOnly=T";
			this.linkDriverRouteSheetMissingPaperwork.Visible = true;
			this.linkDriverRouteSheetMissingPaperwork.NavigateUrl = "AppointmentDispatchSPN_DriverRouteSheetPDF.aspx?resource=" + recID.ToString() + "&missing=T";
			this.linkCargoPullSheet.Visible = true;
			this.linkCargoPullSheet.NavigateUrl = "AppointmentDispatchSPN_CargoPullSheet.aspx?resource=" + recID.ToString() + "&print=T";
			this.lnkCargoPullSpreadsheet.Visible = true;
			this.lnkCargoPullSpreadsheet.NavigateUrl = "AppointmentDispatchSPN_CargoPullReport.aspx?resource=" + recID.ToString() + "&print=T";

			using (TAGNET db = new TAGNET())
			{
				tagnet_AppointmentDispatchSPN_DailyResourcesRow dailyResource = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(recID);
				if (dailyResource == null)
				{
					this.TAGNET_PageTop1.ShowErrorMessage("Could not load this resource: " + recID.ToString());
					this.btnDetailSave.Enabled = false;
					this.bntDeleteResource.Enabled = false;
					return;
				}
				else
				{
					this.btnDetailSave.Enabled = true;
					this.bntDeleteResource.Enabled = true;
				}

				try
				{
					this.listDetailRegion.SelectedValue = dailyResource.Region;
				}
				catch
				{
					this.listDetailRegion.SelectedIndex = 0;
				}

                LoadDetailRoutesServiceProviders(db);

                try
                {
                    this.listDetailWarehouse.SelectedValue = dailyResource.ServiceProviderID;
                }
                catch
                {
                    this.listDetailWarehouse.SelectedIndex = 0;
                }

                LoadDetailRoutes(db);

                
				try
				{
					this.listDetailRoute.SelectedValue = dailyResource.Route;
				}
				catch
				{
					if (listDetailRoute.Items.Count > 0) listDetailRoute.SelectedIndex = 0;
				}

                LoadDrivers(db, this.listDetailWarehouse.SelectedValue);
                
                try
                {
                    listDetailDriverUsername.SelectedValue = dailyResource.DriverUsername;
                }
                catch
                {
                    listDetailDriverUsername.SelectedIndex = 0;
                }

                try
                {
                    listDetailCopyDriver.SelectedValue = dailyResource.DriverUsername;
                }
                catch
                {
                    listDetailCopyDriver.SelectedIndex = 0;
                }




                try
                {
					this.txtDetailEventDate.Text = dailyResource.EventDate.ToString("MM/dd/yyyy");
					this.txtDetailCopyResourceDate.Text = dailyResource.EventDate.AddDays(7).ToString("MM/dd/yyyy");
				}
				catch
				{
					this.txtDetailEventDate.Text = string.Empty;
					this.txtDetailCopyResourceDate.Text = string.Empty;
				}

				if (!dailyResource.IsSendToEDemandNull)
				{
					this.radioDetailSyncToCOPS.SelectedValue = "On";
				}
				else
				{
					this.radioDetailSyncToCOPS.SelectedValue = "Off";
				}

				if (!dailyResource.IsResourceLockedNull)
				{
					this.radioDetailResourceLocked.SelectedValue = "Locked";
				}
				else
				{
					this.radioDetailResourceLocked.SelectedValue = "Unlocked";
				}

                if (!dailyResource.IsReadyToCallNull)
                {
                    this.radioReadyToCall.SelectedValue = "Yes";
                }
                else
                {
                    this.radioReadyToCall.SelectedValue = "No";
                }

                try
                {
                    string o = "SELECT TOP 1 * FROM tagnet_AppointmentDispatchSPN_DailyResources WHERE ResourceID = @ResourceID";
                    SqlCommand cmdDailyResources = new SqlCommand(o, (SqlConnection)db.Connection);
                    if (db.Connection.State != ConnectionState.Open) db.Connection.Open();
                    cmdDailyResources.Parameters.AddWithValue("@ResourceID", recID);
                    SqlDataAdapter daDailyResources = new SqlDataAdapter(cmdDailyResources);
                    DataTable dtDailyResources = new DataTable();
                    daDailyResources.Fill(dtDailyResources);
                    foreach (DataRow dr in dtDailyResources.Rows)
                    {
                        if (dr["IsReturn"].ToString() == "True")
                        {
                            this.isReturn.SelectedValue = "Yes";
                            hdnOriginalIsReturnFlag.Text = "Yes";
                        }
                        else
                        {
                            this.isReturn.SelectedValue = "No";
                            hdnOriginalIsReturnFlag.Text = "No";
                        }

                        if (dr["IsMilitary"].ToString() == "True")
                        {
                            this.isMilitary.SelectedValue = "Yes";
                        }
                        else
                        {
                            this.isMilitary.SelectedValue = "No";
                        }

                        if (dr["Route"] != DBNull.Value)
                        {
                            hdnOriginalRoute.Text = dr["Route"].ToString();
                        }
                    }
                }
                catch
                {

                }

                

                LoadWindows(db);

				
				try
				{
					this.listDetailEventWindow.SelectedValue = dailyResource.EventWindowID.ToString();
					
				}
				catch
				{
					this.listDetailEventWindow.SelectedIndex = 0;
					
				}

                try
                {
                    this.listDetailCopyResourceWindow.SelectedValue = dailyResource.EventWindowID.ToString();
                }
                catch
                {
                    this.listDetailCopyResourceWindow.SelectedIndex = 0;
                }

				try
				{
					this.txtDetailTotalSlots.Text = dailyResource.OrderCapacity.ToString();

				}
				catch
				{
					this.txtDetailTotalSlots.Text = "1";
				}

				if (dailyResource.DriverUsername != null)
				{
                    this.listDetailDriverUsername.Text = dailyResource.DriverUsername;
					//this.listtDetailCopyDriverUsername.Text = dailyResource.DriverUsername.ToString();
				}
				else
				{
					this.listDetailDriverUsername.Text = string.Empty;
					//this.txtDetailCopyResourceIDP.Text = string.Empty;
				}

				this.txtResourceSpecialInstructions.Text = dailyResource.ResourceSpecialInstructions;
			    this.txtDetailCopyResourceSpecialInstructions.Text = string.Empty;// dailyResource.ResourceSpecialInstructions;

				this.txtDetailResourceNotes.Text = dailyResource.ResourceNotes;
				this.txtDetailTruckName.Text = dailyResource.TruckName;


				// 2012-06-06: Added some bulk move & remove actions to the jobs on this resourc. we need to populate
				// the dropdowns for these bulk actions

				string userClass = GetUserClass();

                PopulateNoteCodeList(userClass);

				
				this.listUnscheduleState.Items.Clear();
				tagnet_AppointmentSPN_OrderStatesRow[] states = db.tagnet_AppointmentSPN_OrderStatesCollection.GetAsArray(
					string.Empty,
                    "StateSortOrder, StateName");
				if (states != null && states.Length > 0)
				{
					this.listUnscheduleState.Items.Add(new ListItem("Choose a new state","0"));
					foreach (tagnet_AppointmentSPN_OrderStatesRow state in states)
					{
                        if (userClass != "SPN" || state.StateID == 15)
    						this.listUnscheduleState.Items.Add(new ListItem(state.StateName, state.StateID.ToString()));
					} // foreach state
				}

				this.listRescheduleResource.Items.Clear();

				tagnet_AppointmentDispatchSPN_DailyResourcesRow[] availableResources = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetAsArray(
					string.Format("EventDate >= '{0:yyyy-MM-dd}' AND EventDate < '{1:yyyy-MM-dd}' AND ServiceProviderID = '{2}'",
					DateTime.Today,
					DateTime.Today.AddDays(14),
					dailyResource.ServiceProviderID),
					"EventDate, Region, Route");

				
				//If user is SPN and mutiday route is false
				if (userClass == "SPN")
				{
					using (var repo = RepositoryFactory.GetRepository(new TAGNETPRODModel()))
					{						
						var routeRecord = repo.RunQuery<tagnet_Geo_RoutesSPN>(p => p.ServiceProviderID == dailyResource.ServiceProviderID
																				   && p.Region == dailyResource.Region
																				   && p.RouteID == dailyResource.Route).FirstOrDefault();
						if (routeRecord == null)
						{

						}
						else
						{
							if(routeRecord.IsMultiDayRoute == false || routeRecord.IsMultiDayRoute == null)
							{
								//Grab event's date
								var eventdate = txtDetailEventDate.Text;
								DateTime oDate = Convert.ToDateTime(eventdate);
								availableResources = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetAsArray(
							string.Format("EventDate >= '{0:yyyy-MM-dd}' AND EventDate < '{1:yyyy-MM-dd}' AND ServiceProviderID = '{2}'",
                            DateTime.Today,
							oDate.AddDays(1),
							dailyResource.ServiceProviderID),
							"EventDate, Region, Route");
							}

						}

					}
					
				}



				if (availableResources != null && availableResources.Length > 0)
				{
					this.listRescheduleResource.Items.Add(new ListItem("Choose a new resource",Guid.Empty.ToString()));

					foreach (tagnet_AppointmentDispatchSPN_DailyResourcesRow availableResource in availableResources)
					{
						tagnet_AppointmentDispatchSPN_EventWindowsRow window = db.tagnet_AppointmentDispatchSPN_EventWindowsCollection.GetByPrimaryKey(availableResource.EventWindowID);
						if (window != null && availableResource.ResourceID != dailyResource.ResourceID && isReturn.SelectedValue == "No")
						{
							string desc = string.Format("{0:M/d/yy} {1:HH:mm} to {2:HH:mm} {3}/{4} {5}",
								availableResource.EventDate,
								window.StartTime,
								window.EndTime,
								availableResource.Region,
								availableResource.Route,
								availableResource.TruckName);
							if (availableResource.ResourceSpecialInstructions != null) desc += string.Format(" {0}", availableResource.ResourceSpecialInstructions);
							if (!availableResource.IsResourceLockedNull) desc += " *LOCKED*";
							this.listRescheduleResource.Items.Add(new ListItem(desc, availableResource.ResourceID.ToString()));

                        }
						else
						{

						}
					} // foreach available resource

				}



				
			} // using TAGNET

			this.LoadScheduledJobs(-1);



		}

        private void PopulateNoteCodeList(string userClass)
        {
			using (TAGNET db = new TAGNET())
			{

				var isFanRoute = false;
				Guid recID = Guid.Empty;
				if (this.lblSelectedResourceID.Text != null && this.lblSelectedResourceID.Text.Trim().Length > 0)
				{
					recID = new Guid(this.lblSelectedResourceID.Text);
				}
				tagnet_AppointmentDispatchSPN_DailyResourcesRow dR = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(recID);


				using (var repo = RepositoryFactory.GetRepository(new TAGNETPRODModel()))
				{
					var routeRecord = repo.RunQuery<tagnet_Geo_RoutesSPN>(p => p.ServiceProviderID == dR.ServiceProviderID
																			&& p.Region == dR.Region
																			&& p.RouteID == dR.Route).FirstOrDefault();
					if (routeRecord == null)
					{

					}
					else
					{
						if (routeRecord.IsMultiDayRoute == true)
						{
							isFanRoute = true;
						}
					}
				}
				//ADMs Should still be able to unschedule no matter what. crate logic only applies to SPN
				if (userClass == "ADM")
				{
					using (var dbModel = new TAGNETPRODModel())
					{
						var noteCodes = dbModel.SP_tagnet_ResourceScheduling_GetNoteCodes(Page.User.Identity.Name).ToList();

						listNoteCodesUnscheduleState.Items.Clear();
						listNoteCodesUnscheduleState.Items.Add(new ListItem()
						{
							Text = $"Select a reason",
							Value = "None",
						});
						foreach (var noteCode in noteCodes)
						{
							if (noteCode.NoteCode == "SR" || noteCode.NoteCode == "RI" || noteCode.NoteCode == "WI" || noteCode.NoteCode == "CC" || noteCode.NoteCode == "NA" || noteCode.NoteCode == "ED"|| noteCode.NoteCode == "TB")
							{
								listNoteCodesUnscheduleState.Items.Add(new ListItem()
								{
									Text = $"{noteCode.NoteCode} - {noteCode.NoteDescription}",
									Value = noteCode.NoteCode,
									//Selected = noteCode.NoteCode?.ToUpper() == "SR"
								});
							}

						}

						listNoteCodesRescheduleState.Items.Clear();
						listNoteCodesRescheduleState.Items.Add(new ListItem()
						{
							Text = $"Select a reason",
							Value = "None",
						});
						foreach (var noteCode in noteCodes)
						{
							if (noteCode.NoteCode == "SR" || noteCode.NoteCode == "RI" || noteCode.NoteCode == "WI" || noteCode.NoteCode == "CC" || noteCode.NoteCode == "NA" || noteCode.NoteCode == "ED" || noteCode.NoteCode == "TB" || (isFanRoute && noteCode.NoteCode == "FM"))
							{
								listNoteCodesRescheduleState.Items.Add(new ListItem()
								{
									Text = $"{noteCode.NoteCode} - {noteCode.NoteDescription}",
									Value = noteCode.NoteCode,
									//Selected = noteCode.NoteCode?.ToUpper() == "SR"
								});
							}

						}

					}

					listNoteCodesUnscheduleState.Visible = true;
					listNoteCodesRescheduleState.Visible = true;
				}
				else if (userClass == "SPN")
				{
					using (var dbModel = new TAGNETPRODModel())
					{
						var noteCodes = dbModel.SP_tagnet_ResourceScheduling_GetNoteCodes(Page.User.Identity.Name).ToList();

						listNoteCodesUnscheduleState.Items.Clear();
						listNoteCodesUnscheduleState.Items.Add(new ListItem()
						{
							Text = $"Select a reason",
							Value = "None",
						});

						foreach (var noteCode in noteCodes)
						{
							if (noteCode.NoteCode == "SR" || noteCode.NoteCode == "RI" || noteCode.NoteCode == "WI" || noteCode.NoteCode == "CC" || noteCode.NoteCode == "NA" || noteCode.NoteCode == "ED" || noteCode.NoteCode == "TB" )
							{
								listNoteCodesUnscheduleState.Items.Add(new ListItem()
								{
									Text = $"{noteCode.NoteCode} - {noteCode.NoteDescription}",
									Value = noteCode.NoteCode,
									//Selected = noteCode.NoteCode?.ToUpper() == "SR"
								});
							}

						}

						listNoteCodesRescheduleState.Items.Clear();
						listNoteCodesRescheduleState.Items.Add(new ListItem()
						{
							Text = $"Select a reason",
							Value = "None",
						});

						foreach (var noteCode in noteCodes)
						{
							if (noteCode.NoteCode == "SR" || noteCode.NoteCode == "RI" || noteCode.NoteCode == "WI" || noteCode.NoteCode == "CC" || noteCode.NoteCode == "NA" || noteCode.NoteCode == "ED" || noteCode.NoteCode == "TB"  || (isFanRoute && noteCode.NoteCode == "FM"))
							{
								listNoteCodesRescheduleState.Items.Add(new ListItem()
								{
									Text = $"{noteCode.NoteCode} - {noteCode.NoteDescription}",
									Value = noteCode.NoteCode,
									//Selected = noteCode.NoteCode?.ToUpper() == "SR"
								});
							}

						}
					}

					listNoteCodesUnscheduleState.Visible = true;
					listNoteCodesRescheduleState.Visible = true;
				}
				else
				{
					listNoteCodesUnscheduleState.Visible = false;
					listNoteCodesRescheduleState.Visible = false;

				}
			}
		
		}

		
		
		private void SPNDispatchMonthView1_ResourceSelected(object sender, CommandEventArgs e)
		{
			try
			{
				this.pnlCalView.Visible = false;
				this.pnlResourceDetailView.Visible = true;
			    this.pnlAuditLog.Visible = true;
				this.LoadResource(new Guid(e.CommandArgument.ToString()));
			}
			catch (Exception ex)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Could not load resource: " + ex.Message);
			}

		}

		private void SPNDispatchWeekView1_ResourceSelected(object sender, CommandEventArgs e)
		{
			try
			{
				this.pnlCalView.Visible = false;
				this.pnlResourceDetailView.Visible = true;
			    this.pnlAuditLog.Visible = true;
				this.LoadResource(new Guid(e.CommandArgument.ToString()));
			}
			catch (Exception ex)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Could not load resource: " + ex.Message);
			}

		}

		private void SPNDispatchWeekView1_DateSelected(object sender, EventArgs e)
		{

		}

		private void SPNDispatchWeekView1_AddResourceClicked(object sender, CommandEventArgs e)
		{
            DateTime eventDate = DateTime.MinValue;
			try
			{
				eventDate = DateTime.Parse(e.CommandArgument.ToString());
			}
			catch {}

            // Check if the date is July 4th and show warning
            if (eventDate != DateTime.MinValue && eventDate.Month == 7 && eventDate.Day == 4)
            {
                // Use Session to track confirmation status
                string confirmedKey = "July4thConfirmed_" + eventDate.ToString("yyyy-MM-dd");
                if (Session[confirmedKey] == null)
                {
                    // Show JavaScript confirmation popup
                    string script = @"
                        if (confirm('Are you sure you would like to create a resource on the 4th of July?')) {
                            // User confirmed, trigger postback to proceed directly to resource creation
                            __doPostBack('" + this.UniqueID + @"', 'ConfirmJuly4thWeek_" + eventDate.ToString("yyyy-MM-dd") + @"');
                        }
                        // If user cancels, do nothing - just stay on current page
                    ";
                    Page.ClientScript.RegisterStartupScript(this.GetType(), "July4thConfirmWeek", script, true);
                    return;
                }
                else
                {
                    // User has confirmed, remove the flag and proceed
                    Session.Remove(confirmedKey);
                }
            }

			this.pnlCalView.Visible = false;
			this.pnlResourceDetailView.Visible = true;
		    this.pnlAuditLog.Visible = true;
		    gvAuditLog.Visible = false;
		    btnShowHideAuditLog.Text = "Show Audit Log";
			StartNewResource(eventDate);

		}

		
		private void SetCalendarFilter()
		{
			if (this.listFilterCalendarView.SelectedValue == "Month")
			{
				this.SPNDispatchWeekView1.Visible = false;
				// Run in month view
				this.SPNDispatchMonthView1.Visible = true;
				this.pnlBulkActions.Visible = true;
				this.SPNDispatchMonthView1.RouteFilters = string.Empty;
				this.SPNDispatchMonthView1.ResourceTypes = string.Empty;
				this.SPNDispatchMonthView1.PartnerID = 0;
				this.SPNDispatchMonthView1.JobControlNumber = string.Empty;
                this.SPNDispatchMonthView1.DriverUsername = string.Empty;
				this.SPNDispatchMonthView1.LockedFilter = "EITHER";
				this.SPNDispatchMonthView1.SyncingFilter = "EITHER";
                this.SPNDispatchMonthView1.ReadyToCall = "EITHER";
				this.SPNDispatchMonthView1.ShowJobCosting = this.chkFilterShowCosts.Checked;
				this.SPNDispatchMonthView1.ShowAssemblyTally = this.chkShowAssemblyTally.Checked;

				switch (this.listFilterSortOrder.SelectedValue)
				{
					case "Route":
						this.SPNDispatchMonthView1.SortOrder = "Region, ServiceProviderID, Route, TruckName, WindowName";
						break;
					case "IDP":
						this.SPNDispatchMonthView1.SortOrder = "DriverID, TruckName, Region, ServiceProviderID, Route, WindowName";
						break;
					case "Truck Name":
						this.SPNDispatchMonthView1.SortOrder = "TruckName, DriverID, Region, ServiceProviderID, Route, WindowName";
						break;
					case "Special Instructions":
						this.SPNDispatchMonthView1.SortOrder = "ResourceSpecialInstructions, Region, ServiceProviderID, Route, TruckName, WindowName";
						break;
					
				}

				if (this.txtFilterFromDate.Text.Trim().Length > 0)
				{
					DateTime startDate = DateTime.Parse(this.txtFilterFromDate.Text);
					this.SPNDispatchMonthView1.CurrentMonth = startDate;

					this.SPNDispatchMonthView1.HighlightDate = startDate;
				
				}
			
				string regionRestriction = this.GetUserRegionFilter();
				System.Text.StringBuilder sbRoutes = new System.Text.StringBuilder();
				foreach (ListItem li in this.listFilterRoutes.Items)
				{
					if (li.Selected)
					{
						if (regionRestriction == null || regionRestriction == string.Empty || li.Value.IndexOf(regionRestriction) > -1)
							sbRoutes.Append(li.Value + "\n");
					}
					
				}
				if (sbRoutes.Length > 0)
				{
					this.SPNDispatchMonthView1.RouteFilters = sbRoutes.ToString();
				}
				else
				{
					// security.  If the user has a region filter set, then we need to make sure that only
					// the Region/Route combinations are returned.
					if (regionRestriction == null || regionRestriction == string.Empty)
					{
						this.SPNDispatchMonthView1.RouteFilters = string.Empty;
					}
					else if (this.listFilterRoutes.Items.Count > 0)
					{
						foreach (ListItem li in this.listFilterRoutes.Items)
						{
							sbRoutes.Append(li.Value + "\n");
						}
						this.SPNDispatchMonthView1.RouteFilters = sbRoutes.ToString();
					}
					else
					{
						this.SPNDispatchMonthView1.RouteFilters = "NONE|NONE";
					}
				}
			
				System.Text.StringBuilder sbWarehouses = new System.Text.StringBuilder();
				foreach (ListItem li in this.listFilterWarehouses.Items)
				{
					if (li.Selected)
						sbWarehouses.AppendFormat("{0}\n", li.Value);
				}

                if (sbWarehouses.Length == 0 && lblFilterSPNList.Text.Length > 0)
                {
                    sbWarehouses.Append(lblFilterSPNList.Text);
                }

				if (sbWarehouses.Length > 0)
					this.SPNDispatchMonthView1.Warehouses = sbWarehouses.ToString();
				else
					this.SPNDispatchMonthView1.Warehouses = string.Empty;

				System.Text.StringBuilder sbResourceTypes = new System.Text.StringBuilder();
				//foreach (ListItem li in this.listFilterResourceTypes.Items)
				//{
				//	if (li.Selected) 
				//		sbResourceTypes.Append(li.Value + "\n");
				//}
				if (sbResourceTypes.Length > 0)
					this.SPNDispatchMonthView1.ResourceTypes = sbResourceTypes.ToString();
				else
					this.SPNDispatchMonthView1.ResourceTypes = string.Empty;

				if (this.txtFilterDriverUsername.Text.Trim().Length > 0)
				{
					this.SPNDispatchMonthView1.DriverUsername = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.txtFilterDriverUsername.Text);
				}
				this.SPNDispatchMonthView1.LockedFilter = this.listFilterRouteLocked.SelectedValue;
				this.SPNDispatchMonthView1.SyncingFilter = this.listFilterSyncing.SelectedValue;
                this.SPNDispatchMonthView1.ReadyToCall = this.listFilterReadyToCall.SelectedValue;

				this.SPNDispatchMonthView1.CreateMonth();
			}
			else
			{
				this.SPNDispatchMonthView1.Visible = false;
				// Run the calendar in Week View
				this.SPNDispatchWeekView1.Visible = true;
				this.pnlBulkActions.Visible = true;
				this.SPNDispatchWeekView1.RouteFilters = string.Empty;
				this.SPNDispatchWeekView1.ResourceTypes = string.Empty;
                this.SPNDispatchWeekView1.PartnerID = 2;
				this.SPNDispatchWeekView1.JobControlNumber = string.Empty;
				this.SPNDispatchWeekView1.DriverUsername = string.Empty;
				this.SPNDispatchWeekView1.LockedFilter = "EITHER";
				this.SPNDispatchWeekView1.SyncingFilter = "EITHER";
                this.SPNDispatchWeekView1.ReadyToCall = "EITHER";
				this.SPNDispatchWeekView1.ShowJobCosting = this.chkFilterShowCosts.Checked;
				this.SPNDispatchWeekView1.ShowAssemblyTally = this.chkShowAssemblyTally.Checked;

				if (this.txtFilterFromDate.Text.Trim().Length > 0)
				{
					DateTime startDate = DateTime.Parse(this.txtFilterFromDate.Text);
					this.SPNDispatchWeekView1.CurrentWeek = startDate;

					this.SPNDispatchWeekView1.HighlightDate = startDate;
				
				}

				switch (this.listFilterSortOrder.SelectedValue)
				{
					case "Route":
						this.SPNDispatchWeekView1.SortOrder = "Region, ServiceProviderID, Route, TruckName, WindowName";
						break;
					case "Driver":
						this.SPNDispatchWeekView1.SortOrder = "DriverUsername, TruckName, Region, ServiceProviderID, Route, WindowName";
						break;
					case "Truck Name":
						this.SPNDispatchWeekView1.SortOrder = "TruckName, DriverUsername, Region, ServiceProviderID, Route, WindowName";
						break;
					
				}
			
				string regionRestriction = this.GetUserRegionFilter();
				System.Text.StringBuilder sbRoutes = new System.Text.StringBuilder();
				foreach (ListItem li in this.listFilterRoutes.Items)
				{
					if (li.Selected)
					{
						if (regionRestriction == null || regionRestriction == string.Empty || li.Value.IndexOf(regionRestriction) > -1)
							sbRoutes.Append(li.Value + "\n");
					}
					
				}
				if (sbRoutes.Length > 0)
				{
					this.SPNDispatchWeekView1.RouteFilters = sbRoutes.ToString();
				}
				else
				{
					// security.  If the user has a region filter set, then we need to make sure that only
					// the Region/Route combinations are returned.
					if (regionRestriction == null || regionRestriction == string.Empty)
					{
						this.SPNDispatchWeekView1.RouteFilters = string.Empty;
					}
					else if (this.listFilterRoutes.Items.Count > 0)
					{
						foreach (ListItem li in this.listFilterRoutes.Items)
						{
							sbRoutes.Append(li.Value + "\n");
						}
						this.SPNDispatchWeekView1.RouteFilters = sbRoutes.ToString();

					}
					else
					{
						this.SPNDispatchWeekView1.RouteFilters = "NONE|NONE";
					}
				}
			
				System.Text.StringBuilder sbWarehouses = new System.Text.StringBuilder();
				foreach (ListItem li in this.listFilterWarehouses.Items)
				{
					if (li.Selected)
						sbWarehouses.AppendFormat("{0}\n", li.Value);
				}

                if (sbWarehouses.Length == 0 && lblFilterSPNList.Text.Length > 0)
                {
                    sbWarehouses.Append(lblFilterSPNList.Text);
                }

                if (sbWarehouses.Length > 0)
					this.SPNDispatchWeekView1.Warehouses = sbWarehouses.ToString();
				else
					this.SPNDispatchWeekView1.Warehouses = string.Empty;

				System.Text.StringBuilder sbResourceTypes = new System.Text.StringBuilder();
				//foreach (ListItem li in this.listFilterResourceTypes.Items)
				//{
				//	if (li.Selected) 
				//		sbResourceTypes.Append(li.Value + "\n");
				//}
				if (sbResourceTypes.Length > 0)
					this.SPNDispatchWeekView1.ResourceTypes = sbResourceTypes.ToString();
				else
					this.SPNDispatchWeekView1.ResourceTypes = string.Empty;

				if (this.txtFilterDriverUsername.Text.Trim().Length > 0)
				{
					this.SPNDispatchWeekView1.DriverUsername = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.txtFilterDriverUsername.Text);
				}
				this.SPNDispatchWeekView1.LockedFilter = this.listFilterRouteLocked.SelectedValue;
				this.SPNDispatchWeekView1.SyncingFilter = this.listFilterSyncing.SelectedValue;
                this.SPNDispatchWeekView1.ReadyToCall = this.listFilterReadyToCall.SelectedValue;

				this.SPNDispatchWeekView1.CreateWeek();
			}
		}

		private void listFilterRoute_SelectedIndexChanged(object sender, System.EventArgs e)
		{
			_jobsGrid.CurrentPageIndex = 0;
			SetCalendarFilter();
		}

		private void SPNDispatchMonthView1_DateSelected(object sender, EventArgs e)
		{
			// TO DO:  Create a summary of jobs that are waiting to be scheduled
		}
		
		private void SPNDispatchMonthView1_AddResourceClicked(object sender, CommandEventArgs e)
		{
            DateTime eventDate = DateTime.MinValue;
			try
			{
				eventDate = DateTime.Parse(e.CommandArgument.ToString());
			}
			catch {}

            // Check if the date is July 4th and show warning
            if (eventDate != DateTime.MinValue && eventDate.Month == 7 && eventDate.Day == 4)
            {
                // Use Session to track confirmation status
                string confirmedKey = "July4thConfirmed_" + eventDate.ToString("yyyy-MM-dd");
                if (Session[confirmedKey] == null)
                {
                    // Show JavaScript confirmation popup
                    string script = @"
                        if (confirm('Are you sure you would like to create a resource on the 4th of July?')) {
                            // User confirmed, trigger postback to proceed directly to resource creation
                            __doPostBack('" + this.UniqueID + @"', 'ConfirmJuly4thMonth_" + eventDate.ToString("yyyy-MM-dd") + @"');
                        }
                        // If user cancels, do nothing - just stay on current page
                    ";
                    Page.ClientScript.RegisterStartupScript(this.GetType(), "July4thConfirmMonth", script, true);
                    return;
                }
                else
                {
                    // User has confirmed, remove the flag and proceed
                    Session.Remove(confirmedKey);
                }
            }

			this.pnlCalView.Visible = false;
			this.pnlResourceDetailView.Visible = true;
		    this.pnlAuditLog.Visible = true;
            gvAuditLog.Visible = false;
            btnShowHideAuditLog.Text = "Show Audit Log";
			StartNewResource(eventDate);
			
		}

		#endregion


		#region Web Form Designer generated code
		override protected void OnInit(EventArgs e)
		{
			//
			// CODEGEN: This call is required by the ASP.NET Web Form Designer.
			//
			InitializeComponent();
			base.OnInit(e);
		}
		
		/// <summary>
		/// Required method for Designer support - do not modify
		/// the contents of this method with the code editor.
		/// </summary>
		private void InitializeComponent()
		{    

		}
		#endregion

		protected void btnDetailCancel_Click(object sender, System.EventArgs e)
		{
			this.pnlCalView.Visible = true;
			this.pnlResourceDetailView.Visible = false;
		    this.pnlAuditLog.Visible = false;
			SetCalendarFilter();
		}

		protected void listDetailRegion_SelectedIndexChanged(object sender, System.EventArgs e)
		{
			using (TAGNET db = new TAGNET())
			{
                this.LoadDetailRoutesServiceProviders(db);
                this.LoadDetailRoutes(db);
			} // using tagnet
		}

        protected void isReturn_SelectedIndexChanged(object sender, EventArgs e)
        {

            if (isReturn.SelectedValue == "No")
            {
                txtResourceSpecialInstructions.Text = txtResourceSpecialInstructions.Text.Replace("[Return]", "\n");
            }
        }

        private void LoadDetailRoutesServiceProviders(TAGNET db)
        {
            listDetailWarehouse.Items.Clear();
            listDetailWarehouse.Enabled = false;

            if (this.listDetailRegion.SelectedValue != null && (this.listDetailRegion.SelectedValue == "NONE" | this.listDetailRegion.SelectedValue == ""))
            {
                this.listDetailWarehouse.Items.Add(new ListItem("Select a specific Region first"));
            }
            else
            {

                tagnet_Geo_RegionsSPNRow[] serviceProviders =  db.tagnet_Geo_RegionsSPNCollection.GetAsArray(
                            string.Format("Region = '{0}'", TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.listDetailRegion.SelectedValue)), "ServiceProviderID");
                

                if (serviceProviders != null && serviceProviders.Length > 0)
                {
                    string userClass = GetUserClass();
                    listDetailWarehouse.Enabled = true;
                    listDetailWarehouse.Items.Add(new ListItem("SELECT A SERVICE PROVIDER", "NONE"));
                    foreach (tagnet_Geo_RegionsSPNRow serviceProvider in serviceProviders)
                    {
                        bool addSPN = true;
                        if (userClass == "SPN")
                        {
                            tagnet_UserSPN2ServiceProviderIDRow u2spn = db.tagnet_UserSPN2ServiceProviderIDCollection.GetByPrimaryKey(
                                User.Identity.Name, serviceProvider.ServiceProviderID);
                            if (u2spn == null) addSPN = false;
                        }

                        if (addSPN) listDetailWarehouse.Items.Add(new ListItem(serviceProvider.ServiceProviderID, serviceProvider.ServiceProviderID));
                    }
                }
                else
                {
                    listDetailWarehouse.Items.Add(new ListItem("No Service Provider Defined"));
                }
                
            }

        }

        protected void listDetailRoute_SelectedIndexChanged(object sender, System.EventArgs e)
		{
			using (TAGNET db = new TAGNET())
			{
				DateTime eventDate = DateTime.MinValue;
				try
				{
					eventDate = DateTime.Parse(this.txtDetailEventDate.Text);
				}
				catch {}
				this.SetDefaultTruckName(db, listDetailRegion.SelectedValue, listDetailRoute.SelectedValue, eventDate);
			} // using db
		}

		protected void btnDetailSave_Click(object sender, System.EventArgs e)
		{
            if (btnDetailSave.Text == "Add Resource")
			{
				//btnDetailSave.Enabled = false;
			}
            // first, some sanity testing
            if (this.listDetailRegion.SelectedIndex == 0)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Please select a region and a route.");
				return;
			}

			if (this.listDetailRoute.SelectedIndex == 0)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Please select a route.");
				return;
			}

			if (this.listDetailWarehouse.SelectedIndex == 0)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Please select a warehouse.");
				return;
			}

			//if (this.listDetailResourceType.SelectedIndex == 0)
			//{
			//	this.TAGNET_PageTop1.ShowErrorMessage("Please select a resource type.");
			//	return;
			//}

			if (this.txtDetailEventDate.Text == null || this.txtDetailEventDate.Text.Trim().Length == 0)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Please select an event date.");
				return;
			}

			if (this.listDetailEventWindow.SelectedIndex == 0)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Please select an event window.");
				return;
			}

			if (this.txtDetailTotalSlots.Text == null || this.txtDetailTotalSlots.Text.Trim().Length == 0)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Please enter the total number of slots for this resource");
				return;
			}

			if (this.listDetailWarehouse.SelectedValue == "NONE")
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Please select the warehouse that the route will start from");
				return;
			}

            if (radioReadyToCall.SelectedValue == "Yes")
            {
                if (!AllWindowTimesPresent())
                {
                    this.TAGNET_PageTop1.ShowErrorMessage("You can not set this resource as ready for the NOC to call until all jobs have a delivery window specified.");
                    return;
                }
            }

			int totalSlots = 0;
			try
			{
				totalSlots = int.Parse(this.txtDetailTotalSlots.Text);
			}
			catch {}
			if (totalSlots <= 0)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("The total number of slots must be an integer greater than zero.");
				return;
			}

		    var isNewResource = false;
			// Sanity checking complete, let's save this sucker!
			Guid recID = Guid.Empty;
			if (this.lblSelectedResourceID.Text != null && this.lblSelectedResourceID.Text.Trim().Length > 0)
			{
				recID = new Guid(this.lblSelectedResourceID.Text);
			}
			else
			{
				recID = Guid.NewGuid();
			    isNewResource = true;

				//clearing job grid
                _jobsGrid.DataSource = null;
				_jobsGrid.DataBind();
            }

			tagnet_AppointmentDispatchSPN_DailyResourcesRow dailyResource = new tagnet_AppointmentDispatchSPN_DailyResourcesRow();
			dailyResource.ResourceID = recID;
			dailyResource.EventDate = DateTime.Parse(this.txtDetailEventDate.Text);
			dailyResource.Region = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.listDetailRegion.SelectedValue);
			dailyResource.ServiceProviderID = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.listDetailWarehouse.SelectedValue);
			dailyResource.Route = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.listDetailRoute.SelectedValue);
			dailyResource.TruckName = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.txtDetailTruckName.Text);
			dailyResource.EventWindowID = int.Parse(this.listDetailEventWindow.SelectedValue);
			dailyResource.OrderCapacity = int.Parse(this.txtDetailTotalSlots.Text);

			dailyResource.ResourceSpecialInstructions = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.txtResourceSpecialInstructions.Text);
			
			if (this.listDetailDriverUsername.SelectedValue == null || this.listDetailDriverUsername.SelectedValue.Trim().Length == 0)
			{
                dailyResource.DriverUsername = null;
			}
			else
			{
				try
				{
					dailyResource.DriverUsername = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.listDetailDriverUsername.SelectedValue);
				}
				catch
				{
					this.TAGNET_PageTop1.ShowErrorMessage("Invalid Driver #");
					return;
				}
			}


			if (this.radioDetailSyncToCOPS.SelectedValue == "On")
			{
				dailyResource.SendToEDemand = DateTime.Now;
				dailyResource.SendToEDemandBy = Page.User.Identity.Name;
			}
			else
			{
				dailyResource.IsSendToEDemandNull = true;
				dailyResource.SendToEDemandBy = string.Empty;
			}

			if (this.radioDetailResourceLocked.SelectedValue == "Locked")
			{
				dailyResource.ResourceLocked = DateTime.Now;
				dailyResource.ResourceLockedBy = Page.User.Identity.Name;
			}
			else
			{
				dailyResource.IsResourceLockedNull = true;
				dailyResource.ResourceLockedBy = string.Empty;
			}

            if (radioReadyToCall.SelectedValue == "Yes")
            {
                dailyResource.ReadyToCall = DateTime.Now;
                dailyResource.ReadyToCallBy = Page.User.Identity.Name;
            }
            else
            {
                dailyResource.IsReadyToCallNull = true;
                dailyResource.ReadyToCallBy = string.Empty;
            }
            var IsReturn = 1;
            var IsReturnBy = "";
            var IsReturnDate = DateTime.Now;

            if (isReturn.SelectedValue == "Yes")
            {
                IsReturn = 1;
                IsReturnBy = Page.User.Identity.Name;  
                //dailyResource.ResourceSpecialInstructions = "Return";
            }
            else
            {
                IsReturn = 0;
                IsReturnBy = string.Empty;               
            }

            var IsMilitary = 1;
            var IsMilitaryBy = "";
            var IsMilitaryDate = DateTime.Now;
            if (isMilitary.SelectedValue == "Yes")
            {
                IsMilitary = 1;
                IsMilitaryBy = Page.User.Identity.Name;
            }
            else
            {
                IsMilitary = 0;
                IsMilitaryBy = string.Empty;
            }



            dailyResource.ResourceNotes = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.txtDetailResourceNotes.Text);
			
			try
			{
				using (TAGNET db = new TAGNET())
				{
					UpdateJobSortOrder(db);

					db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dailyResource);
                    UpdateDailyResourcesMilitary(IsMilitary, IsMilitaryBy, IsMilitaryDate, recID);
				    UpdateDailyResourcesReturn(IsReturn, IsReturnBy, IsReturnDate, recID);

                    Utility.ResourceAutomationServiceCall(dailyResource.ResourceID);

                    tagnet_AppointmentDispatchSPN_DailyResourcesRow dR = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(recID);

				    var dailyResourceList = GetDailyResourcesList(recID);

				    string strReturnStatus = "";
				    string strEventWindowName = "";
				    
                    var dailyResourceRow = dailyResourceList.FirstOrDefault();

				    if (dailyResourceRow != null)
				    {
				        // found it
				        if (dailyResourceRow.IsReturn != null)
				        {
				            strReturnStatus = dailyResourceRow.IsReturn == true ? "a Return" : "Not a Return";
				        }

				        strEventWindowName = GetDailyResourceEventWindowName(dailyResourceRow.EventWindowID);
                    }

				    
                  
                    string sendEDemandStatus = dR.IsSendToEDemandNull == false ? "On" : "Off";
                    string readyToCallStatus = dR.IsReadyToCallNull == false ? "Yes" : "No";
                    string lockStatus = dR.IsResourceLockedNull == false ? "Locked" : "Unlocked";

                    
                    if (btnDetailSave.Text == "Save")
                    {
                        tagnet_AppointmentSPN_AuditLogRow spnA =
                            new tagnet_AppointmentSPN_AuditLogRow
                            {
                                JobRecID = dR.ResourceID,
                                LogCode = "Resource Save",
                                LogDate = DateTime.Now,
                                LogID = Guid.NewGuid(),
                                LogText =
                                    $"Saved By: '{Page.User.Identity.Name}'. Saved Resource: EventDate: '{dR.EventDate}' Region: '{dR.Region}' Service Provider: '{dR.ServiceProviderID}' Route: '{dR.Route}' Truck Name: '{dR.TruckName}' Event Window: '{strEventWindowName}' Slots: '{dR.OrderCapacity}' Driver: '{dR.DriverUsername}' ProNum: '{dR.ResourceSpecialInstructions}' Send To EDemand: '{sendEDemandStatus}' Ready To Call: '{readyToCallStatus}' Return Status: '{strReturnStatus}' Lock Status: '{lockStatus}' Notes: '{dR.ResourceNotes}' Saved Date: '{DateTime.Now}'."
                            };

                        db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
                    }
                    else if(btnDetailSave.Text == "Add Resource")
                    {
                        tagnet_AppointmentSPN_AuditLogRow spnA =
                            new tagnet_AppointmentSPN_AuditLogRow
                            {
                                JobRecID = dR.ResourceID,
                                LogCode = "Resource Add",
                                LogDate = DateTime.Now,
                                LogID = Guid.NewGuid(),
                                LogText =
                                    $"Added By: '{Page.User.Identity.Name}'. Added Resource: EventDate: '{dR.EventDate}' Region: '{dR.Region}' Service Provider: '{dR.ServiceProviderID}' Route: '{dR.Route}' Truck Name: '{dR.TruckName}' Event Window: '{strEventWindowName}' Slots: '{dR.OrderCapacity}' Driver: '{dR.DriverUsername}' ProNum: '{dR.ResourceSpecialInstructions}' Send To EDemand: '{sendEDemandStatus}' Ready To Call: '{readyToCallStatus}' Return Status: '{strReturnStatus}' Lock Status: '{lockStatus}' Notes: '{dR.ResourceNotes}' Added Date: '{DateTime.Now}'."
                            };
                        db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
                    }
                    

                    NOCCallProcessing(db);
                }

			}
			catch (Exception ex)
			{
                System.Diagnostics.Debug.WriteLine(ex.ToString());
				this.TAGNET_PageTop1.ShowErrorMessage("Could not save the record: " + ex.Message);
				return;
			}

            

			this.pnlResourceDetailView.Visible = false;
		    this.pnlAuditLog.Visible = false;
			this.pnlCalView.Visible = true;
			SetCalendarFilter();

		}

        private IEnumerable<tagnet_AppointmentDispatchSPN_GetDailyResources_Result> GetDailyResourcesList(Guid resourceId)
        {
            using (TAGNETPRODModel dbx = new TAGNETPRODModel())
            {
                IEnumerable<tagnet_AppointmentDispatchSPN_GetDailyResources_Result> sPresult = dbx.tagnet_AppointmentDispatchSPN_GetDailyResources(resourceId).ToList();

                return sPresult;
            }
           

        }

	    private bool UpdateDailyResourcesReturn(int intReturnBy,string strIsReturnBy,DateTime dtmIsReturnDate,Guid resourceId)
	    {
	        using (TAGNETPRODModel dbx = new TAGNETPRODModel())
	        {
	            var boolReturnBy = false;
	            boolReturnBy = intReturnBy == 1;

                //datetime.parse

                dbx.tagnet_AppointmentDispatchSPN_UpdateDailyResourcesReturn(boolReturnBy
	                , strIsReturnBy, dtmIsReturnDate, resourceId);

	        }

	        return false;
	    }

        private bool UpdateDailyResourcesMilitary(int intMilitaryBy, string strIsMilitaryBy, DateTime dtmIsMilitaryDate, Guid resourceId)
        {
            using (TAGNETPRODModel dbx = new TAGNETPRODModel())
            {
                var boolMilitaryBy = false;
                boolMilitaryBy = intMilitaryBy == 1;

                //datetime.parse

                dbx.tagnet_AppointmentDispatchSPN_UpdateDailyResourcesMilitary(boolMilitaryBy
                    , strIsMilitaryBy, dtmIsMilitaryDate, resourceId);

            }

            return false;
        }


        private string GetDailyResourceEventWindowName(int eventWindowId)
	    {
	        using (TAGNETPRODModel dbx = new TAGNETPRODModel())
	        {
	            IEnumerable<tagnet_AppointmentDispatchSPN_GetEventWindowName_Result> sPresult = dbx.tagnet_AppointmentDispatchSPN_GetEventWindowName(eventWindowId).ToList();

	            var dailyResourceEventWindowRow = sPresult.FirstOrDefault();
	            var strEventWindowName = "";


                if (dailyResourceEventWindowRow != null)
	            {
	                // found it
	                strEventWindowName = dailyResourceEventWindowRow.EventName;
                }

                return strEventWindowName;
            }
            
	    }

     

        private bool AllWindowTimesPresent()
        {
            bool allWindowsPresent = true;
            foreach (DataGridItem dgi in _jobsGrid.Items)
            {
                if (dgi.ItemType == ListItemType.Item || dgi.ItemType == ListItemType.AlternatingItem)
                {
                    TextBox txtApptStartTime = (TextBox)dgi.FindControl("txtApptStartTime");
                    if (txtApptStartTime != null && txtApptStartTime.Text.Trim().Length == 0)
                        allWindowsPresent = false;

                    TextBox txtApptEndTime = (TextBox)dgi.FindControl("txtApptEndTime");
                    if (txtApptEndTime != null && txtApptEndTime.Text.Trim().Length == 0)
                        allWindowsPresent = false;

                }
            }
            return allWindowsPresent;
        }

        private void NOCCallProcessing(TAGNET db)
        {

            if (radioReadyToCall.SelectedValue == "No") return;

            Guid resourceID = new Guid(lblSelectedResourceID.Text);
            tagnet_AppointmentDispatchSPN_OrderInfoRow[] orders = db.tagnet_AppointmentDispatchSPN_OrderInfoCollection.GetAsArray(
                string.Format("EventResourceID = '{0}'", resourceID),
                "");
            if (orders != null && orders.Length > 0)
            {
                foreach (tagnet_AppointmentDispatchSPN_OrderInfoRow order in orders)
                {
                    switch (order.OrderState)
                    {
                        case 1:
                        case 2:
                        case 3:
                        case 15:
                        case 23:
                        case 24:
                            MoveToReadyToCall(order, db);
                            break;
                    }
                }
            }


        }

        private void MoveToReadyToCall(tagnet_AppointmentDispatchSPN_OrderInfoRow order, TAGNET db)
        {
            tagnet_AppointmentSPN_OrdersRow o = db.tagnet_AppointmentSPN_OrdersCollection.GetByPrimaryKey(order.JobRecID);
            if (o != null)
            {
                o.OrderState = 33; // Window Confirmation Call
                db.tagnet_AppointmentSPN_OrdersCollection.Save(o);

                tagnet_AppointmentSPN_AuditLogRow l = new tagnet_AppointmentSPN_AuditLogRow();
                l.JobRecID = order.JobRecID;
                l.LogCode = "SAVE";
                l.LogDate = DateTime.Now;
                l.LogID = Guid.NewGuid();
                l.LogText = string.Format("Order Moved to Window Confirmation Call state by {0}", User.Identity.Name);
                db.tagnet_AppointmentSPN_AuditLogCollection.Insert(l);

                //if (ConfigurationManager.AppSettings["NOCCallRecipients"] != null && !order.IsEventResourceDateNull)
                //{
                //    string[] recipients = ConfigurationManager.AppSettings["NOCCallRecipients"].Split(';');
                //    using (MailMessage msg = new MailMessage())
                //    {

                //        string windowStart = string.Empty;
                //        string windowEnd = string.Empty;

                //        if (!order.IsOverrideWindowStartNull)
                //            windowStart = string.Format("{0:HH:mm}", order.OverrideWindowStart);
                //        else if (!order.IsStartTimeNull)
                //            windowStart = string.Format("{0:HH:mm}", order.StartTime);

                //        if (!order.IsOverrideWindowEndNull)
                //            windowEnd = string.Format("{0:HH:mm}", order.OverrideWindowEnd);
                //        else if (!order.IsEndTimeNull)
                //            windowEnd = string.Format("{0:HH:mm}", order.EndTime);


                //        foreach (string recipient in recipients) msg.To.Add(recipient);
                //        msg.From = new MailAddress(ConfigurationManager.AppSettings["APP_FROM_E-MAIL"]);
                //        msg.Subject = string.Format("{0} - {1} Ready for Window Confirmation Call", order.JobControlNumber, order.PartnerReference1);
                //        msg.IsBodyHtml = false;
                //        msg.Body = string.Format("{0} - {1} is scheduled for delivery on {2:M/d/yy} from {3} to {4}.",
                //            order.JobControlNumber, order.PartnerReference1, order.EventResourceDate, windowStart, windowEnd);

                //        using (SmtpClient smtp = new SmtpClient(ConfigurationManager.AppSettings["SMTP_RELAY"]))
                //        {
                //            smtp.Send(msg);
                //        } // using smtp
                //    } // using msg
                       
                    
                        

                //}

            }
        }

        private void UpdateJobSortOrder(TAGNET db)
        {
            // Let's iterate through the rows, capture the new sort order integers and save them
            foreach (System.Web.UI.WebControls.DataGridItem item in _jobsGrid.Items)
            {
				var isFanRoute = false;
				var partnerID = 0;
				var cbExist = false;

                TextBox jobSortOrder = (TextBox)item.FindControl("JobSortOrder");
                Label lblJobRecID = (Label)item.FindControl("lblJobRecID");
				Guid resource = new Guid(lblSelectedResourceID.Text);

				TextBox txtApptStartTime = (TextBox)item.FindControl("txtApptStartTime");
                TextBox txtApptEndTime = (TextBox)item.FindControl("txtApptEndTime");

                if (lblJobRecID != null && lblJobRecID.Text.Trim().Length > 0 &&
                    lblSelectedResourceID.Text != null && lblSelectedResourceID.Text.Trim().Length > 0)
                {
                    try
                    {
                        new Guid(lblJobRecID.Text);
                        new Guid(lblSelectedResourceID.Text);
                    }
                    catch
                    {
                        throw new InvalidOperationException("One or more of your parameters are in the wrong format");
                    }

					tagnet_AppointmentSPN_OrdersRow o = db.tagnet_AppointmentSPN_OrdersCollection.GetByPrimaryKey(Guid.Parse(lblJobRecID.Text));
					if (o != null)
					{
						partnerID = o.PartnerID;
						string sqlCB = $"SELECT * FROM tagnet_AppointmentSPN_Partners WHERE PartnerID = {partnerID}";
						SqlConnection sqlConCB = (SqlConnection)db.Connection;
						if (sqlConCB.State != ConnectionState.Open) sqlConCB.Open();
						SqlCommand cmdCB = new SqlCommand(sqlCB, sqlConCB);
						SqlDataAdapter daCB = new SqlDataAdapter(cmdCB);
						DataTable dtCB = new DataTable();
						daCB.Fill(dtCB);
						//if (sqlConCB.State == ConnectionState.Open) sqlConCB.Close();
						if (dtCB != null && dtCB.Rows.Count > 0)
						{
							var partnerName = dtCB.Rows[0]["PartnerName"].ToString().ToUpper();
							if (partnerName.Contains("CRATE") || partnerName.Contains("TEST") || partnerID == 304 || partnerID == 339 || partnerID == 341 || partnerID == 343)
							{
								cbExist = true;

							}
						}
					}

					tagnet_AppointmentDispatchSPN_DailyResourcesRow dailyResource = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);
					using (var repo = RepositoryFactory.GetRepository(new TAGNETPRODModel()))
					{


						var routeRecord = repo.RunQuery<tagnet_Geo_RoutesSPN>(p => p.ServiceProviderID == dailyResource.ServiceProviderID
																				&& p.Region == dailyResource.Region
																				&& p.RouteID == dailyResource.Route).FirstOrDefault();
						if (routeRecord == null)
						{

						}
						else
						{
							if (routeRecord.IsMultiDayRoute == true)
							{
								isFanRoute = true;
							}
						}
					}


					
                    tagnet_AppointmentDispatchSPN_Job2ResourceRow c2r =
                        db.tagnet_AppointmentDispatchSPN_Job2ResourceCollection.GetRow(
                        string.Format("JobRecID = '{0}' AND ResourceID = '{1}'", lblJobRecID.Text, lblSelectedResourceID.Text));
                    if (c2r != null)
                    {
                        try
                        {
                            c2r.VehicleLoadOrder = int.Parse(jobSortOrder.Text);
                        }
                        catch
                        {
                            c2r.IsVehicleLoadOrderNull = true;
                        }

                        DateTime? oldTimeStart = new DateTime();
                        DateTime? oldTimeEnd = new DateTime();
                        DateTime? newTimeStart = new DateTime();
                        DateTime? newTimeEnd = new DateTime();
                        try
                        {
       //                     if(!DBNull.Value.Equals(c2r.OverrideWindowStart) && c2r.OverrideWindowStart != null)
							//{
							//	oldTimeStart = c2r.OverrideWindowStart;
							//}
							//if (!DBNull.Value.Equals(c2r.OverrideWindowEnd) && c2r.OverrideWindowEnd != null)
							//{
							//	oldTimeEnd = c2r.OverrideWindowEnd;
							//}

							if (txtApptStartTime != null && txtApptStartTime.Text.Trim().Length > 0)
                            {
                                oldTimeStart = c2r.OverrideWindowStart;
                                newTimeStart = DateTime.Parse(string.Format("1980-01-01 {0}", txtApptStartTime.Text));

                            }
                            if (txtApptEndTime != null && txtApptEndTime.Text.Trim().Length > 0)
                            {
                                oldTimeEnd = c2r.OverrideWindowEnd;
                                newTimeEnd = DateTime.Parse(string.Format("1980-01-01 {0}", txtApptEndTime.Text));
                            }
                        }
                        catch(Exception ex)
                        {

                        }
						if (cbExist && isFanRoute && 
							(oldTimeStart != newTimeStart || oldTimeEnd != newTimeEnd))
						{
							if (GetUserClass() != "ADM")
							{

								//this.TAGNET_PageTop1.ShowErrorMessage($"PRO ({o.PartnerPrimaryOrderID}) . Changing the window on this Crate order is not allowed.");
								//return;
							}
							else
							{

							}
						}


						if (oldTimeStart != newTimeStart || oldTimeEnd != newTimeEnd)
                        {
                            string sql = "exec tagnet_SPNEmailAndSMSNotificationsTimeChange_Delete @jobRecID";
                            SqlCommand cmd = new SqlCommand(sql, (SqlConnection)db.Connection);
                            cmd.Parameters.AddWithValue("@jobRecID", lblJobRecID.Text);
                            cmd.ExecuteNonQuery();
                        }
                        c2r.IsOverrideWindowStartNull = true;
                        if (txtApptStartTime != null && txtApptStartTime.Text.Trim().Length > 0)
                        {
                            try
                            {
                                c2r.OverrideWindowStart = DateTime.Parse(string.Format("1980-01-01 {0}", txtApptStartTime.Text));
                            }
                            catch { }

                        }

                        c2r.IsOverrideWindowEndNull = true;
                        if (txtApptEndTime != null && txtApptEndTime.Text.Trim().Length > 0)
                        {
                            try
                            {
                                c2r.OverrideWindowEnd = DateTime.Parse(string.Format("1980-01-01 {0}", txtApptEndTime.Text));
                            }
                            catch { }

                        }

                        db.tagnet_AppointmentDispatchSPN_Job2ResourceCollection.Save(c2r);
                        //Guid recID = new Guid(lblSelectedResourceID.Text);
                        //tagnet_AppointmentDispatchSPN_DailyResourcesRow dR = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(recID);
                        tagnet_AppointmentSPN_OrdersRow aOrder = db.tagnet_AppointmentSPN_OrdersCollection.GetByPrimaryKey(new Guid(lblJobRecID.Text));
                        string StartTime = "";
                        string EndTime = "";
                        if (txtApptStartTime != null && txtApptStartTime.Text.Trim().Length > 0)
                        {

                            StartTime = txtApptStartTime.Text;

                        }

                        if (txtApptEndTime != null && txtApptEndTime.Text.Trim().Length > 0)
                        {
                            EndTime = txtApptEndTime.Text;

                        }
                    
                        tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow();
                        //spnA.JobRecID = jobs.JobRecID;
                        spnA.JobRecID = c2r.ResourceID;
                        spnA.LogCode = "Update Sort/Target Window";
                        spnA.LogDate = DateTime.Now;
                        spnA.LogID = Guid.NewGuid();
                        int sortOrder;

                        try
                        {
                            sortOrder = (c2r.VehicleLoadOrder as int?) ?? 0;
                        }
                        catch (Exception ex)
                        {
                            sortOrder = 0;
                        }


                        spnA.LogText = string.Format("Updated By: '{0}'. Updated Resource: Sort Order: '{1}' Target Window: FROM '{2}' TO '{3}' PRO#: '{4}' JobControl#: '{5}' Updated Date: '{6}'. "
                            , Page.User.Identity.Name, sortOrder.ToString(), StartTime, EndTime, aOrder.PartnerPrimaryOrderID, aOrder.JobControlNumber, DateTime.Now);
                    
                            
                        db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
                        this.lblUpdateResult.Text = "Updates saved";


                    }
                }

            }

        }

	    public int getDBIntValue(object value, int defaultValue)
	    {
	        if (!Convert.IsDBNull(value))
	        {
	            return (int)value;
	        }
	        else
	        {
	            return defaultValue;
	        }
	    }

        protected void btnDetailUpdateSortOrder_Click(object sender, System.EventArgs e)
		{
			try
			{
				using (TAGNET db = new TAGNET())
				{
                    UpdateJobSortOrder(db);
				} // using db

				// now, repopulate the data grid.
				this.LoadScheduledJobs(-1);
			}
			catch (Exception ex)
			{
				System.Diagnostics.Debug.WriteLine(ex.ToString());
				this.TAGNET_PageTop1.ShowErrorMessage("Could not update the sort order: " + ex.Message);
			}

		}

		protected void bntDeleteResource_Click(object sender, System.EventArgs e)
		{
			try
			{
				using (TAGNET db = new TAGNET())
				{
					Guid resourceID = new Guid(this.lblSelectedResourceID.Text);
					
					// double check one last time that there are not scheduled jobs before we delete
					tagnet_AppointmentDispatchSPN_Job2ResourceRow[] c2r = db.tagnet_AppointmentDispatchSPN_Job2ResourceCollection.GetAsArray(
						"ResourceID = '" + resourceID.ToString() + "'", string.Empty);
					if (c2r != null && c2r.Length > 0) throw new InvalidOperationException("You can not delete a resource when there are jobs associated.");
                    
                    tagnet_AppointmentDispatchSPN_DailyResourcesRow dR = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resourceID);

                    var dailyResourceList = GetDailyResourcesList(resourceID);
                                     
                    string sendEDemandStatus = dR.IsSendToEDemandNull == false ? "On" : "Off";
                    string readyToCallStatus = dR.IsReadyToCallNull == false ? "Yes" : "No";
                    string lockStatus = dR.IsResourceLockedNull == false ? "Locked" : "Unlocked";

				    string strReturnStatus = "";
				    string strEventWindowName = "";
                    var dailyResourceRow = dailyResourceList.FirstOrDefault();

				    if (dailyResourceRow != null)
				    {
                        // found it
                        if (dailyResourceRow.IsReturn != null)
                        {
                            strReturnStatus = dailyResourceRow.IsReturn == true ? "a Return" : "Not a Return";
                        }

				        strEventWindowName = GetDailyResourceEventWindowName(dailyResourceRow.EventWindowID);

				    }

                    db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.DeleteByPrimaryKey(resourceID);

                    tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow();
				    spnA.JobRecID = dR.ResourceID;
				    spnA.LogCode = "Resource Delete";
				    spnA.LogDate = DateTime.Now;
				    spnA.LogID = Guid.NewGuid();
				    //spnA.LogText = string.Format("Deleter: '{0}'. Deleted Resource: EventDate: '{1}' Region: '{2}' Service Provider: '{3}' Route: '{4}' Truck Name: '{5}' Driver: '{6}'. Deleted Date: '{7}' Locked: '{8}'", Page.User.Identity.Name, dR.EventDate, dR.Region, dR.ServiceProviderID, dR.Route, dR.TruckName, dR.DriverUsername, DateTime.Now, dR.IsResourceLockedNull);
                    spnA.LogText = string.Format("Deleted By: '{0}'. Deleted Resource: EventDate: '{1}' Region: '{2}' Service Provider: '{3}' Route: '{4}' Truck Name: '{5}' Event Window: '{6}' Slots: '{7}' Driver: '{8}' ProNum: '{9}' Send To EDemand: '{10}' Ready To Call: '{11}' Return Status: '{12}' Lock Status: '{13}' Notes: '{14}' Deleted Date: '{15}'.", Page.User.Identity.Name, dR.EventDate, dR.Region, dR.ServiceProviderID, dR.Route, dR.TruckName, strEventWindowName, dR.OrderCapacity, dR.DriverUsername, dR.ResourceSpecialInstructions, sendEDemandStatus, readyToCallStatus, strReturnStatus, lockStatus, dR.ResourceNotes, DateTime.Now);
                    db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);

                } // using db

				this.pnlResourceDetailView.Visible = false;
			    this.pnlAuditLog.Visible = false;
				this.pnlCalView.Visible = true;
				SetCalendarFilter();
			}
			catch (Exception ex)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Could not delete this resource: " + ex.Message);
			}
		}

		protected void linkPrintSelectedRouteSheetsAndPaperwork_Click(object sender, System.EventArgs e)
		{
			Guid[] resources;
			if (this.listFilterCalendarView.SelectedValue == "Month")
				resources = this.SPNDispatchMonthView1.CheckedResources;
			else
				resources = this.SPNDispatchWeekView1.CheckedResources;

			if (resources != null && resources.Length > 80)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
				return;
			}

			if (resources != null)
			{
				System.Text.StringBuilder sb = new System.Text.StringBuilder();
				sb.Append("AppointmentDispatchSPN_DriverRouteSheetPDF.aspx?ignore=T");
				foreach (Guid resource in resources)
				{
					sb.AppendFormat("&resource={0}", System.Web.HttpUtility.UrlEncode(resource.ToString()));
				}
				Response.Redirect(sb.ToString());
			}
			else
			{
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
			}
		}

		protected void lnkPrintSelectedCargoPullReports_Click(object sender, System.EventArgs e)
		{
			Guid[] resources;
			if (this.listFilterCalendarView.SelectedValue == "Month")
				resources = this.SPNDispatchMonthView1.CheckedResources;
			else
				resources = this.SPNDispatchWeekView1.CheckedResources;

			if (resources != null && resources.Length > 80)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
				return;
			}

			if (resources != null)
			{
				System.Text.StringBuilder sb = new System.Text.StringBuilder();
				sb.Append("AppointmentDispatchSPN_CargoPullSheet.aspx?print=T");
				foreach (Guid resource in resources)
				{
					sb.AppendFormat("&resource={0}", System.Web.HttpUtility.UrlEncode(resource.ToString()));
				}
				Response.Redirect(sb.ToString());
			}
			else
			{
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
			}
		
		}

		protected void linkMissingPaperworkReport_Click(object sender, System.EventArgs e)
		{
			Guid[] resources;
			if (this.listFilterCalendarView.SelectedValue == "Month")
				resources = this.SPNDispatchMonthView1.CheckedResources;
			else
				resources = this.SPNDispatchWeekView1.CheckedResources;

			if (resources != null && resources.Length > 80)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
				return;
			}

			if (resources != null)
			{
				System.Text.StringBuilder sb = new System.Text.StringBuilder();
				sb.Append("AppointmentDispatchSPN_DriverRouteSheetPDF.aspx?missing=T");
				foreach (Guid resource in resources)
				{
					sb.AppendFormat("&resource={0}", System.Web.HttpUtility.UrlEncode(resource.ToString()));
				}
				Response.Redirect(sb.ToString());
			}
			else
			{
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
			}
		}

		protected void btnFilter_Click(object sender, System.EventArgs e)
		{
			this.SetCalendarFilter();
		}

		protected void btnDetailCopyResourceCopy_Click(object sender, System.EventArgs e)
		{
			// first, some sanity testing
			if (this.listDetailRegion.SelectedIndex == 0)
			{
				this.lblDetailCopyResourceResult.Text = "Please select a region and a route.";
				return;
			}

			if (this.listDetailRoute.SelectedIndex == 0)
			{
				this.lblDetailCopyResourceResult.Text = "Please select a route.";
				return;
			}

			if (this.listDetailWarehouse.SelectedIndex == 0)
			{
				this.lblDetailCopyResourceResult.Text = "Please select a Warehouse.";
				return;
			}
			//if (this.listDetailResourceType.SelectedIndex == 0)
			//{
			//	this.lblDetailCopyResourceResult.Text = "Please select a Resource Type";
			//}

			if (this.txtDetailEventDate.Text == null || this.txtDetailEventDate.Text.Trim().Length == 0)
			{
				this.lblDetailCopyResourceResult.Text = "Please select an event date.";
				return;
			}

			if (this.listDetailCopyResourceWindow.SelectedIndex == 0)
			{
				this.lblDetailCopyResourceResult.Text = "Please select an event window for the copied resource.";
				return;
			}

			if (this.txtDetailTotalSlots.Text == null || this.txtDetailTotalSlots.Text.Trim().Length == 0)
			{
				this.lblDetailCopyResourceResult.Text = "Please enter the total number of slots for this resource";
				return;
			}

			int totalSlots = 0;
			try
			{
				totalSlots = int.Parse(this.txtDetailTotalSlots.Text);
			}
			catch {}
			if (totalSlots <= 0)
			{
				this.lblDetailCopyResourceResult.Text = "The total number of slots must be an integer greater than zero.";
				return;
			}
		    
            Guid recID = Guid.NewGuid();

			tagnet_AppointmentDispatchSPN_DailyResourcesRow dailyResource = new tagnet_AppointmentDispatchSPN_DailyResourcesRow();
			dailyResource.ResourceID = recID;
			dailyResource.EventDate = DateTime.Parse(this.txtDetailCopyResourceDate.Text);
			dailyResource.Region = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.listDetailRegion.SelectedValue);
			dailyResource.ServiceProviderID = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.listDetailWarehouse.SelectedValue);
			dailyResource.Route = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.listDetailRoute.SelectedValue);
			dailyResource.TruckName = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.txtDetailTruckName.Text);
			dailyResource.EventWindowID = int.Parse(this.listDetailCopyResourceWindow.SelectedValue);
			dailyResource.OrderCapacity = int.Parse(this.txtDetailTotalSlots.Text);
            var fromDate = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.txtDetailEventDate.Text);

            dailyResource.ResourceSpecialInstructions = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.txtDetailCopyResourceSpecialInstructions.Text);
			
			if (this.listDetailCopyDriver.Text == null || this.listDetailCopyDriver.Text.Trim().Length == 0)
			{
				dailyResource.DriverUsername = null;
			}
			else
			{
				try
				{
					dailyResource.DriverUsername = this.listDetailCopyDriver.Text;
				}
				catch
				{
					this.lblDetailCopyResourceResult.Text = "Invalid Driver #";
					return;
				}
			}

			
			try
			{
			    

                using (TAGNET db = new TAGNET())
                {
                    var resourceId =
                        new Guid(TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.lblSelectedResourceID.Text));
				    var IsReturn = 0;
				    var IsReturnBy = string.Empty;
				    var IsReturnDate = DateTime.Now;
                    var IsMilitary = 0;
                    var IsMilitaryBy = string.Empty;
                    var IsMilitaryDate = DateTime.Now;

                    var dailyResourceList = GetDailyResourcesList(resourceId);

				    string strReturnStatus = "";
                    string strMilitaryStatus = "";
				    var dailyResourceRow = dailyResourceList.FirstOrDefault();

				    if (dailyResourceRow != null)
				    {
				        // found it
				        if (dailyResourceRow.IsReturn != null)
				        {
				            if (dailyResourceRow.IsReturn == true)
				            {
				                strReturnStatus = "a Return";
				                IsReturn = 1;
				                IsReturnBy = Page.User.Identity.Name;
				            }
				            else
				            {
				                strReturnStatus = "Not a Return";
				                IsReturn = 0;
				                IsReturnBy = string.Empty;
				            }

				        }

                        if (dailyResourceRow.IsMilitary != null)
                        {
                            if (dailyResourceRow.IsMilitary == true)
                            {
                                strMilitaryStatus = "a Military";
                                IsMilitary = 1;
                                IsMilitaryBy = Page.User.Identity.Name;
                            }
                            else
                            {
                                strMilitaryStatus = "Not Military";
                                IsMilitary = 0;
                                IsMilitaryBy = string.Empty;
                            }

                        }

                    }

                    var eventWindowId = int.Parse(this.listDetailCopyResourceWindow.SelectedValue);
                    var strEventWindowName = GetDailyResourceEventWindowName(eventWindowId);

                    //We are not copying certain items from the original resource.
                    DefaultCopiedFlagsFromResource(dailyResource, false);

                    string sendEDemandStatus = dailyResource.IsSendToEDemandNull == false ? "On" : "Off";
				    string readyToCallStatus = dailyResource.IsReadyToCallNull == false ? "Yes" : "No";
				    string lockStatus = dailyResource.IsResourceLockedNull == false ? "Locked" : "Unlocked";

                    db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dailyResource);
                    UpdateDailyResourcesReturn(IsReturn,IsReturnBy,IsReturnDate,dailyResource.ResourceID);
                    UpdateDailyResourcesMilitary(IsMilitary,IsMilitaryBy,IsMilitaryDate, dailyResource.ResourceID);

                    tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow
                    {
                        JobRecID = dailyResource.ResourceID,
                        LogCode = "Resource Copy",
                        LogDate = DateTime.Now,
                        LogID = Guid.NewGuid(),
                        LogText =
                        $"Copied By: '{Page.User.Identity.Name}'. Copied Resource: EventDate: '{dailyResource.EventDate}' Region: '{dailyResource.Region}' Service Provider: '{dailyResource.ServiceProviderID}' Route: '{dailyResource.Route}' Truck Name: '{dailyResource.TruckName}' Event Window: '{strEventWindowName}' Slots: '{dailyResource.OrderCapacity}' Driver: '{dailyResource.DriverUsername}' ProNum: '{dailyResource.ResourceSpecialInstructions}' Send To EDemand: '{sendEDemandStatus}' Ready To Call: '{readyToCallStatus}' Return Status: '{strReturnStatus}' Military Status: '{strMilitaryStatus}' Lock Status: '{lockStatus}' Notes: '{dailyResource.ResourceNotes}' Copied Date: '{DateTime.Now}' Copied From Date: '{fromDate}'."
                    };
                    db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);

                    Utility.ResourceAutomationServiceCall(dailyResource.ResourceID);
                }

			}
			catch (Exception ex)
			{
				if (ex.Message.IndexOf("insert duplicate key row") > -1)
				{
					this.lblDetailCopyResourceResult.Text = "<div style=\"color: #FF0000;\">This would create a duplicate resource. Not Saved.</div>";
					return;
				}
				this.lblDetailCopyResourceResult.Text = "Could not save the record: " + ex.ToString();
				return;
			}

			// If we got this far, let's return a success message
			this.lblDetailCopyResourceResult.Text = string.Format("Successfully copied this resource to {0:M/d/yy} {1}",
				DateTime.Parse(this.txtDetailCopyResourceDate.Text), this.listDetailCopyResourceWindow.SelectedItem.Text);

		}




		protected void lnkPrintSelectedRouteSheets_Click(object sender, System.EventArgs e)
		{
			Guid[] resources;
			if (this.listFilterCalendarView.SelectedValue == "Month")
				resources = this.SPNDispatchMonthView1.CheckedResources;
			else
				resources = this.SPNDispatchWeekView1.CheckedResources;

			if (resources != null && resources.Length > 80)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
				return;
			}

			if (resources != null)
			{
				System.Text.StringBuilder sb = new System.Text.StringBuilder();
				sb.Append("AppointmentDispatchSPN_DriverRouteSheetPDF.aspx?routeSheetOnly=T");
				foreach (Guid resource in resources)
				{
					sb.AppendFormat("&resource={0}", System.Web.HttpUtility.UrlEncode(resource.ToString()));
				}
				Response.Redirect(sb.ToString());
			}
			else
			{
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
			}
		
		}

		protected void btnDetailResetSortOrder_Click(object sender, System.EventArgs e)
		{
		
			try
			{
				int newSort = 1;
				using (TAGNET db = new TAGNET())
				{
					// Let's iterate through the rows, capture the new sort order integers and save them
					foreach (System.Web.UI.WebControls.DataGridItem item in _jobsGrid.Items)
					{
						HyperLink controlNumberLink = (HyperLink) item.FindControl("ControlNumberLink");
						Label lblJobRecID = (Label) item.FindControl("lblJobRecID");
						if (lblJobRecID != null && lblJobRecID.Text.Trim().Length > 0 &&
							controlNumberLink != null && controlNumberLink.Text != null && controlNumberLink.Text.Trim().Length > 0 &&
							lblSelectedResourceID.Text != null && lblSelectedResourceID.Text.Trim().Length > 0)
						{
							try
							{
								new Guid(lblJobRecID.Text);
								new Guid(lblSelectedResourceID.Text);
								decimal.Parse(controlNumberLink.Text);
							}
							catch
							{
								throw new InvalidOperationException("One or more of your parameters are in the wrong format");
							}
							tagnet_AppointmentDispatchSPN_Job2ResourceRow c2r = 
								db.tagnet_AppointmentDispatchSPN_Job2ResourceCollection.GetRow(
								string.Format("JobRecID = '{0}' AND ResourceID = '{1}'", lblJobRecID.Text, lblSelectedResourceID.Text));
							if (c2r != null)
							{
								c2r.VehicleLoadOrder = newSort;
								db.tagnet_AppointmentDispatchSPN_Job2ResourceCollection.Save(c2r);
								this.lblUpdateResult.Text = "Updates saved";
							}
							newSort++;
						}
				
					}
				
				} // using db

				// now, repopulate the data grid.
				this._dgSort = "VehicleLoadOrder";
				this._dgSortDirection = "Asc";
				this.LoadScheduledJobs(-1);
			}
			catch (Exception ex)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Could not update the sort order: " + ex.Message);
			}
		}

		protected void lnkPrintSelectedCargoPullSpreadsheet_Click(object sender, System.EventArgs e)
		{
			Guid[] resources;
			if (this.listFilterCalendarView.SelectedValue == "Month")
				resources = this.SPNDispatchMonthView1.CheckedResources;
			else
				resources = this.SPNDispatchWeekView1.CheckedResources;

			if (resources != null && resources.Length > 80)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
				return;
			}

			if (resources != null)
			{
				System.Text.StringBuilder sb = new System.Text.StringBuilder();
				sb.Append("AppointmentDispatchSPN_CargoPullReport.aspx?print=T");
				foreach (Guid resource in resources)
				{
					sb.AppendFormat("&resource={0}", System.Web.HttpUtility.UrlEncode(resource.ToString()));
				}
				Response.Redirect(sb.ToString());
			}
			else
			{
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
			}
		}

		protected void linkPrintFanInList_Click(object sender, System.EventArgs e)
		{
			Guid[] resources;
			if (this.listFilterCalendarView.SelectedValue == "Month")
				resources = this.SPNDispatchMonthView1.CheckedResources;
			else
				resources = this.SPNDispatchWeekView1.CheckedResources;

			if (resources != null && resources.Length > 80)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
				return;
			}

			if (resources != null)
			{
				System.Text.StringBuilder sb = new System.Text.StringBuilder();
				sb.Append("AppointmentDispatchSPN_CargoPullReport.aspx?print=T&FanInList=T");
				foreach (Guid resource in resources)
				{
					sb.AppendFormat("&resource={0}", System.Web.HttpUtility.UrlEncode(resource.ToString()));
				}
				Response.Redirect(sb.ToString());
			}
			else
			{
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
			}
		
		}

		protected void btnBulkCopy_Click(object sender, System.EventArgs e)
		{
			Guid[] resources;
			if (this.listFilterCalendarView.SelectedValue == "Month")
				resources = this.SPNDispatchMonthView1.CheckedResources;
			else
				resources = this.SPNDispatchWeekView1.CheckedResources;

			if (resources != null && resources.Length > 80)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
				return;
			}

			if (resources != null)
			{

				DateTime newDate = DateTime.Parse(this.txtBulkCopyDate.Text);

				string newDriver = string.Empty;
				try
				{
					//newDriver = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.txtBulkCopyIDP.Text);
				}
				catch {}

				using (TAGNET db = new TAGNET())
				{
					foreach (Guid resource in resources)
					{
						tagnet_AppointmentDispatchSPN_DailyResourcesRow dr = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);

					    var fromDate = dr.EventDate;
					    var IsReturn = 0;
					    var IsReturnBy = string.Empty;
					    var IsReturnDate = DateTime.Now;
                        var IsMilitary = 0;
                        var IsMilitaryBy = string.Empty;
                        var IsMilitaryDate = DateTime.Now;

                        var dailyResourceList = GetDailyResourcesList(resource);

					    string strReturnStatus = "";
                        string strMilitaryStatus = "";
					    var dailyResourceRow = dailyResourceList.FirstOrDefault();

					    if (dailyResourceRow != null)
					    {
					        // found it
					        if (dailyResourceRow.IsReturn != null)
					        {
					            if (dailyResourceRow.IsReturn == true)
                                {
                                    strReturnStatus = "a Return";
                                    IsReturn = 1;
                                    IsReturnBy = Page.User.Identity.Name;
                                }
                                else
                                {
                                    strReturnStatus = "Not a Return";
                                    IsReturn = 0;
                                    IsReturnBy = string.Empty;
                                }

                            }

                            if (dailyResourceRow.IsMilitary != null)
                            {
                                if (dailyResourceRow.IsMilitary == true)
                                {
                                    strMilitaryStatus = "a Military";
                                    IsMilitary = 1;
                                    IsMilitaryBy = Page.User.Identity.Name;
                                }
                                else
                                {
                                    strMilitaryStatus = "Not Military";
                                    IsMilitary = 0;
                                    IsMilitaryBy = string.Empty;
                                }

                            }

                        }
                        
                        if (dr != null)
						{
							dr.ResourceID = Guid.NewGuid();
							dr.EventDate = newDate;
							if (newDriver.Length > 0)
							{
								dr.DriverUsername = newDriver;
							}
							dr.IsResourceLockedNull = true;
							dr.IsSendToEDemandNull = true;
						    dr.IsReadyToCallNull = true;

						    var strEventWindowName = GetDailyResourceEventWindowName(dr.EventWindowID);

                            //We are not copying certain items from the original resource.
						    DefaultCopiedFlagsFromResource(dr, true);

                            string sendEDemandStatus = dr.IsSendToEDemandNull == false ? "On" : "Off";
						    string readyToCallStatus = dr.IsReadyToCallNull == false ? "Yes" : "No";
						    string lockStatus = dr.IsResourceLockedNull == false ? "Locked" : "Unlocked";
			   
                            db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dr);
						    UpdateDailyResourcesReturn(IsReturn, IsReturnBy, IsReturnDate, dr.ResourceID);
                            UpdateDailyResourcesMilitary(IsMilitary, IsMilitaryBy, IsMilitaryDate, dr.ResourceID);


                            tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow
                            {
                                JobRecID = dr.ResourceID,
                                LogCode = "Resource Copy",
                                LogDate = DateTime.Now,
                                LogID = Guid.NewGuid(),
                                LogText = $"Copied By: '{Page.User.Identity.Name}'. Copied Resource: EventDate: '{dr.EventDate}' Region: '{dr.Region}' Service Provider: '{dr.ServiceProviderID}' Route: '{dr.Route}' Truck Name: '{dr.TruckName}' Event Window: '{strEventWindowName}' Slots: '{dr.OrderCapacity}' Driver: '{dr.DriverUsername}' ProNum: '{dr.ResourceSpecialInstructions}' Send To EDemand: '{sendEDemandStatus}' Ready To Call: '{readyToCallStatus}' Return Status: '{strReturnStatus}' 'Military Status: '{strMilitaryStatus}' Lock Status: '{lockStatus}  Notes: '{dr.ResourceNotes}' Copied Date: '{DateTime.Now}' Copied From Date: '{fromDate}'."
                            };
                            db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);

						    Utility.ResourceAutomationServiceCall(dr.ResourceID);
                        }
					} // foeach resource
				}

				this.TAGNET_PageTop1.ShowErrorMessage("The resources you selected have been copied to " + newDate.ToString("M/d/yy") + ".");

			}

			if (this.listFilterCalendarView.SelectedValue == "Month")
				this.SPNDispatchMonthView1.CreateMonth();
			else
				this.SPNDispatchWeekView1.CreateWeek();

		}

	    private void DefaultCopiedFlagsFromResource(tagnet_AppointmentDispatchSPN_DailyResourcesRow copiedResource, bool bulkCopy)
	    {
            //Request: https://org.visualstudio.com/Tagnet/_workitems/edit/984
            //Stakeholder: Eric Smith
            //Date Implemented: 12-DEC-2018
            //copiedResource.TruckName = copiedResource.Route;
	        copiedResource.TruckName = GenerateTruckName(copiedResource.Region, copiedResource.Route, copiedResource.EventDate);
            copiedResource.IsSendToEDemandNull = true;
	        copiedResource.SendToEDemandBy = null;
	        
	        if (bulkCopy)
	        {
	            copiedResource.ResourceSpecialInstructions = null;
                copiedResource.DriverUsername = null;
	            copiedResource.ResourceSpecialInstructions = null;
            }
	    }

	    protected void btnBulkEditSyncOn_Click(object sender, System.EventArgs e)
		{
			Guid[] resources;
			if (this.listFilterCalendarView.SelectedValue == "Month")
				resources = this.SPNDispatchMonthView1.CheckedResources;
			else
				resources = this.SPNDispatchWeekView1.CheckedResources;

			if (resources != null && resources.Length > 80)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
				return;
			}

			if (resources != null)
			{
				using (TAGNET db = new TAGNET())
				{
					foreach (Guid resource in resources)
					{
						tagnet_AppointmentDispatchSPN_DailyResourcesRow dr = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);
						if (dr != null)
						{
							dr.SendToEDemand = DateTime.Now;
							dr.SendToEDemandBy = Page.User.Identity.Name;
							db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dr);

						    tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow();
						    //spnA.JobRecID = jobs.JobRecID;
						    spnA.JobRecID = dr.ResourceID;
						    spnA.LogCode = "Resource SyncOn";
						    spnA.LogDate = DateTime.Now;
						    spnA.LogID = Guid.NewGuid();
						    spnA.LogText = string.Format("SyncOn By: '{0}'. SyncOn Date: '{1}'", Page.User.Identity.Name, DateTime.Now);
						    db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
                        }
					
					}
				}
				
				this.TAGNET_PageTop1.ShowErrorMessage("The Driver Sync has been turned on for the checked resources");

			}

			if (this.listFilterCalendarView.SelectedValue == "Month")
				this.SPNDispatchMonthView1.CreateMonth();
			else
				this.SPNDispatchWeekView1.CreateWeek();
		}

		protected void btnBulkEditSyncOff_Click(object sender, System.EventArgs e)
		{
			Guid[] resources;
			if (this.listFilterCalendarView.SelectedValue == "Month")
				resources = this.SPNDispatchMonthView1.CheckedResources;
			else
				resources = this.SPNDispatchWeekView1.CheckedResources;

			if (resources != null && resources.Length > 80)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
				return;
			}

			if (resources != null)
			{
				using (TAGNET db = new TAGNET())
				{
					foreach (Guid resource in resources)
					{
						tagnet_AppointmentDispatchSPN_DailyResourcesRow dr = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);
						if (dr != null)
						{
							dr.IsSendToEDemandNull = true;
							dr.SendToEDemandBy = null;
							db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dr);

						    tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow();
						    //spnA.JobRecID = jobs.JobRecID;
						    spnA.JobRecID = dr.ResourceID;
						    spnA.LogCode = "Resource SyncOff";
						    spnA.LogDate = DateTime.Now;
						    spnA.LogID = Guid.NewGuid();
						    spnA.LogText = string.Format("SyncOff By: '{0}'. SyncOff Date: '{1}'", Page.User.Identity.Name, DateTime.Now);
						    db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
                        }
					}
				}
				
				this.TAGNET_PageTop1.ShowErrorMessage("The Driver Sync has been turned off for the checked resources");

			}

			if (this.listFilterCalendarView.SelectedValue == "Month")
				this.SPNDispatchMonthView1.CreateMonth();
			else
				this.SPNDispatchWeekView1.CreateWeek();
		
		}

		protected void btnBulkEditLocked_Click(object sender, System.EventArgs e)
		{
			Guid[] resources;
			if (this.listFilterCalendarView.SelectedValue == "Month")
				resources = this.SPNDispatchMonthView1.CheckedResources;
			else
				resources = this.SPNDispatchWeekView1.CheckedResources;

			if (resources != null && resources.Length > 80)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
				return;
			}

			if (resources != null)
			{

				using (TAGNET db = new TAGNET())
				{
					foreach (Guid resource in resources)
					{
						tagnet_AppointmentDispatchSPN_DailyResourcesRow dr = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);
						if (dr != null)
						{
							dr.ResourceLocked = DateTime.Now;
							dr.ResourceLockedBy = Page.User.Identity.Name;
							db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dr);

						    tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow();
						    //spnA.JobRecID = jobs.JobRecID;
						    spnA.JobRecID = dr.ResourceID;
						    spnA.LogCode = "Resource Locked";
						    spnA.LogDate = DateTime.Now;
						    spnA.LogID = Guid.NewGuid();
						    spnA.LogText = string.Format("Locked By: '{0}'. Locked Date: '{1}'", Page.User.Identity.Name, DateTime.Now);
						    db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);

                        }
					
					}
				}
				this.TAGNET_PageTop1.ShowErrorMessage("Checked resources have been locked");

			}

			if (this.listFilterCalendarView.SelectedValue == "Month")
				this.SPNDispatchMonthView1.CreateMonth();
			else
				this.SPNDispatchWeekView1.CreateWeek();
		}

		protected void btnBulkEditUnlocked_Click(object sender, System.EventArgs e)
		{
			Guid[] resources;
			if (this.listFilterCalendarView.SelectedValue == "Month")
				resources = this.SPNDispatchMonthView1.CheckedResources;
			else
				resources = this.SPNDispatchWeekView1.CheckedResources;

			if (resources != null && resources.Length > 80)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
				return;
			}

			if (resources != null)
			{

				using (TAGNET db = new TAGNET())
				{
					foreach (Guid resource in resources)
					{
						tagnet_AppointmentDispatchSPN_DailyResourcesRow dr = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);
						if (dr != null)
						{
							dr.IsResourceLockedNull = true;
							dr.ResourceLockedBy = null;
							db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dr);

						    tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow();
						    //spnA.JobRecID = jobs.JobRecID;
						    spnA.JobRecID = dr.ResourceID;
						    spnA.LogCode = "Resource Unlocked";
						    spnA.LogDate = DateTime.Now;
						    spnA.LogID = Guid.NewGuid();
						    spnA.LogText = string.Format("Unlocked By: '{0}'. Unlocked Date: '{1}'", Page.User.Identity.Name, DateTime.Now);
						    db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
                        }
					}
				}
				this.TAGNET_PageTop1.ShowErrorMessage("Checked resources have been unlocked.");

			}

			if (this.listFilterCalendarView.SelectedValue == "Month")
				this.SPNDispatchMonthView1.CreateMonth();
			else
				this.SPNDispatchWeekView1.CreateWeek();
		}

        protected void btnBulkEditReady_Click(object sender, System.EventArgs e)
        {
            Guid[] resources;
            if (this.listFilterCalendarView.SelectedValue == "Month")
                resources = this.SPNDispatchMonthView1.CheckedResources;
            else
                resources = this.SPNDispatchWeekView1.CheckedResources;

            if (resources != null && resources.Length > 80)
            {
                this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
                if (this.listFilterCalendarView.SelectedValue == "Month")
                    this.SPNDispatchMonthView1.CreateMonth();
                else
                    this.SPNDispatchWeekView1.CreateWeek();
                return;
            }

            if (resources != null)
            {

                using (TAGNET db = new TAGNET())
                {
                    foreach (Guid resource in resources)
                    {
                        tagnet_AppointmentDispatchSPN_DailyResourcesRow dr = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);
                        if (dr != null)
                        {
                            tagnet_AppointmentDispatchSPN_OrderInfoRow[] orders = db.tagnet_AppointmentDispatchSPN_OrderInfoCollection.GetAsArray(
                                string.Format("EventResourceID = '{0}'", resource),
                                "");
                            if (orders != null && orders.Length > 0)
                            {
                                foreach (tagnet_AppointmentDispatchSPN_OrderInfoRow order in orders)
                                {
                                    if(order.IsOverrideWindowEndNull && order.IsOverrideWindowStartNull)
                                    {
                                        this.TAGNET_PageTop1.ShowErrorMessage("You can not set this resource " 
                                            + dr.Region + "/"
                                            + dr.ServiceProviderID  + "/"
                                            + dr.Route + "/"
                                            + dr.TruckName + "/"
                                            + dr.DriverUsername
                                            +" as ready for the NOC to call until all jobs have a delivery window specified.");
                                        return;
                                    }
                                }
                            }
                            //if (!AllWindowTimesPresent())
                            //{
                            //    this.TAGNET_PageTop1.ShowErrorMessage("You can not set this resource as ready for the NOC to call until all jobs have a delivery window specified.");
                            //    return;
                            //}

                            dr.ReadyToCall = DateTime.Now;
                            dr.ReadyToCallBy = Page.User.Identity.Name;

                            db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dr);

                            tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow();
                            //spnA.JobRecID = jobs.JobRecID;
                            spnA.JobRecID = dr.ResourceID;
                            spnA.LogCode = "Resource ReadyToCall";
                            spnA.LogDate = DateTime.Now;
                            spnA.LogID = Guid.NewGuid();
                            spnA.LogText = string.Format("ReadyToCall By: '{0}'. ReadyToCall Date: '{1}'", Page.User.Identity.Name, DateTime.Now);
                            db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
                        }

                        BulkNOCCallProcessing(db,resource);
                    }
                }
                this.TAGNET_PageTop1.ShowErrorMessage("Checked resources' NOC Call status are now Ready To Call.");

            }

            if (this.listFilterCalendarView.SelectedValue == "Month")
                this.SPNDispatchMonthView1.CreateMonth();
            else
                this.SPNDispatchWeekView1.CreateWeek();
        }

        private void BulkNOCCallProcessing(TAGNET db,Guid resource)
        {

            Guid resourceID = resource;
            tagnet_AppointmentDispatchSPN_OrderInfoRow[] orders = db.tagnet_AppointmentDispatchSPN_OrderInfoCollection.GetAsArray(
                string.Format("EventResourceID = '{0}'", resourceID),
                "");
            if (orders != null && orders.Length > 0)
            {
                foreach (tagnet_AppointmentDispatchSPN_OrderInfoRow order in orders)
                {
                    switch (order.OrderState)
                    {
                        case 1:
                        case 2:
                        case 3:
                        case 15:
                        case 23:
                        case 24:
                            MoveToReadyToCall(order, db);
                            break;
                    }
                }
            }


        }

        protected void btnBulkEditNotReady_Click(object sender, System.EventArgs e)
        {
            Guid[] resources;
            if (this.listFilterCalendarView.SelectedValue == "Month")
                resources = this.SPNDispatchMonthView1.CheckedResources;
            else
                resources = this.SPNDispatchWeekView1.CheckedResources;

            if (resources != null && resources.Length > 80)
            {
                this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
                if (this.listFilterCalendarView.SelectedValue == "Month")
                    this.SPNDispatchMonthView1.CreateMonth();
                else
                    this.SPNDispatchWeekView1.CreateWeek();
                return;
            }

            if (resources != null)
            {

                using (TAGNET db = new TAGNET())
                {
                    foreach (Guid resource in resources)
                    {
                        tagnet_AppointmentDispatchSPN_DailyResourcesRow dr = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);
                        if (dr != null)
                        {
                            dr.IsReadyToCallNull = true;
                            dr.ReadyToCallBy = null;

                            db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dr);

                            tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow();
                            //spnA.JobRecID = jobs.JobRecID;
                            spnA.JobRecID = dr.ResourceID;
                            spnA.LogCode = "Resource NotReady";
                            spnA.LogDate = DateTime.Now;
                            spnA.LogID = Guid.NewGuid();
                            spnA.LogText = string.Format("NotReady By: '{0}'. NotReady Date: '{1}'", Page.User.Identity.Name, DateTime.Now);
                            db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
                        }
                    }
                }
                this.TAGNET_PageTop1.ShowErrorMessage("Checked resources' NOC Call status are now Not Ready.");

            }

            if (this.listFilterCalendarView.SelectedValue == "Month")
                this.SPNDispatchMonthView1.CreateMonth();
            else
                this.SPNDispatchWeekView1.CreateWeek();
        }

        protected void btnBulkEditReturn_Click(object sender, System.EventArgs e)
        {
            Guid[] resources;
            if (this.listFilterCalendarView.SelectedValue == "Month")
                resources = this.SPNDispatchMonthView1.CheckedResources;
            else
                resources = this.SPNDispatchWeekView1.CheckedResources;

            if (resources != null && resources.Length > 80)
            {
                this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
                if (this.listFilterCalendarView.SelectedValue == "Month")
                    this.SPNDispatchMonthView1.CreateMonth();
                else
                    this.SPNDispatchWeekView1.CreateWeek();
                return;
            }

            if (resources != null)
            {

                using (TAGNET db = new TAGNET())
                {
                    foreach (Guid resource in resources)
                    {
                        tagnet_AppointmentDispatchSPN_DailyResourcesRow dr = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);

                        var IsReturn = 1;
                        var IsReturnBy = Page.User.Identity.Name; ;
                        var IsReturnDate = DateTime.Now;

                        if (dr != null)
                        {
                            UpdateDailyResourcesReturn(IsReturn, IsReturnBy, IsReturnDate, resource);

                            //db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dr);

                            tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow
                            {
                                JobRecID = dr.ResourceID,
                                LogCode = "Resource Return",
                                LogDate = DateTime.Now,
                                LogID = Guid.NewGuid(),
                                LogText =
                                    $"Return Status Changed By: '{Page.User.Identity.Name}'. Return Status Changed Date: '{DateTime.Now}'"
                            };
                            db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
                        }
                    }
                }
                this.TAGNET_PageTop1.ShowErrorMessage("Checked resources' Return status are now A Return.");

            }

            if (this.listFilterCalendarView.SelectedValue == "Month")
                this.SPNDispatchMonthView1.CreateMonth();
            else
                this.SPNDispatchWeekView1.CreateWeek();
        }

        protected void btnBulkEditNotReturn_Click(object sender, System.EventArgs e)
        {
            Guid[] resources;
            if (this.listFilterCalendarView.SelectedValue == "Month")
                resources = this.SPNDispatchMonthView1.CheckedResources;
            else
                resources = this.SPNDispatchWeekView1.CheckedResources;

            if (resources != null && resources.Length > 80)
            {
                this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
                if (this.listFilterCalendarView.SelectedValue == "Month")
                    this.SPNDispatchMonthView1.CreateMonth();
                else
                    this.SPNDispatchWeekView1.CreateWeek();
                return;
            }

            if (resources != null)
            {

                using (TAGNET db = new TAGNET())
                {
                    foreach (Guid resource in resources)
                    {
                        tagnet_AppointmentDispatchSPN_DailyResourcesRow dr = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);

                        var IsReturn = 0;
                        var IsReturnBy = Page.User.Identity.Name; ;
                        var IsReturnDate = DateTime.Now;
                        if (dr != null)
                        {

                            UpdateDailyResourcesReturn(IsReturn, IsReturnBy, IsReturnDate, resource);



                            //dr.IsReadyToCallNull = true;
                            //dr.ReadyToCallBy = null;

                            //db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dr);

                            tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow
                            {
                                //spnA.JobRecID = jobs.JobRecID;
                                JobRecID = dr.ResourceID,
                                LogCode = "Resource NotReturn",
                                LogDate = DateTime.Now,
                                LogID = Guid.NewGuid(),
                                LogText =
                                    $"Not A Return Status Changed By: '{Page.User.Identity.Name}'. Not A Return Status Changed Date: '{DateTime.Now}'"
                            };
                            db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
                        }
                    }
                }
                this.TAGNET_PageTop1.ShowErrorMessage("Checked resources' Return status are now Not A Return.");

            }

            if (this.listFilterCalendarView.SelectedValue == "Month")
                this.SPNDispatchMonthView1.CreateMonth();
            else
                this.SPNDispatchWeekView1.CreateWeek();
        }

        protected void btnBulkEditMilitary_Click(object sender, System.EventArgs e)
        {
            Guid[] resources;
            if (this.listFilterCalendarView.SelectedValue == "Month")
                resources = this.SPNDispatchMonthView1.CheckedResources;
            else
                resources = this.SPNDispatchWeekView1.CheckedResources;

            if (resources != null && resources.Length > 80)
            {
                this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
                if (this.listFilterCalendarView.SelectedValue == "Month")
                    this.SPNDispatchMonthView1.CreateMonth();
                else
                    this.SPNDispatchWeekView1.CreateWeek();
                return;
            }

            if (resources != null)
            {

                using (TAGNET db = new TAGNET())
                {
                    foreach (Guid resource in resources)
                    {
                        tagnet_AppointmentDispatchSPN_DailyResourcesRow dr = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);

                        var IsMilitary = 1;
                        var IsMilitaryBy = Page.User.Identity.Name; ;
                        var IsMilitaryDate = DateTime.Now;

                        if (dr != null)
                        {
                            UpdateDailyResourcesMilitary(IsMilitary, IsMilitaryBy, IsMilitaryDate, resource);

                            //db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dr);

                            tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow
                            {
                                JobRecID = dr.ResourceID,
                                LogCode = "Resource Military",
                                LogDate = DateTime.Now,
                                LogID = Guid.NewGuid(),
                                LogText =
                                    $"Military Status Changed By: '{Page.User.Identity.Name}'. Military Status Changed Date: '{DateTime.Now}'"
                            };
                            db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
                        }
                    }
                }
                this.TAGNET_PageTop1.ShowErrorMessage("Checked resources' Military status are now A Military.");

            }

            if (this.listFilterCalendarView.SelectedValue == "Month")
                this.SPNDispatchMonthView1.CreateMonth();
            else
                this.SPNDispatchWeekView1.CreateWeek();
        }

        protected void btnBulkEditNotMilitary_Click(object sender, System.EventArgs e)
        {
            Guid[] resources;
            if (this.listFilterCalendarView.SelectedValue == "Month")
                resources = this.SPNDispatchMonthView1.CheckedResources;
            else
                resources = this.SPNDispatchWeekView1.CheckedResources;

            if (resources != null && resources.Length > 80)
            {
                this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
                if (this.listFilterCalendarView.SelectedValue == "Month")
                    this.SPNDispatchMonthView1.CreateMonth();
                else
                    this.SPNDispatchWeekView1.CreateWeek();
                return;
            }

            if (resources != null)
            {

                using (TAGNET db = new TAGNET())
                {
                    foreach (Guid resource in resources)
                    {
                        tagnet_AppointmentDispatchSPN_DailyResourcesRow dr = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);

                        var IsMilitary = 0;
                        var IsMilitaryBy = Page.User.Identity.Name; ;
                        var IsMilitaryDate = DateTime.Now;
                        if (dr != null)
                        {

                            UpdateDailyResourcesMilitary(IsMilitary, IsMilitaryBy, IsMilitaryDate, resource);



                            //dr.IsReadyToCallNull = true;
                            //dr.ReadyToCallBy = null;

                            //db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dr);

                            tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow
                            {
                                //spnA.JobRecID = jobs.JobRecID;
                                JobRecID = dr.ResourceID,
                                LogCode = "Resource NotMilitary",
                                LogDate = DateTime.Now,
                                LogID = Guid.NewGuid(),
                                LogText =
                                    $"Not A Military Status Changed By: '{Page.User.Identity.Name}'. Not A Military Status Changed Date: '{DateTime.Now}'"
                            };
                            db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
                        }
                    }
                }
                this.TAGNET_PageTop1.ShowErrorMessage("Checked resources' Military status are now Not A Military.");

            }

            if (this.listFilterCalendarView.SelectedValue == "Month")
                this.SPNDispatchMonthView1.CreateMonth();
            else
                this.SPNDispatchWeekView1.CreateWeek();
        }

        protected void btnBulkEditAssign_Click(object sender, System.EventArgs e)
		{
			Guid[] resources;
			if (this.listFilterCalendarView.SelectedValue == "Month")
				resources = this.SPNDispatchMonthView1.CheckedResources;
			else
				resources = this.SPNDispatchWeekView1.CheckedResources;

			if (resources != null && resources.Length > 80)
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
				if (this.listFilterCalendarView.SelectedValue == "Month")
					this.SPNDispatchMonthView1.CreateMonth();
				else
					this.SPNDispatchWeekView1.CreateWeek();
				return;
			}

			if (resources != null)
			{
                string newIDP = string.Empty;
				try
				{
					newIDP = TechMonkeyDesign.Utility.SqlInjectionAttackCheck(this.txtBulkEditAssignIDP.Text);
				}
				catch {}

				using (TAGNET db = new TAGNET())
				{
					foreach (Guid resource in resources)
					{
						tagnet_AppointmentDispatchSPN_DailyResourcesRow dr = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);
						if (dr != null)
						{
							if (newIDP.Length == 0)
							{
								dr.DriverUsername = null;
							}
							else
							{
								dr.DriverUsername = newIDP;
							}
							
							db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.Save(dr);

						    tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow();
						    //spnA.JobRecID = jobs.JobRecID;
						    spnA.JobRecID = dr.ResourceID;
						    spnA.LogCode = "Resource Driver Assigned";
						    spnA.LogDate = DateTime.Now;
						    spnA.LogID = Guid.NewGuid();
						    spnA.LogText = string.Format("Assigned By: '{0}'. Driver: '{1}'. Assigned Date: '{2}'", Page.User.Identity.Name, dr.DriverUsername, DateTime.Now);
						    db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);

                        }
					
					}
				}
				this.TAGNET_PageTop1.ShowErrorMessage("The IDP has been assigned to all checked resources");

			}

			if (this.listFilterCalendarView.SelectedValue == "Month")
				this.SPNDispatchMonthView1.CreateMonth();
			else
				this.SPNDispatchWeekView1.CreateWeek();
		}

		protected void btnReschedule_Click(object sender, System.EventArgs e)
		{
			txtReasonRescheduleOrder.Value = txtReasonRescheduleOrder.Value?.Trim();

			int chkCount = 0;
			var sameDayReschedule = false;
			var isWindowChange = false;

			#region Married order objects

			var wasResourceSaved = false;
            List<Guid> jobRecIds = new List<Guid>();
            List<string> bannedControlNumbers = new List<string>();
            var ws = new Api.WebService();

			#endregion

			try
			{
				Guid resourceID = new Guid(this.listRescheduleResource.SelectedValue);

				if (resourceID == Guid.Empty)
				{
					this.TAGNET_PageTop1.ShowErrorMessage("You Must choose a resource before you reschedule these jobs.");
					return;
				}

				using (TAGNET db = new TAGNET())
				{
					Guid recID = Guid.Empty;
					if (this.lblSelectedResourceID.Text != null && this.lblSelectedResourceID.Text.Trim().Length > 0)
					{
						recID = new Guid(this.lblSelectedResourceID.Text);
					}
					tagnet_AppointmentDispatchSPN_DailyResourcesRow dR = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(recID);
					tagnet_AppointmentDispatchSPN_DailyResourcesRow dRReschedule = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resourceID);

					AppointmentUtilities.ADDProcessing addProc = new AppointmentUtilities.ADDProcessing(db);
					var currentResourceDate = dR.EventDate.Date;
					var rescheduleResourceDate = dRReschedule.EventDate.Date;

					if (currentResourceDate == rescheduleResourceDate)
					{
						sameDayReschedule = true;
					}

					var currentWindow = dR.EventWindowID;
					var rescheduleWindow = dRReschedule.EventWindowID;

					tagnet_AppointmentDispatchSPN_EventWindowsRow currentWindowDetails = db.tagnet_AppointmentDispatchSPN_EventWindowsCollection.GetByPrimaryKey(currentWindow);
					tagnet_AppointmentDispatchSPN_EventWindowsRow rescheduleWindowDetails = db.tagnet_AppointmentDispatchSPN_EventWindowsCollection.GetByPrimaryKey(rescheduleWindow);

					if ((currentWindowDetails.StartTime != rescheduleWindowDetails.StartTime) || (currentWindowDetails.EndTime != rescheduleWindowDetails.EndTime))
					{
						isWindowChange = true;
					}

					if (!sameDayReschedule)
					{
						if (listNoteCodesRescheduleState.SelectedValue == "None")
						{
							this.TAGNET_PageTop1.ShowErrorMessage("Please select a reason on why you are rescheduling the order(s).");
							return;
						}

						if (string.IsNullOrWhiteSpace(txtReasonRescheduleOrder.Value))
						{
							this.TAGNET_PageTop1.ShowErrorMessage("Please provide a reason on why you are rescheduling the order(s).");
							return;
						}

						if (txtReasonRescheduleOrder.Value.Length <= 20)
						{
							this.TAGNET_PageTop1.ShowErrorMessage("Please be more specific on the reason why you are rescheduling and detail the new date customer service can offer.");
							return;
						}


					}


                    #region Married order check

                    //colecting all jobrecids we need to check first.
                    //if one of the selected orders is a child order, we will not allow a bulk update.
                    //the foreach loop that updates the schedule is not wrapped in a transaction. this is why we need to check the jobs here.
                    foreach (DataGridItem dgi in this._jobsGrid.Items)
					{
						//only check the orders that have a ticked checkbox.
						CheckBox chk = (CheckBox)dgi.FindControl("chkJob");
						if (!chk.Checked)
							continue;

						Label lblJobRecID = (Label)dgi.FindControl("lblJobRecID");
						Guid jobRecID = new Guid(lblJobRecID.Text);
						jobRecIds.Add(jobRecID);

						if (!ws.IsOkUpdateScheduling(jobRecID, Util.MarriedActions.Schedule))
						{
							var jcn = (Label)dgi.FindControl("lblJobControlNumber");
							bannedControlNumbers.Add(jcn.Text);
						}
					}

					if (bannedControlNumbers.Any())
					{
						this.TAGNET_PageTop1.ShowErrorMessage($"The following Jobs are categorized as child orders. Altering their schedule is not allowed: {string.Join(",", bannedControlNumbers)}");
						return;
					}

					#endregion

					foreach (DataGridItem dgi in this._jobsGrid.Items)
					{


						CheckBox chk = (CheckBox)dgi.FindControl("chkJob");
						Label lblJobRecID = (Label)dgi.FindControl("lblJobRecID");
						Label lblJobControlNumber = (Label)dgi.FindControl("lblJobControlNumber");
						var partnerID = 0;
						var isCB = false;
						var isFanRoute = false;
						var isFanRouteResourceTo = false;

						if (chk.Checked)
						{
							tagnet_AppointmentSPN_OrdersRow o = db.tagnet_AppointmentSPN_OrdersCollection.GetByPrimaryKey(Guid.Parse(lblJobRecID.Text));
							if (o != null)
							{
								partnerID = o.PartnerID;
								string sqlCB = $"SELECT * FROM tagnet_AppointmentSPN_Partners WHERE PartnerID = {partnerID}";
								SqlConnection sqlConCB = (SqlConnection)db.Connection;
								if (sqlConCB.State != ConnectionState.Open) sqlConCB.Open();
								SqlCommand cmdCB = new SqlCommand(sqlCB, sqlConCB);
								SqlDataAdapter daCB = new SqlDataAdapter(cmdCB);
								DataTable dtCB = new DataTable();
								daCB.Fill(dtCB);
								//if (sqlConCB.State == ConnectionState.Open) sqlConCB.Close();
								if (dtCB != null && dtCB.Rows.Count > 0)
								{
									var partnerName = dtCB.Rows[0]["PartnerName"].ToString().ToUpper();
									if (partnerName.Contains("CRATE") || partnerName.Contains("TEST") || partnerID == 304 || partnerID == 339 || partnerID == 341 || partnerID == 343)
									{
										isCB = true;

									}
								}
							}

							tagnet_AppointmentDispatchSPN_DailyResourcesRow resourceTo = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resourceID);

							using (var repo = RepositoryFactory.GetRepository(new TAGNETPRODModel()))
							{
								var routeRecord = repo.RunQuery<tagnet_Geo_RoutesSPN>(p => p.ServiceProviderID == dR.ServiceProviderID
																						&& p.Region == dR.Region
																						&& p.RouteID == dR.Route).FirstOrDefault();
								if (routeRecord == null)
								{

								}
								else
								{
									if (routeRecord.IsMultiDayRoute == true)
									{
										isFanRoute = true;
									}
								}

								var routeRecordResourceTo = repo.RunQuery<tagnet_Geo_RoutesSPN>(p => p.ServiceProviderID == resourceTo.ServiceProviderID
																						&& p.Region == resourceTo.Region
																						&& p.RouteID == resourceTo.Route).FirstOrDefault();
								if (routeRecordResourceTo == null)
								{

								}
								else
								{
									if (routeRecordResourceTo.IsMultiDayRoute == true)
									{
										isFanRouteResourceTo = true;
									}
								}
							}


							if (isCB && !isFanRoute && isFanRouteResourceTo)
							{
								if (GetUserClass() != "ADM")
								{

									AddNote(o.PartnerID, o.PartnerPrimaryOrderID, "IN", $"User {Page.User.Identity.Name} attempted to reschedule this resource from a NON-FAN resource to a FAN resource.", Page.User.Identity.Name);
									this.TAGNET_PageTop1.ShowErrorMessage($"PRO ({o.PartnerPrimaryOrderID}) .This is a critical delivery that cannot be rescheduled.  Please work on a solution to make sure this delivers on the scheduled date as expected. If you are absolutely unable to deliver this as scheduled, contact our escalations team at 720-605-0371. They will work with you to resolve this issue.");
									return;
								}
								else
								{

								}
							}

							//Grab current event date by JobRecID
							var originalScheduledDate = dR.EventDate.ToShortDateString();
							//Check if exist in order2parameters, if not, then Insert into order2params table as original scheduled date.
							string sqlosd = "exec SP_tagnet_Order2Parameters_OriginalScheduledDateInsert @jobRecID, @originalScheduledDate";
							SqlCommand cmdosd = new SqlCommand(sqlosd, (SqlConnection)db.Connection);
							cmdosd.Parameters.AddWithValue("@jobRecID", lblJobRecID.Text);
							cmdosd.Parameters.AddWithValue("@originalScheduledDate", originalScheduledDate);
							cmdosd.ExecuteNonQuery();

							tagnet_AppointmentDispatchSPN_Job2ResourceRow c2r = db.tagnet_AppointmentDispatchSPN_Job2ResourceCollection.GetByPrimaryKey(new Guid(lblJobRecID.Text));
							if (c2r != null)
							{
								c2r.ResourceID = resourceID;
								db.tagnet_AppointmentDispatchSPN_Job2ResourceCollection.Save(c2r);
								chkCount++;

								string sql = "exec tagnet_SPNEmailAndSMSNotificationsScheduleChange_Delete @jobRecID";
								SqlCommand cmd = new SqlCommand(sql, (SqlConnection)db.Connection);
								cmd.Parameters.AddWithValue("@jobRecID", lblJobRecID.Text);
								cmd.ExecuteNonQuery();
							}

							tagnet_AppointmentSPN_OrdersRow aOrder = db.tagnet_AppointmentSPN_OrdersCollection.GetByPrimaryKey(new Guid(lblJobRecID.Text));
							if (aOrder != null)
							{
								var noteCode = "";

								noteCode = listNoteCodesRescheduleState.Items.Count > 0 ? listNoteCodesRescheduleState.SelectedValue : null;

								//string sqlRescheduleCount = $"SELECT COUNT(*) AS ReschedulingCount FROM tagnet_AppointmentSPN_OrderNotes WHERE PartnerID = {aOrder.PartnerID} AND PartnerPrimaryOrderID = '{aOrder.PartnerPrimaryOrderID}' AND NoteCode IN ('RH','SR','RI','WI','CC', 'TB')";
								//SqlConnection sqlConRC = (SqlConnection)db.Connection;
								//if (sqlConRC.State != ConnectionState.Open) sqlConRC.Open();
								//SqlCommand cmdRC = new SqlCommand(sqlRescheduleCount, sqlConRC);
								//SqlDataAdapter daRC = new SqlDataAdapter(cmdRC);
								//DataTable dtRC = new DataTable();
								//daRC.Fill(dtRC);

								//var rescheduleCount = 0;
								//try
								//{
								//	rescheduleCount = int.Parse(dtRC.Rows[0]["ReschedulingCount"].ToString());

								//	if (rescheduleCount == 1)
								//	{
								//		if (GetUserClass() != "ADM")
								//		{
								//			AddNote(aOrder.PartnerID, aOrder.PartnerPrimaryOrderID, "IN", $"User {Page.User.Identity.Name} attempted to unschedule this order", Page.User.Identity.Name);

								//			this.TAGNET_PageTop1.ShowErrorMessage($"PRO ({aOrder.PartnerPrimaryOrderID}) .This is a critical delivery that cannot be rescheduled.  Please work on a solution to make sure this delivers on the scheduled date as expected. If you are absolutely unable to deliver this as scheduled, contact our escalations team at 720-605-0371. They will work with you to resolve this issue.");
								//			return;
								//		}
								//	}
								//	if (rescheduleCount == 2)
								//	{
								//		//btnUnschedule.OnClientClick = string.Format("javascript:if(confirm('Are you sure you want to delete this note?')) return true;");

								//	}

								//	if (rescheduleCount >= 3)
								//	{
								//		if (GetUserClass() != "ADM")
								//		{
								//			//Insert NA notecode and enroll in autoscheduling but only apology email?
								//			AddNote(aOrder.PartnerID, aOrder.PartnerPrimaryOrderID, "NA", txtReasonUnscheduleOrder.Value, Page.User.Identity.Name);

								//			this.TAGNET_PageTop1.ShowErrorMessage($"Order ({aOrder.PartnerPrimaryOrderID}) has already been rescheduled 3 times, in order to reschedule this order again you will need to reach out to your Regional Manager.");
								//			return;
								//		}
								//	}
								//}
								//catch (Exception ex)
								//{
								//	this.TAGNET_PageTop1.ShowErrorMessage(ex.ToString());

								//}

								using (var dbModel = new TAGNETPRODModel())
								{

									//dbModel.SP_tagnet_AppointmentDispatchSPN_RouteScheduling_UnscheduleOrderActionsTemp(aOrder.JobRecID
									//																				, aOrder.PartnerID
									//																				, aOrder.PartnerPrimaryOrderID
									//																				, txtReasonRescheduleOrder.Value
									//																				, Page.User.Identity.Name
									//																				, noteCode);

									//Checks if RE notecode exists

									var noteCodeCount = dbModel.SP_tagnet_Unschedule_CheckNoteCodeExist(aOrder.PartnerPrimaryOrderID, aOrder.PartnerID).ToList().Count;

									var eventId = 47;
									var eventQualifierNameParam = "SCHDL-LINK";

									if (isWindowChange)
									{
										string sql = "exec SP_tagnet_RescheduleActionsNotificationQueue @jobRecId, @previousResourceId,	@newResourceId";
										SqlCommand cmd = new SqlCommand(sql, (SqlConnection)db.Connection);
										cmd.Parameters.AddWithValue("@jobRecId", aOrder.JobRecID);
										cmd.Parameters.AddWithValue("@previousResourceId", recID);
										cmd.Parameters.AddWithValue("@newResourceId", resourceID);
										cmd.ExecuteNonQuery();
									}

								}

								db.tagnet_AppointmentSPN_OrdersCollection.Save(aOrder);

								if (sameDayReschedule)
								{
									noteCode = "IN";
								}
								AddNote(aOrder.PartnerID, aOrder.PartnerPrimaryOrderID, noteCode, $"User {Page.User.Identity.Name} rescheduled this order from {dR.EventDate} to {this.listRescheduleResource.SelectedItem.Text} by {Page.User.Identity.Name}. Reason: {txtReasonRescheduleOrder.Value}", Page.User.Identity.Name);

								tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow();
								//spnA.JobRecID = aOrder.JobRecID;
								spnA.JobRecID = resourceID;
								spnA.LogCode = "Resource Reschedule";
								spnA.LogDate = DateTime.Now;
								spnA.LogID = Guid.NewGuid();
								//From '1/31/2018 12:00:00 AM' TO '1/27/18 07:00 to 19:00 Los Angeles/Los angele Truck #1 no pick ups on saturday'
								spnA.LogText = string.Format("User: {0}  rescheduled this job '{1}'. From '{2} {3}/{4}/{5} {6}' TO '{7}'. Reschedule Date: {8}", Page.User.Identity.Name, aOrder.JobControlNumber, dR.EventDate, dR.Region, dR.Route, dR.TruckName, dR.ResourceSpecialInstructions, this.listRescheduleResource.SelectedItem.Text, DateTime.Now);
								db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);

								wasResourceSaved = true;
							}

						}
					} // foreach dgi
				}
			}
			catch (Exception ex)
			{
				System.Diagnostics.Debug.WriteLine(ex.ToString());
				this.TAGNET_PageTop1.ShowErrorMessage("Unable to Reschedule: " + ex.Message);
			}
			finally
			{
				if(wasResourceSaved)
                {
                    jobRecIds.ForEach(jobRecId =>
                    {
                        ws.PropagateScheduling(jobRecId, Util.MarriedActions.Reschedule);
                    });
                }
			}

			this.LoadScheduledJobs(-1);

			this.TAGNET_PageTop1.ShowErrorMessage(string.Format("{0} jobs were moved to the {1} resource.",
				chkCount,
				this.listRescheduleResource.SelectedItem.Text));
		}

		protected void btnUnschedule_Click(object sender, System.EventArgs e)
		{
            txtReasonUnscheduleOrder.Value = txtReasonUnscheduleOrder.Value?.Trim();

			if (listNoteCodesUnscheduleState.SelectedValue == "None")
			{
				this.TAGNET_PageTop1.ShowErrorMessage("Please select a reason on why you are unscheduling the order(s).");
				return;
			}

            if (string.IsNullOrWhiteSpace(txtReasonUnscheduleOrder.Value))
            {
                this.TAGNET_PageTop1.ShowErrorMessage("Please provide a reason on why you are unscheduling the order(s).");
                return;
			}

            if (txtReasonUnscheduleOrder.Value.Length <= 20)
            {
                this.TAGNET_PageTop1.ShowErrorMessage("Please be more specific on the reason why you are unscheduling and detail the new date customer service can offer.");
                return;
			}

            #region Married order objects

            var wasResourceSaved = false;
            List<Guid> jobRecIds = new List<Guid>();
            List<string> bannedControlNumbers = new List<string>();
            var ws = new Api.WebService();

            #endregion

            try
            {
				using (TAGNET db = new TAGNET())
				{

                    #region Married order check

                    //colecting all jobrecids we need to check first.
                    //if one of the selected orders is a child order, we will not allow a bulk update.
                    ////the foreach loop that updates the schedule is not wrapped in a transaction. this is why we need to check the jobs here.
                    foreach (DataGridItem dgi in this._jobsGrid.Items)
                    {
                        //only check the orders that have a ticked checkbox.
                        CheckBox chk = (CheckBox)dgi.FindControl("chkJob");
                        if (!chk.Checked)
                            continue;

                        Label lblJobRecID = (Label)dgi.FindControl("lblJobRecID");
                        Guid jobRecID = new Guid(lblJobRecID.Text);
                        jobRecIds.Add(jobRecID);

                        if (!ws.IsOkUpdateScheduling(jobRecID, Util.MarriedActions.Schedule))
                        {
                            var jcn = (Label)dgi.FindControl("lblJobControlNumber");
                            bannedControlNumbers.Add(jcn.Text);
                        }
                    }

                    if (bannedControlNumbers.Any())
                    {
                        this.TAGNET_PageTop1.ShowErrorMessage($"The following Jobs are categorized as child orders. Altering their schedule is not allowed: {string.Join(",", bannedControlNumbers)}");
                        return;
                    }

                    #endregion

                    AppointmentUtilities.ADDProcessing addProc = new AppointmentUtilities.ADDProcessing(db);

					foreach (DataGridItem dgi in this._jobsGrid.Items)
					{

						CheckBox chk = (CheckBox)dgi.FindControl("chkJob");
						Label lblJobRecID = (Label)dgi.FindControl("lblJobRecID");
						if (chk.Checked)
						{

							tagnet_AppointmentDispatchSPN_Job2ResourceRow c2r = db.tagnet_AppointmentDispatchSPN_Job2ResourceCollection.GetByPrimaryKey(new Guid(lblJobRecID.Text));

							var resourceID = c2r.ResourceID;

							tagnet_AppointmentSPN_OrdersRow aOrder = db.tagnet_AppointmentSPN_OrdersCollection.GetByPrimaryKey(new Guid(lblJobRecID.Text));

						    var recID = new Guid(this.lblSelectedResourceID.Text);
                            tagnet_AppointmentDispatchSPN_DailyResourcesRow dR = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(recID);

                            if (aOrder != null)
                            {
								var noteCode = "";

								noteCode = listNoteCodesUnscheduleState.Items.Count > 0 ? listNoteCodesUnscheduleState.SelectedValue : null;

								var maxNumberUnschedules = 3;

								string sqlPartnerUnscheduleMax = $"select MaxNumberUnschedules from config.tagnet_AppointmentSPN_PartnerUnscheduleParameters WHERE partnerid = {aOrder.PartnerID}";
								SqlConnection sqlConPUM = (SqlConnection)db.Connection;
								if (sqlConPUM.State != ConnectionState.Open) sqlConPUM.Open();
								SqlCommand cmdPUM = new SqlCommand(sqlPartnerUnscheduleMax, sqlConPUM);
								SqlDataAdapter daPUM = new SqlDataAdapter(cmdPUM);
								DataTable dtPUM = new DataTable();
								daPUM.Fill(dtPUM);
					
								if (dtPUM != null && dtPUM.Rows.Count > 0)
								{
									try
									{
										maxNumberUnschedules = int.Parse(dtPUM.Rows[0]["MaxNumberUnschedules"].ToString());


									}catch(Exception ex)
									{
										this.TAGNET_PageTop1.ShowErrorMessage(ex.ToString());
									}

								}
								else
								{

								}

								if(maxNumberUnschedules == 0)
								{
									if (GetUserClass() != "ADM")
									{
										AddNote(aOrder.PartnerID, aOrder.PartnerPrimaryOrderID, "IN", $"User {Page.User.Identity.Name} attempted to unschedule this order", Page.User.Identity.Name);
										this.TAGNET_PageTop1.ShowErrorMessage($"PRO ({aOrder.PartnerPrimaryOrderID}) .This is a critical delivery that cannot be rescheduled.  Please work on a solution to make sure this delivers on the scheduled date as expected. If you are absolutely unable to deliver this as scheduled, contact our escalations team at 720-605-0371. They will work with you to resolve this issue.");
										return;
									}
									else
									{

									}
								}

								string sqlRescheduleCount = $"SELECT COUNT(*) AS ReschedulingCount FROM tagnet_AppointmentSPN_OrderNotes WHERE PartnerID = {aOrder.PartnerID} AND PartnerPrimaryOrderID = '{aOrder.PartnerPrimaryOrderID}' AND NoteCode IN ('RH','SR','RI','WI','CC', 'TB')";
								SqlConnection sqlConRC = (SqlConnection)db.Connection;
								if (sqlConRC.State != ConnectionState.Open) sqlConRC.Open();
								SqlCommand cmdRC = new SqlCommand(sqlRescheduleCount, sqlConRC);
								SqlDataAdapter daRC = new SqlDataAdapter(cmdRC);
								DataTable dtRC = new DataTable();
								daRC.Fill(dtRC);

								var rescheduleCount = 0;
								try
								{
									rescheduleCount = int.Parse(dtRC.Rows[0]["ReschedulingCount"].ToString());

									if (rescheduleCount == 1)
									{
										if (GetUserClass() != "ADM")
										{
											AddNote(aOrder.PartnerID, aOrder.PartnerPrimaryOrderID, "IN", $"User {Page.User.Identity.Name} attempted to unschedule this order", Page.User.Identity.Name);

											this.TAGNET_PageTop1.ShowErrorMessage($"PRO ({aOrder.PartnerPrimaryOrderID}) .This is a critical delivery that cannot be rescheduled.  Please work on a solution to make sure this delivers on the scheduled date as expected. If you are absolutely unable to deliver this as scheduled, contact our escalations team at 720-605-0371. They will work with you to resolve this issue.");
											return;
										}
									}
									if (rescheduleCount == 2)
									{
										//btnUnschedule.OnClientClick = string.Format("javascript:if(confirm('Are you sure you want to delete this note?')) return true;");

									}

									if (rescheduleCount >= 3)
									{
										if(GetUserClass() != "ADM")
										{
											//Insert NA notecode and enroll in autoscheduling but only apology email?
											AddNote(aOrder.PartnerID,aOrder.PartnerPrimaryOrderID,"NA", txtReasonUnscheduleOrder.Value, Page.User.Identity.Name);

											this.TAGNET_PageTop1.ShowErrorMessage($"Order ({aOrder.PartnerPrimaryOrderID}) has already been rescheduled 3 times, in order to reschedule this order again you will need to reach out to your Regional Manager.");
											return;
										}									
									}
								}
								catch (Exception ex)
								{
									this.TAGNET_PageTop1.ShowErrorMessage(ex.ToString());

								}



								using (var dbModel = new TAGNETPRODModel())
								{

									dbModel.SP_tagnet_AppointmentDispatchSPN_RouteScheduling_UnscheduleOrderActionsTemp(aOrder.JobRecID
																													, aOrder.PartnerID
																													, aOrder.PartnerPrimaryOrderID
																													, txtReasonUnscheduleOrder.Value
																													, Page.User.Identity.Name
																													, noteCode);
									//Checks if RE notecode exists
									var noteCodeCount = dbModel.SP_tagnet_Unschedule_CheckNoteCodeExist(aOrder.PartnerPrimaryOrderID, aOrder.PartnerID).ToList().Count;

									var eventId = 47;
									var eventQualifierNameParam = "SCHDL-LINK";
									string sql = "exec SP_tagnet_EventDemon_Unschedule @originalScheduledResourceIdParam, @jobRecIdParam,					@eventIdParam, @eventQualifierNameParam";
									SqlCommand cmd = new SqlCommand(sql, (SqlConnection)db.Connection);
									cmd.Parameters.AddWithValue("@originalScheduledResourceIdParam", resourceID);
									cmd.Parameters.AddWithValue("@jobRecIdParam", aOrder.JobRecID);


									string sqlUnschedule = "exec tagnet_SPNEmailAndSMSNotificationsUnschedule_Delete @jobRecID";
									SqlCommand cmdUnschedule = new SqlCommand(sqlUnschedule, (SqlConnection)db.Connection);

									switch (noteCode)
									{
										case "CC": // Customer Change

											break;

										case "RI": // Reschedule ITS Order                              
											if (noteCodeCount > 0)
											{
												eventId = 47;
												cmd.Parameters.AddWithValue("@eventIdParam", eventId);
												cmd.Parameters.AddWithValue("@eventQualifierNameParam", eventQualifierNameParam);
												cmd.ExecuteNonQuery();

											}
											else
											{
												eventId = 47;
												cmd.Parameters.AddWithValue("@eventIdParam", eventId);
												cmd.Parameters.AddWithValue("@eventQualifierNameParam", DBNull.Value);
												cmd.ExecuteNonQuery();
											}

											cmdUnschedule.Parameters.AddWithValue("@jobRecID", lblJobRecID.Text);
											cmdUnschedule.ExecuteNonQuery();
											break;

										case "NA": // statement sequence
											eventId = 47;
											cmd.Parameters.AddWithValue("@eventIdParam", eventId);
											cmd.Parameters.AddWithValue("@eventQualifierNameParam", DBNull.Value);
											cmd.ExecuteNonQuery();
										
											cmdUnschedule.Parameters.AddWithValue("@jobRecID", lblJobRecID.Text);
											cmdUnschedule.ExecuteNonQuery();
											break;

										case "WI": // statement sequence
											eventId = 47;
											eventQualifierNameParam = "WEATHERLNK";
											cmd.Parameters.AddWithValue("@eventIdParam", eventId);
											cmd.Parameters.AddWithValue("@eventQualifierNameParam", eventQualifierNameParam);
											cmd.ExecuteNonQuery();
											break;

										case "SR": // statement sequence
											eventId = 47;
											cmd.Parameters.AddWithValue("@eventIdParam", eventId);
											cmd.Parameters.AddWithValue("@eventQualifierNameParam", eventQualifierNameParam);
											cmd.ExecuteNonQuery();
										break;
										case "TB": // statement sequence
											eventId = 47;
											cmd.Parameters.AddWithValue("@eventIdParam", eventId);
											cmd.Parameters.AddWithValue("@eventQualifierNameParam", eventQualifierNameParam);
											cmd.ExecuteNonQuery();
											break;

										default:    // default statement sequence
											break;
									}
									
								}

								aOrder.OrderState = 120;
								aOrder.LastStateChange = DateTime.Now;
								aOrder.CurrentAlert = "Order Unscheduled";
								//aOrder.NextAction = string.Empty;
								db.tagnet_AppointmentSPN_OrdersCollection.Save(aOrder);

								AddNote(aOrder.PartnerID, aOrder.PartnerPrimaryOrderID, noteCode, $"Order was unscheduled from {txtDetailEventDate.Text} by {Page.User.Identity.Name}. Reason: {txtReasonUnscheduleOrder.Value}", Page.User.Identity.Name);
								wasResourceSaved = true;

                                tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow();
								//spnA.JobRecID = aOrder.JobRecID;
								spnA.JobRecID = dR.ResourceID;
								spnA.LogCode = "Resource Unschedule";
								spnA.LogDate = DateTime.Now;
								spnA.LogID = Guid.NewGuid();
								//spnA.LogText = string.Format("User: {0} Unscheduled job from SPN Resource Scheduling.", Page.User.Identity.Name);
								spnA.LogText = string.Format("User: {0} unscheduled this job '{1}'. Unschedule Date: {2}", Page.User.Identity.Name, aOrder.JobControlNumber, DateTime.Now);
								db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);

							}


							if (c2r != null)
							{
								db.tagnet_AppointmentDispatchSPN_Job2ResourceCollection.Delete(c2r);

								string sql = "exec tagnet_SPNEmailAndSMSNotificationsScheduleChange_Delete @jobRecID";
								SqlCommand cmd = new SqlCommand(sql, (SqlConnection)db.Connection);
								cmd.Parameters.AddWithValue("@jobRecID", lblJobRecID.Text);
								cmd.ExecuteNonQuery();

							}

						}
					} // foreach dgi
                    
				}
            }
			catch (Exception ex)
			{
				System.Diagnostics.Debug.WriteLine(ex.ToString());
				this.TAGNET_PageTop1.ShowErrorMessage("Unable to Reschedule: " + ex.Message);
			}
            finally
            {
                if (wasResourceSaved)
                {
                    jobRecIds.ForEach(jobRecId =>
                    {
                        ws.PropagateScheduling(jobRecId, Util.MarriedActions.Reschedule);
                    });
                }
            }

            this.LoadScheduledJobs(-1);
		}

		private void AddNote(int partnerID, string partnerPrimaryOrderID, string noteCode, string noteText, string username)
		{
			using (TAGNET db = new TAGNET())
			{
				string sql = "UPDATE tagnet_AppointmentSPN_Orders set EscalationViewStatus=@EscalationViewStatus " +
							 "where PartnerPrimaryOrderID=@PartnerPrimaryOrderID AND PartnerID=@PartnerID";

				var ViewStatus = 1;
				SqlCommand cmd = new SqlCommand(sql, (SqlConnection)db.Connection);
				cmd.Parameters.AddWithValue("@PartnerPrimaryOrderID", partnerPrimaryOrderID);
				cmd.Parameters.AddWithValue("@PartnerID", partnerID);

				cmd.Parameters.AddWithValue("@EscalationViewStatus", ViewStatus);

				if (db.Connection.State != ConnectionState.Open) db.Connection.Open();
				cmd.ExecuteNonQuery();

				tagnet_AppointmentSPN_OrderNotesRow note = new tagnet_AppointmentSPN_OrderNotesRow();
				note.NoteID = Guid.NewGuid();
				note.PartnerID = partnerID;
				note.PartnerPrimaryOrderID = partnerPrimaryOrderID;
				note.NoteDate = DateTime.Now;
				note.NoteCode = noteCode;
				note.Note = noteText;
				note.Username = username;
				note.IsVisiableToServicePartner = true;
				note.IsVisibleToCustomer = true;


				db.tagnet_AppointmentSPN_OrderNotesCollection.Save(note);
			}
		}

		protected void _jobsGrid_SelectedIndexChanged(object sender, System.EventArgs e)
		{
			
		}

		private void _jobsGrid_PreRender(object sender, EventArgs e)
		{
			foreach (DataGridColumn column in _jobsGrid.Columns)
			{
				if (column.HeaderText == "Notes")
				{
					if (this.listDetailWarehouse.SelectedValue == "Newark-MERIDIAN")
					{
						column.Visible = true;
					}
					else
					{
						column.Visible = false;
					}
				}

				if (column.HeaderText == "Window")
				{
					if (this.listDetailWarehouse.SelectedValue == "Newark-MERIDIAN")
					{
						column.Visible = false;
					}
					else
					{
						column.Visible = true;
					}
				}
			}
		}

        protected void listDetailWarehouse_SelectedIndexChanged(object sender, EventArgs e)
        {
            using (TAGNET db = new TAGNET())
            {
                LoadDetailRoutes(db);
                LoadWindows(db);
                LoadDrivers(db, listDetailWarehouse.SelectedValue);
            }
        }

        protected void txtFilterDriverUsername_TextChanged(object sender, EventArgs e)
        {

        }

        protected void listFilterSyncing_SelectedIndexChanged(object sender, EventArgs e)
        {

        }

        protected void linkExportSelectedResourceOrders_Click(object sender, EventArgs e)
        {
            Guid[] resources;
            if (this.listFilterCalendarView.SelectedValue == "Month")
                resources = this.SPNDispatchMonthView1.CheckedResources;
            else
                resources = this.SPNDispatchWeekView1.CheckedResources;

            if (resources != null && resources.Length > 80)
            {
                this.TAGNET_PageTop1.ShowErrorMessage("Sorry, due to a limitation with most web browsers, you can only select 80 resources at a time. Please try again.");
                if (this.listFilterCalendarView.SelectedValue == "Month")
                    this.SPNDispatchMonthView1.CreateMonth();
                else
                    this.SPNDispatchWeekView1.CreateWeek();
                return;
            }

            if (resources != null)
            {

                DataTable dt = new DataTable();
                dt.Columns.Add("ServiceProviderID");
                dt.Columns.Add("ResourceRecID");
                dt.Columns.Add("ResourceDate");
                dt.Columns.Add("ResourceRegion");
                dt.Columns.Add("ResourceRoute");
                dt.Columns.Add("ResourceTruckName");
                dt.Columns.Add("ResourceWindow");
                dt.Columns.Add("ResourceDriver");
                dt.Columns.Add("JobRecID");
                dt.Columns.Add("JobControlNumber");
                dt.Columns.Add("JobType");
                dt.Columns.Add("JobServiceLevel");
                dt.Columns.Add("JobPickupName");
                dt.Columns.Add("JobPickupAddress1");
                dt.Columns.Add("JobPickupAddress2");
                dt.Columns.Add("JobPickupCity");
                dt.Columns.Add("JobPickupState");
                dt.Columns.Add("JobPickupZipcode");
                dt.Columns.Add("JobDeliveryName");
                dt.Columns.Add("JobDeliveryAddress1");
                dt.Columns.Add("JobDeliveryAddress2");
                dt.Columns.Add("JobDeliveryCity");
                dt.Columns.Add("JobDeliveryState");
                dt.Columns.Add("JobDeliveryZipcode");
                dt.Columns.Add("JobWindowStart");
                dt.Columns.Add("JobWindowEnd");

                using (TAGNET db = new TAGNET())
                { 

                    foreach (Guid resource in resources)
                    {
                        tagnet_AppointmentDispatchSPN_OrderInfoRow[] orderDetails = db.tagnet_AppointmentDispatchSPN_OrderInfoCollection.GetAsArray(
                            string.Format("EventResourceID = '{0}'", resource.ToString()),
                            "JobControlNumber");
                        if (orderDetails != null && orderDetails.Length > 0)
                        {
                            foreach (tagnet_AppointmentDispatchSPN_OrderInfoRow orderDetail in orderDetails)
                            {
                                DataRow dr = dt.NewRow();
                                dr["ServiceProviderID"] = string.Format("{0}", orderDetail.ServiceProviderID);
                                dr["ResourceRecID"] = string.Format("{0}",orderDetail.EventResourceID);
                                if (!orderDetail.IsEventResourceDateNull) dr["ResourceDate"] = string.Format("{0:M/d/yyyy}", orderDetail.EventResourceDate);
                                dr["ResourceRegion"] = string.Format("{0}", orderDetail.Region);
                                dr["ResourceRoute"] = string.Format("{0}", orderDetail.Route);
                                dr["ResourceTruckName"] = string.Format("{0}", orderDetail.TruckName);
                                dr["ResourceWindow"] = string.Format("{0}", orderDetail.EventName);
                                dr["ResourceDriver"] = string.Format("{0}", orderDetail.DriverUsername);
                                dr["JobRecID"] = string.Format("{0}", orderDetail.JobRecID);
                                dr["JobControlNumber"] = string.Format("{0}", orderDetail.JobControlNumber);
                                dr["JobType"] = string.Format("{0}", orderDetail.JobType);
                                dr["JobServiceLevel"] = string.Format("{0}", orderDetail.ServiceLevel);
                                dr["JobPickupName"] = string.Format("{0}", orderDetail.PUName);
                                dr["JobPickupAddress1"] = string.Format("{0}", orderDetail.PUAddress1);
                                dr["JobPickupAddress2"] = string.Format("{0}", orderDetail.PUAddress2);
                                dr["JobPickupCity"] = string.Format("{0}", orderDetail.PUCity);
                                dr["JobPickupState"] = string.Format("{0}", orderDetail.PUState);
                                dr["JobPickupZipcode"] = string.Format("{0}", orderDetail.PUZipcode);
                                dr["JobDeliveryName"] = string.Format("{0}", orderDetail.DLName);
                                dr["JobDeliveryAddress1"] = string.Format("{0}", orderDetail.DLAddress1);
                                dr["JobDeliveryAddress2"] = string.Format("{0}", orderDetail.DLAddress2);
                                dr["JobDeliveryCity"] = string.Format("{0}", orderDetail.DLCity);
                                dr["JobDeliveryState"] = string.Format("{0}", orderDetail.DLState);
                                dr["JobDeliveryZipcode"] = string.Format("{0}", orderDetail.DLZipcode);
                                if (!orderDetail.IsOverrideWindowStartNull) dr["JobWindowStart"] = string.Format("{0:HH:mm}", orderDetail.OverrideWindowStart);
                                if (!orderDetail.IsOverrideWindowEndNull) dr["JobWindowEnd"] = string.Format("{0:HH:mm}", orderDetail.OverrideWindowEnd);

                                dt.Rows.Add(dr);

                            }
                        }
                    }
                } // using db

                Response.Clear();
                Response.ClearContent();
                Response.ClearHeaders();
                Response.Cache.SetCacheability(HttpCacheability.Public);
                Response.Cache.SetAllowResponseInBrowserHistory(true);
                Response.ContentType = "application/octet-stream";
                Response.AddHeader("Content-Disposition", "attachment;filename=" + "export" + DateTime.Now.ToString("yyyyMMddHHmmss") + ".xls");

                tagnet.ExcelConvertor convertor = new ExcelConvertor();
                convertor.AltRowColor = "#FCFCFC";
                convertor.ExcelHeaderBold = true;
                convertor.HeaderRowColor = "#9999FF";
                convertor.ShowExcelTableBorder = true;
                Response.Write(convertor.Convert(dt));

                Response.Flush();
                Response.End();

               

            }
            else
            {
                if (this.listFilterCalendarView.SelectedValue == "Month")
                    this.SPNDispatchMonthView1.CreateMonth();
                else
                    this.SPNDispatchWeekView1.CreateWeek();
            }
        }

        protected void btnDetailExportOrderDetails_Click(object sender, EventArgs e)
        {
            Guid resource = new Guid(lblSelectedResourceID.Text);

            DataTable dt = new DataTable();
            dt.Columns.Add("ServiceProviderID");
            dt.Columns.Add("ResourceRecID");
            dt.Columns.Add("ResourceDate");
            dt.Columns.Add("ResourceRegion");
            dt.Columns.Add("ResourceRoute");
            dt.Columns.Add("ResourceTruckName");
            dt.Columns.Add("ResourceWindow");
            dt.Columns.Add("ResourceDriver");
            dt.Columns.Add("JobRecID");
            dt.Columns.Add("JobControlNumber");
            dt.Columns.Add("JobType");
            dt.Columns.Add("JobServiceLevel");
            dt.Columns.Add("JobPickupName");
            dt.Columns.Add("JobPickupAddress1");
            dt.Columns.Add("JobPickupAddress2");
            dt.Columns.Add("JobPickupCity");
            dt.Columns.Add("JobPickupState");
            dt.Columns.Add("JobPickupZipcode");
            dt.Columns.Add("JobDeliveryName");
            dt.Columns.Add("JobDeliveryAddress1");
            dt.Columns.Add("JobDeliveryAddress2");
            dt.Columns.Add("JobDeliveryCity");
            dt.Columns.Add("JobDeliveryState");
            dt.Columns.Add("JobDeliveryZipcode");
            dt.Columns.Add("JobWindowStart");
            dt.Columns.Add("JobWindowEnd");

            using (TAGNET db = new TAGNET())
            {

                tagnet_AppointmentDispatchSPN_OrderInfoRow[] orderDetails = db.tagnet_AppointmentDispatchSPN_OrderInfoCollection.GetAsArray(
                    string.Format("EventResourceID = '{0}'", resource.ToString()),
                    "JobControlNumber");
                if (orderDetails != null && orderDetails.Length > 0)
                {
                    foreach (tagnet_AppointmentDispatchSPN_OrderInfoRow orderDetail in orderDetails)
                    {
                        DataRow dr = dt.NewRow();
                        dr["ServiceProviderID"] = string.Format("{0}", orderDetail.ServiceProviderID);
                        dr["ResourceRecID"] = string.Format("{0}", orderDetail.EventResourceID);
                        if (!orderDetail.IsEventResourceDateNull) dr["ResourceDate"] = string.Format("{0:M/d/yyyy}", orderDetail.EventResourceDate);
                        dr["ResourceRegion"] = string.Format("{0}", orderDetail.Region);
                        dr["ResourceRoute"] = string.Format("{0}", orderDetail.Route);
                        dr["ResourceTruckName"] = string.Format("{0}", orderDetail.TruckName);
                        dr["ResourceWindow"] = string.Format("{0}", orderDetail.EventName);
                        dr["ResourceDriver"] = string.Format("{0}", orderDetail.DriverUsername);
                        dr["JobRecID"] = string.Format("{0}", orderDetail.JobRecID);
                        dr["JobControlNumber"] = string.Format("{0}", orderDetail.JobControlNumber);
                        dr["JobType"] = string.Format("{0}", orderDetail.JobType);
                        dr["JobServiceLevel"] = string.Format("{0}", orderDetail.ServiceLevel);
                        dr["JobPickupName"] = string.Format("{0}", orderDetail.PUName);
                        dr["JobPickupAddress1"] = string.Format("{0}", orderDetail.PUAddress1);
                        dr["JobPickupAddress2"] = string.Format("{0}", orderDetail.PUAddress2);
                        dr["JobPickupCity"] = string.Format("{0}", orderDetail.PUCity);
                        dr["JobPickupState"] = string.Format("{0}", orderDetail.PUState);
                        dr["JobPickupZipcode"] = string.Format("{0}", orderDetail.PUZipcode);
                        dr["JobDeliveryName"] = string.Format("{0}", orderDetail.DLName);
                        dr["JobDeliveryAddress1"] = string.Format("{0}", orderDetail.DLAddress1);
                        dr["JobDeliveryAddress2"] = string.Format("{0}", orderDetail.DLAddress2);
                        dr["JobDeliveryCity"] = string.Format("{0}", orderDetail.DLCity);
                        dr["JobDeliveryState"] = string.Format("{0}", orderDetail.DLState);
                        dr["JobDeliveryZipcode"] = string.Format("{0}", orderDetail.DLZipcode);
                        if (!orderDetail.IsOverrideWindowStartNull) dr["JobWindowStart"] = string.Format("{0:HH:mm}", orderDetail.OverrideWindowStart);
                        if (!orderDetail.IsOverrideWindowEndNull) dr["JobWindowEnd"] = string.Format("{0:HH:mm}", orderDetail.OverrideWindowEnd);

                        dt.Rows.Add(dr);

                    }
                }
                tagnet_AppointmentSPN_AuditLogRow spnA = new tagnet_AppointmentSPN_AuditLogRow
                {
                    JobRecID = resource,
                    LogCode = "Resource Export",
                    LogDate = DateTime.Now,
                    LogID = Guid.NewGuid(),
                    LogText = $"Exported By: '{Page.User.Identity.Name}'. Exported Date: '{DateTime.Now}'. "
                };
                db.tagnet_AppointmentSPN_AuditLogCollection.Save(spnA);
            } // using db

            Response.Clear();
            Response.ClearContent();
            Response.ClearHeaders();
            Response.Cache.SetCacheability(HttpCacheability.Public);
            Response.Cache.SetAllowResponseInBrowserHistory(true);
            Response.ContentType = "application/octet-stream";
            Response.AddHeader("Content-Disposition", "attachment;filename=" + "export" + DateTime.Now.ToString("yyyyMMddHHmmss") + ".xls");

            tagnet.ExcelConvertor convertor = new ExcelConvertor();
            convertor.AltRowColor = "#FCFCFC";
            convertor.ExcelHeaderBold = true;
            convertor.HeaderRowColor = "#9999FF";
            convertor.ShowExcelTableBorder = true;
            Response.Write(convertor.Convert(dt));

            Response.Flush();
            Response.End();

        }

		protected void CheckJob_Clicked(object sender, EventArgs e)
		{
			Guid resource = new Guid(lblSelectedResourceID.Text);
			using (TAGNET db = new TAGNET())
			{
				var cbExist = false;

				string userClass = GetUserClass();

				foreach (DataGridItem dgi in this._jobsGrid.Items)
				{
					var partnerID = 0;
					CheckBox chk = (CheckBox)dgi.FindControl("chkJob");
					Label lblJobRecID = (Label)dgi.FindControl("lblJobRecID");
					if (chk.Checked)
					{

						tagnet_AppointmentSPN_OrdersRow o = db.tagnet_AppointmentSPN_OrdersCollection.GetByPrimaryKey(Guid.Parse(lblJobRecID.Text));
						if (o != null)
						{
							partnerID = o.PartnerID;
							string sqlCB = $"SELECT * FROM tagnet_AppointmentSPN_Partners WHERE PartnerID = {partnerID}";
							SqlConnection sqlConCB = (SqlConnection)db.Connection;
							if (sqlConCB.State != ConnectionState.Open) sqlConCB.Open();
							SqlCommand cmdCB = new SqlCommand(sqlCB, sqlConCB);
							SqlDataAdapter daCB = new SqlDataAdapter(cmdCB);
							DataTable dtCB = new DataTable();
							daCB.Fill(dtCB);
							//if (sqlConCB.State == ConnectionState.Open) sqlConCB.Close();
							if (dtCB != null && dtCB.Rows.Count > 0)
							{
								var partnerName = dtCB.Rows[0]["PartnerName"].ToString().ToUpper();
								if (partnerName.Contains("CRATE") || partnerName.Contains("TEST") || partnerID == 304 || partnerID == 339 || partnerID == 341 || partnerID == 343)
								{
									cbExist = true;
									
								}
							}
						}


						try
						{
							this.listRescheduleResource.Items.Clear();

							tagnet_AppointmentDispatchSPN_DailyResourcesRow dailyResource = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resource);

							tagnet_AppointmentDispatchSPN_DailyResourcesRow[] availableResources = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetAsArray(
						string.Format("EventDate >= '{0:yyyy-MM-dd}' AND EventDate < '{1:yyyy-MM-dd}' AND ServiceProviderID = '{2}'",
						DateTime.Today,
						DateTime.Today.AddDays(14),
						dailyResource.ServiceProviderID),
						"EventDate, Region, Route");

							if (userClass == "SPN")
							{
								using (var repo = RepositoryFactory.GetRepository(new TAGNETPRODModel()))
								{
					

									var routeRecord = repo.RunQuery<tagnet_Geo_RoutesSPN>(p => p.ServiceProviderID == dailyResource.ServiceProviderID
																							&& p.Region == dailyResource.Region
																							&& p.RouteID == dailyResource.Route).FirstOrDefault();
									if (routeRecord == null)
									{

									}
									else
									{
										if (routeRecord.IsMultiDayRoute == false || routeRecord.IsMultiDayRoute == null)
										{
											//Grab event's date
											var eventdate = txtDetailEventDate.Text;
											DateTime oDate = Convert.ToDateTime(eventdate);
											availableResources = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetAsArray(
										string.Format("EventDate >= '{0:yyyy-MM-dd}' AND EventDate < '{1:yyyy-MM-dd}' AND ServiceProviderID = '{2}'",
                                        DateTime.Today,
										oDate.AddDays(1),
										dailyResource.ServiceProviderID),
										"EventDate, Region, Route");
										} 
									//SPN User with fan route and it is a crate and barrel order. So we limit the days to 5
									//use current eventdate. If orgScheduledDate does exist ,grab original date of order's scheduled date , call it orgScheduledDate. 
										if (routeRecord.IsMultiDayRoute == true)
										{
											var eventdate = txtDetailEventDate.Text;
											//Grab event's date
											string sqlOD = $"SELECT ParameterValue FROM tagnet_AppointmentSPN_Order2Parameter WHERE JobRecId = '{lblJobRecID.Text}'";
											SqlConnection sqlConOD = (SqlConnection)db.Connection;
											if (sqlConOD.State != ConnectionState.Open) sqlConOD.Open();
											SqlCommand cmdOD = new SqlCommand(sqlOD, sqlConOD);
											SqlDataAdapter daOD = new SqlDataAdapter(cmdOD);
											DataTable dtOD = new DataTable();
											daOD.Fill(dtOD);
											//if (sqlConOD.State == ConnectionState.Open) sqlConOD.Close();

											if (dtOD != null && dtOD.Rows.Count > 0)
											{
												eventdate = dtOD.Rows[0]["ParameterValue"].ToString();

											}
											else
											{

											}									
											DateTime oDate = Convert.ToDateTime(eventdate);
											availableResources = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetAsArray(
										string.Format("EventDate >= '{0:yyyy-MM-dd}' AND EventDate < '{1:yyyy-MM-dd}' AND ServiceProviderID = '{2}'",
										oDate,
										oDate.AddDays(5),
										dailyResource.ServiceProviderID),
										"EventDate, Region, Route");
											

										}

									}
								
								}

							}
							else
							{
								
							}

							if (availableResources != null && availableResources.Length > 0)
							{
								this.listRescheduleResource.Items.Add(new ListItem("Choose a new resource", Guid.Empty.ToString()));

								foreach (tagnet_AppointmentDispatchSPN_DailyResourcesRow availableResource in availableResources)
								{
									tagnet_AppointmentDispatchSPN_EventWindowsRow window = db.tagnet_AppointmentDispatchSPN_EventWindowsCollection.GetByPrimaryKey(availableResource.EventWindowID);
									if (window != null && availableResource.ResourceID != dailyResource.ResourceID && isReturn.SelectedValue == "No")
									{
										string desc = string.Format("{0:M/d/yy} {1:HH:mm} to {2:HH:mm} {3}/{4} {5}",
											availableResource.EventDate,
											window.StartTime,
											window.EndTime,
											availableResource.Region,
											availableResource.Route,
											availableResource.TruckName);
										if (availableResource.ResourceSpecialInstructions != null) desc += string.Format(" {0}", availableResource.ResourceSpecialInstructions);
										if (!availableResource.IsResourceLockedNull) desc += " *LOCKED*";
										this.listRescheduleResource.Items.Add(new ListItem(desc, availableResource.ResourceID.ToString()));

									}
									else
									{

									}
								} // foreach available resource

							}
						}
						catch (Exception ex)
						{

						}

					}
				}
			}
		}

		//protected void listRescheduleResource_Change(object sender, EventArgs e)
		//{
		//	var sameDayReschedule = false;

		//	Guid resourceID = new Guid(this.listRescheduleResource.SelectedValue);

		//	using (TAGNET db = new TAGNET())
		//	{
		//		Guid recID = Guid.Empty;
		//		if (this.lblSelectedResourceID.Text != null && this.lblSelectedResourceID.Text.Trim().Length > 0)
		//		{
		//			recID = new Guid(this.lblSelectedResourceID.Text);
		//		}
		//		tagnet_AppointmentDispatchSPN_DailyResourcesRow dR = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(recID);
		//		tagnet_AppointmentDispatchSPN_DailyResourcesRow dRReschedule = db.tagnet_AppointmentDispatchSPN_DailyResourcesCollection.GetByPrimaryKey(resourceID);

		//		AppointmentUtilities.ADDProcessing addProc = new AppointmentUtilities.ADDProcessing(db);
		//		var currentResourceDate = dR.EventDate.Date;
		//		var rescheduleResourceDate = dRReschedule.EventDate.Date;

		//		if (currentResourceDate == rescheduleResourceDate)
		//		{
		//			sameDayReschedule = true;
		//		}

		//		if (sameDayReschedule)
		//		{
		//			//listRescheduleResource.Enabled = false;
		//			listNoteCodesRescheduleState.Enabled = false;
		//			txtReasonRescheduleOrder.EnableViewState = false;
		//		}
		//		else
		//		{
		//			listNoteCodesRescheduleState.Enabled = true;
		//			txtReasonRescheduleOrder.EnableViewState = true;
		//		}


		//	}
		//		//stuff that never gets hit
		//	}
	} // End Class
} // End Namespace
