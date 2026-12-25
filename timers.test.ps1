# Run: powershell -ExecutionPolicy Bypass -File timers.test.ps1
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\timers.ps1"

function Assert($Condition, $Message) { if (-not $Condition) { throw "FAIL: $Message" } }
function Wait-Ui([int]$Ms) {
    $w = [System.Diagnostics.Stopwatch]::StartNew()
    while ($w.ElapsedMilliseconds -lt $Ms) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 20 }
}

Assert ((ConvertTo-Seconds '90') -eq 5400) 'minutes'
Assert ((ConvertTo-Seconds ' 1:30 ') -eq 90) 'm:ss'
Assert ((ConvertTo-Seconds '1:30:00') -eq 5400) 'h:mm:ss'
foreach ($bad in '', 'abc', '1:', '1:2:3:4', '1.5') {
    $threw = $false
    try { ConvertTo-Seconds $bad | Out-Null } catch { $threw = $true }
    Assert $threw "accepted '$bad'"
}
Assert ((Format-Time 5400) -eq '01:30:00') 'format'
Assert ((Format-Time 59.5) -eq '00:01:00') 'rounds half up'
Assert ((Format-Time -3) -eq '00:00:00') 'negative'

$form.Show()
$durBox.Text = 'x'; $addButton.PerformClick()
Assert ($timers.Count -eq 0) 'bad input added a timer'
Assert ($durBox.BackColor -eq [System.Drawing.Color]::Red) 'no error color'
Wait-Ui 1100
Assert ($durBox.BackColor -eq [System.Drawing.SystemColors]::Window) 'error color stuck'

$durBox.Text = '0:01'; $addButton.PerformClick()
$row = $timers[0]
Assert ($row.Name.Text -eq 'Timer 1') 'default name'

$row.Toggle.PerformClick(); Assert ($row.Toggle.Text -eq 'Pause') 'start'
$row.Toggle.PerformClick(); $paused = $row.Watch.Elapsed
Wait-Ui 300; Assert ($row.Watch.Elapsed -eq $paused) 'pause'

$row.Toggle.PerformClick(); Wait-Ui 1600
Assert $row.Finished 'did not finish'
Assert ($row.Time.Text -eq '00:00:00') 'end text'
$seen = @{}
1..6 | ForEach-Object { Wait-Ui 130; $seen[$row.Panel.BackColor.Name] = $true }
Assert ($seen.Count -eq 2) 'no flashing'

$row.Reset.PerformClick()
Assert (-not $row.Finished -and $row.Time.Text -eq '00:00:01') 'reset'
Assert ($row.Panel.BackColor -eq [System.Drawing.SystemColors]::Control) 'reset color'

$nameBox.Text = 'Tea'; $durBox.Text = '5'; $addButton.PerformClick()
Assert ($timers[1].Name.Text -eq 'Tea' -and $nameBox.Text -eq '') 'named timer'

$bmp = New-Object System.Drawing.Bitmap($form.Width, $form.Height)
$form.DrawToBitmap($bmp, (New-Object System.Drawing.Rectangle(0, 0, $form.Width, $form.Height)))
if ($env:TIMERS_SHOT) { $bmp.Save($env:TIMERS_SHOT) }

$row.Delete.PerformClick()
Assert ($timers.Count -eq 1 -and $list.Controls.Count -eq 1) 'delete'
$form.Close()
'all tests passed'
