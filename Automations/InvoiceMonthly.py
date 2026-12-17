import glob
import os
import subprocess
import sys

def main():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    current_script = os.path.abspath(__file__)
    pattern = os.path.join(script_dir, "*[Ii][Nn][Vv][Oo][Ii][Cc][Ee]*.py")
    scripts = sorted(
        p
        for p in glob.glob(pattern)
        if os.path.isfile(p) and os.path.abspath(p) != current_script
    )

    if not scripts:
        print("No invoice scripts found.")
        return
    scriptsToRun=['AAmericaInvoice.py','AbbysonInvoice.py','AbbysonOpenInvoices.py','ArtesanosInvoice.py','BTXInvoice.py','BellacorInVoice.py',
                  'CastleryInVoice.py','CornerstoneInvoice3.py','CrateandBarrellInvoice.py','EShippinglInvoice.py','EightSleeplInvoice.py','GCCInvoice.py','GraysonLivingInvoice.py','HallmanInvoice.py','HarborFreightInvoice.py','JubileeInvoice.py',
                  'KardielInvoice.py','MagnoliaInvoice.py','NewageInvoice.py','Nustepinvoice.py','OuterInvoice.py','PURPLEinvoice.py','ParkHillInvoice.py',
                  'PrestigeSpaInvoices.py','RSTInvoice.py','SaatvalInvoice.py','SuryaInvoice.py','Surya_furnitureInvoice.py','WEInvoice.py','ZinHomeInvoice.py',
                  'arhausinvoice.py','cymaxinvoicerevised.py','isenseinvoice.py','InExpressInvoice.py','RadialInvoice.py','HavenlyInvoice.py'
                  ,'FlexsteelInvoice.py']
    for script in scripts:
        if os.path.basename(script) in scriptsToRun:
            print(f"Running {os.path.basename(script)}")
            try:
                subprocess.run([sys.executable, script], check=True)
            except subprocess.CalledProcessError as exc:
                print(
                    f"Script failed: {os.path.basename(script)} exited with code {exc.returncode}. "
                    "Continuing with next script."
                )
            except Exception as exc:
                print(
                    f"Script failed: {os.path.basename(script)} raised {exc!r}. "
                    "Continuing with next script."
                )
            

if __name__ == "__main__":
    main()