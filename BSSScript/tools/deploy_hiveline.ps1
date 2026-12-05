$here = Split-Path $PSScriptRoot -Parent
python "$PSScriptRoot\bundle_for_potassium.py"
python "$PSScriptRoot\potassium_call.py" execute_script "$PSScriptRoot\args_deploy_hiveline.json"
Write-Host "Deployed. Check Potassium console for [HiveLine] messages."