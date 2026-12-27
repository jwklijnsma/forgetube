# Starts the Windows app and checks that its window has the address bar and the web view,
# then lets it finish an update over a dummy file.  Usage: smoke.ps1 <Forgetube.exe>
param([Parameter(Mandatory)][string]$Exe)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Windows.Forms, System.Drawing

function Wait-Window([int]$Id, [int]$Seconds) {
    $root = [Windows.Automation.AutomationElement]::RootElement
    $byId = [Windows.Automation.PropertyCondition]::new([Windows.Automation.AutomationElement]::ProcessIdProperty, $Id)
    for ($i = 0; $i -lt $Seconds; $i++) {
        $window = $root.FindFirst('Children', $byId)
        if ($window) {
            $all = $window.FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition)
            $names = @($all | ForEach-Object { $_.Current.Name })
            $classes = @($all | ForEach-Object { $_.Current.ClassName })
            if ($names -contains 'Play' -and ($classes -match '^Chrome_')) { return $true }
        }
        Start-Sleep 1
    }
    Write-Host "Found: $($names -join ', ') / $($classes -join ', ')"
    return $false
}

function Save-Screen([string]$File) {
    $bounds = [Windows.Forms.Screen]::PrimaryScreen.Bounds
    $picture = [Drawing.Bitmap]::new($bounds.Width, $bounds.Height)
    [Drawing.Graphics]::FromImage($picture).CopyFromScreen(0, 0, 0, 0, $picture.Size)
    $picture.Save($File)
}

$app = Start-Process $Exe -PassThru
$shown = Wait-Window $app.Id 60
Start-Sleep 5
Save-Screen "$PWD\window.png"
if ($app.HasExited) { throw "The app stopped with exit code $($app.ExitCode)" }
Stop-Process $app -Force
if (-not $shown) { throw 'The address bar or the web view is missing' }
Write-Host 'ok    the window shows the address bar and the web view'

$target = Join-Path (New-Item -ItemType Directory -Force "$env:RUNNER_TEMP\installed app") 'Forgetube.exe'
Set-Content $target 'old version'
$old = Start-Process ping -ArgumentList '-n 6 127.0.0.1' -PassThru -WindowStyle Hidden
Start-Process $Exe -ArgumentList '--finish-update', "`"$target`"", $old.Id -Wait:$false
for ($i = 0; $i -lt 60 -and -not ($new = Get-Process Forgetube -ErrorAction Ignore | Where-Object Path -eq $target); $i++) { Start-Sleep 1 }
if (-not $new) { throw 'The updated app did not start' }
if ((Get-FileHash $target).Hash -ne (Get-FileHash $Exe).Hash) { throw 'The app was not replaced' }
Stop-Process $new -Force
Write-Host 'ok    the update replaces the old app and starts it'
