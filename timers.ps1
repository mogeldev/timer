# Countdown timers, always on top. PowerShell 5.1 + WinForms, no dependencies.
# Run: powershell -ExecutionPolicy Bypass -File timers.ps1
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# '90' (minutes), '1:30' or '1:30:00' -> seconds
function ConvertTo-Seconds([string]$Text) {
    $p = @($Text.Trim().Split(':') | ForEach-Object { [int]::Parse($_) })
    switch ($p.Count) {
        1 { return $p[0] * 60 }
        2 { return $p[0] * 60 + $p[1] }
        3 { return $p[0] * 3600 + $p[1] * 60 + $p[2] }
        default { throw 'invalid duration' }
    }
}

function Format-Time([double]$Seconds) {
    $s = [int][math]::Floor([math]::Max(0, $Seconds) + 0.5)
    '{0:00}:{1:00}:{2:00}' -f [math]::Floor($s / 3600), [math]::Floor($s % 3600 / 60), ($s % 60)
}

function New-Control([string]$Type, $Parent, [hashtable]$Property) {
    $c = New-Object "System.Windows.Forms.$Type" -Property $Property
    $Parent.Controls.Add($c)
    $c
}

function New-Panel($Parent, [string]$Direction) {
    New-Control FlowLayoutPanel $Parent @{ AutoSize = $true; AutoSizeMode = 'GrowAndShrink'; WrapContents = $false; FlowDirection = $Direction; Margin = '0,0,0,0' }
}

function Set-RowColor($Row, [bool]$Alert) {
    $back = [System.Drawing.SystemColors]::Control
    $fore = [System.Drawing.SystemColors]::ControlText
    if ($Alert) { $back = [System.Drawing.Color]::Red; $fore = [System.Drawing.Color]::White }
    foreach ($c in $Row.Panel, $Row.Name, $Row.Time) { $c.BackColor = $back; $c.ForeColor = $fore }
}

function Reset-Row($Row) {
    $Row.Watch.Reset()
    $Row.Finished = $false
    $Row.Toggle.Text = 'Start'
    $Row.Time.Text = Format-Time $Row.Duration
    Set-RowColor $Row $false
}

function Switch-Row($Row) {
    if ($Row.Finished) { Reset-Row $Row; return }
    if ($Row.Watch.IsRunning) {
        $Row.Watch.Stop()
        $Row.Toggle.Text = 'Start'
    } elseif ($Row.Watch.Elapsed.TotalSeconds -lt $Row.Duration) {
        $Row.Watch.Start()
        $Row.Toggle.Text = 'Pause'
    }
}

function Update-Row($Row) {
    if ($Row.Watch.IsRunning) {
        $left = $Row.Duration - $Row.Watch.Elapsed.TotalSeconds
        if ($left -le 0) {
            $Row.Watch.Stop()
            $Row.Finished = $true
            $Row.Toggle.Text = 'Start'
            [System.Media.SystemSounds]::Beep.Play()
        }
        $Row.Time.Text = Format-Time $left
    } elseif ($Row.Finished) {
        $Row.Flash = -not $Row.Flash
        Set-RowColor $Row $Row.Flash
        $Row.Time.Text = '00:00:00'
    }
}

function Add-Timer {
    try {
        $duration = ConvertTo-Seconds $durBox.Text
        if ($duration -le 0) { throw 'invalid duration' }
    } catch {
        $durBox.BackColor = [System.Drawing.Color]::Red
        $errorTimer.Start()
        return
    }
    $name = $nameBox.Text.Trim()
    if (-not $name) { $name = "Timer $($timers.Count + 1)" }
    $nameBox.Clear()

    $panel = New-Panel $list 'LeftToRight'
    $panel.Padding = '6,2,6,2'
    $row = @{ Panel = $panel; Duration = $duration; Watch = New-Object System.Diagnostics.Stopwatch; Finished = $false; Flash = $false }
    $row.Name = New-Control Label $panel @{ Text = $name; Width = 90; Height = 23; TextAlign = 'MiddleLeft'; AutoEllipsis = $true; UseMnemonic = $false }
    $row.Time = New-Control Label $panel @{ Text = Format-Time $duration; Width = 80; Height = 23; TextAlign = 'MiddleCenter'; Font = New-Object System.Drawing.Font('Consolas', 11) }
    $row.Toggle = New-Control Button $panel @{ Text = 'Start'; Width = 55; Tag = $row; UseVisualStyleBackColor = $true }
    $row.Reset = New-Control Button $panel @{ Text = 'Reset'; Width = 55; Tag = $row; UseVisualStyleBackColor = $true }
    $row.Delete = New-Control Button $panel @{ Text = 'X'; Width = 28; Tag = $row; UseVisualStyleBackColor = $true }
    $row.Toggle.add_Click({ Switch-Row $this.Tag })
    $row.Reset.add_Click({ Reset-Row $this.Tag })
    $row.Delete.add_Click({
        $r = $this.Tag
        $timers.Remove($r)
        $r.Time.Font.Dispose()
        $r.Panel.Dispose()
    })
    [void]$timers.Add($row)
}

$timers = New-Object System.Collections.ArrayList

$form = New-Object System.Windows.Forms.Form -Property @{
    Text = 'Timers'; TopMost = $true; AutoSize = $true; AutoSizeMode = 'GrowAndShrink'
    FormBorderStyle = 'FixedSingle'; MaximizeBox = $false
}
$root = New-Panel $form 'TopDown'
$bar = New-Panel $root 'LeftToRight'
$bar.Padding = '6,6,6,6'
[void](New-Control Label $bar @{ Text = 'Name:'; AutoSize = $true; Margin = '3,7,0,0' })
$nameBox = New-Control TextBox $bar @{ Width = 80 }
[void](New-Control Label $bar @{ Text = 'Dauer:'; AutoSize = $true; Margin = '3,7,0,0' })
$durBox = New-Control TextBox $bar @{ Width = 60; Text = '5:00' }
$addButton = New-Control Button $bar @{ Text = '+ Add'; Width = 60; UseVisualStyleBackColor = $true }
$addButton.add_Click({ Add-Timer })
$form.AcceptButton = $addButton   # Enter in either box adds
$list = New-Panel $root 'TopDown'

$errorTimer = New-Object System.Windows.Forms.Timer -Property @{ Interval = 800 }
$errorTimer.add_Tick({ $errorTimer.Stop(); $durBox.BackColor = [System.Drawing.SystemColors]::Window })

$ticker = New-Object System.Windows.Forms.Timer -Property @{ Interval = 250 }
$ticker.add_Tick({ foreach ($t in $timers) { Update-Row $t } })
$ticker.Start()

# dot-sourcing (the test does) builds the window without showing it
if ($MyInvocation.InvocationName -ne '.') { [void]$form.ShowDialog() }
