@echo off
cd /d "%~dp0"
set "AURA_DIR=%~dp0"
start "" powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -Command "iex ((Get-Content -LiteralPath ($env:AURA_DIR.TrimEnd('\') + '\AuraAuto.bat') -Raw) -split '(?m)^#AURA#',2 | Select-Object -Last 1)"
exit /b
#AURA#
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$VERSION = "2.0.0 Auto"
if ($env:AURA_DIR) { $SCRIPT_DIR = $env:AURA_DIR.TrimEnd('\') } elseif ($PSScriptRoot) { $SCRIPT_DIR = $PSScriptRoot } else { $SCRIPT_DIR = [System.IO.Path]::GetDirectoryName([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) }
$REGISTROS = Join-Path $SCRIPT_DIR "registros"

function Get-HardwareInfo {
    $hw=@{Serial="No disponible";Brand="No disponible";Model="No disponible"}
    try { $b=Get-CimInstance Win32_BIOS -EA Stop;$c=Get-CimInstance Win32_ComputerSystem -EA Stop
          if($b.SerialNumber){$hw.Serial=$b.SerialNumber.Trim()}
          if($c.Manufacturer){$hw.Brand=$c.Manufacturer.Trim()}
          if($c.Model){$hw.Model=$c.Model.Trim()} } catch {}
    return $hw
}
function Get-InstalledPrograms {
    $set=[System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $paths=@("HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*","HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*","HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*")
    $skip='^(KB\d|Hotfix|Security Update|Update for |Windows Driver Package)'
    foreach($p in $paths){ Get-ItemProperty $p -EA SilentlyContinue | Where-Object{$_.DisplayName -and $_.DisplayName -notmatch $skip} | ForEach-Object{[void]$set.Add($_.DisplayName.Trim())} }
    return($set|Sort-Object)
}

# --- GUI PEQUENA ---
$form = New-Object System.Windows.Forms.Form
$form.Text = "Aura - Ingreso Rapido"
$form.Size = New-Object System.Drawing.Size(300, 200)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.MinimizeBox = $false
$form.BackColor = [System.Drawing.ColorTranslator]::FromHtml("#0d1117")
$foreColor = [System.Drawing.ColorTranslator]::FromHtml("#e6edf3")
$btnColor = [System.Drawing.ColorTranslator]::FromHtml("#238636")

$lblNombre = New-Object System.Windows.Forms.Label
$lblNombre.Text = "Nombre:"
$lblNombre.Location = New-Object System.Drawing.Point(20, 20)
$lblNombre.ForeColor = $foreColor
$lblNombre.AutoSize = $true
$form.Controls.Add($lblNombre)

$txtNombre = New-Object System.Windows.Forms.TextBox
$txtNombre.Location = New-Object System.Drawing.Point(20, 40)
$txtNombre.Size = New-Object System.Drawing.Size(240, 20)
$form.Controls.Add($txtNombre)

$lblObra = New-Object System.Windows.Forms.Label
$lblObra.Text = "Obra:"
$lblObra.Location = New-Object System.Drawing.Point(20, 70)
$lblObra.ForeColor = $foreColor
$lblObra.AutoSize = $true
$form.Controls.Add($lblObra)

$txtObra = New-Object System.Windows.Forms.TextBox
$txtObra.Location = New-Object System.Drawing.Point(20, 90)
$txtObra.Size = New-Object System.Drawing.Size(240, 20)
$form.Controls.Add($txtObra)

$btnGuardar = New-Object System.Windows.Forms.Button
$btnGuardar.Text = "Guardar"
$btnGuardar.Location = New-Object System.Drawing.Point(20, 120)
$btnGuardar.Size = New-Object System.Drawing.Size(240, 30)
$btnGuardar.BackColor = $btnColor
$btnGuardar.ForeColor = $foreColor
$btnGuardar.FlatStyle = "Flat"
$form.Controls.Add($btnGuardar)
$form.AcceptButton = $btnGuardar

$btnGuardar.Add_Click({
    $nombre = $txtNombre.Text.Trim()
    $obra = $txtObra.Text.Trim()
    
    if (-not $nombre -or -not $obra) {
        [System.Windows.Forms.MessageBox]::Show("Ambos campos son requeridos.", "Error", "OK", "Warning") | Out-Null
        return
    }
    
    $form.Enabled = $false
    $btnGuardar.Text = "Guardando..."
    [System.Windows.Forms.Application]::DoEvents()
    
    if(-not(Test-Path $REGISTROS)){New-Item -ItemType Directory -Path $REGISTROS|Out-Null}
    
    $hw = Get-HardwareInfo
    $progs = Get-InstalledPrograms
    
    $now = Get-Date
    $ts = $now.ToString("yyyyMMdd_HHmmss")
    $nombreLimpio = $nombre -replace '[\\/:*?"<>|]','_'
    $file = "${nombreLimpio}_${ts}.txt"
    $path = Join-Path $REGISTROS $file
    
    $sep = "="*62; $sep2 = "-"*62
    $lines = @($sep,"        AURA SERIAL  -  REGISTRO DE EQUIPO","        Version $VERSION",$sep,"",
        "  Fecha y hora  : $($now.ToString('dd/MM/yyyy  HH:mm:ss'))","  Nombre        : $nombre","  Obra          : $obra","",
        $sep2,"  INFORMACION DEL EQUIPO",$sep2,
        "  Marca         : $($hw.Brand)","  Modelo        : $($hw.Model)",
        "  N Serie       : $($hw.Serial)","  Usuario       : $env:COMPUTERNAME\$env:USERNAME",
        "  Nombre equipo : $env:COMPUTERNAME","",
        $sep2,"  PROGRAMAS INSTALADOS  ($($progs.Count) encontrados)",$sep2)
    $i=1; foreach($p in $progs){$lines+="  {0,4}.  {1}" -f $i++,$p}
    $lines+=@("",$sep,"  Fin del registro",$sep)
    $lines|Out-File -FilePath $path -Encoding UTF8
    
    [System.Windows.Forms.MessageBox]::Show("Registro guardado correctamente.", "Listo", "OK", "Information") | Out-Null
    $form.Close()
})

$form.Add_Shown({
    $txtNombre.Focus()
})

[System.Windows.Forms.Application]::Run($form)

