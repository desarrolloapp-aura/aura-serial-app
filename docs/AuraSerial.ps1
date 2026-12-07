Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
$VERSION = "2.0.0"
if ($PSScriptRoot -and $PSScriptRoot -ne "") { $SCRIPT_DIR = $PSScriptRoot } else { $SCRIPT_DIR = [System.IO.Path]::GetDirectoryName([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) }
$APP_DIR = $SCRIPT_DIR
if ((Split-Path $APP_DIR -Leaf) -eq "docs") { $APP_DIR = Split-Path $APP_DIR -Parent }
$REGISTROS = Join-Path $APP_DIR "registros"
function C([string]$h){ [System.Drawing.ColorTranslator]::FromHtml($h) }
$CB = C "#0d1117"; $CB2 = C "#161b22"; $CB3 = C "#21262d"; $CG = C "#238636"; $CG2 = C "#2ea043"; $CBL = C "#1f6feb"; $CLL = C "#58a6ff"; $CT = C "#e6edf3"; $CD = C "#8b949e"; $CBR = C "#30363d"; $CE = C "#79c0ff"
$FT = [System.Drawing.Font]::new("Segoe UI",17,[System.Drawing.FontStyle]::Bold)
$FS = [System.Drawing.Font]::new("Segoe UI",8,[System.Drawing.FontStyle]::Bold)
$FM = [System.Drawing.Font]::new("Segoe UI",9)
$FSM = [System.Drawing.Font]::new("Segoe UI",8)
$FMO = [System.Drawing.Font]::new("Consolas",8)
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
$form=New-Object System.Windows.Forms.Form
$form.Text="Aura Serial  v$VERSION";$form.BackColor=$CB;$form.FormBorderStyle="FixedSingle";$form.MaximizeBox=$false;$form.StartPosition="CenterScreen"
$Y=0
$bar=New-Object System.Windows.Forms.Panel;$bar.BackColor=$CBL;$bar.Location="0,0";$bar.Size="560,4";$form.Controls.Add($bar);$Y=4
$hdr=New-Object System.Windows.Forms.Panel;$hdr.BackColor=$CB2;$hdr.Location="0,$Y";$hdr.Size="560,68"
$t1=New-Object System.Windows.Forms.Label;$t1.Text="AURA SERIAL";$t1.Font=$FT;$t1.ForeColor=$CT;$t1.BackColor=$CB2;$t1.TextAlign="MiddleCenter";$t1.Location="0,8";$t1.Size="560,30"
$t2=New-Object System.Windows.Forms.Label;$t2.Text="Sistema de Registro de Equipos";$t2.Font=$FSM;$t2.ForeColor=$CD;$t2.BackColor=$CB2;$t2.TextAlign="MiddleCenter";$t2.Location="0,40";$t2.Size="560,20"
$hdr.Controls.AddRange(@($t1,$t2));$form.Controls.Add($hdr);$Y+=70
$s1=New-Object System.Windows.Forms.Panel;$s1.BackColor=$CBR;$s1.Location="0,$Y";$s1.Size="560,1";$form.Controls.Add($s1);$Y+=8
$script:Fields=@{}
function Add-Section([string]$txt){
    $l=New-Object System.Windows.Forms.Label;$l.Text=$txt;$l.Font=$FS;$l.ForeColor=$CLL;$l.BackColor=$CB;$l.AutoSize=$true;$l.Location="28,$($script:Y+8)";$form.Controls.Add($l)
    $ln=New-Object System.Windows.Forms.Panel;$ln.BackColor=$CBR;$ln.Location="$(28+$l.PreferredWidth+10),$($script:Y+17)";$ln.Size="$(560-28-$l.PreferredWidth-36),1";$form.Controls.Add($ln);$script:Y+=34
}
function Add-Field([string]$key,[string]$lbl,[bool]$edit=$false){
    $l=New-Object System.Windows.Forms.Label;$l.Text=$lbl;$l.Font=$FM;$l.ForeColor=$CD;$l.BackColor=$CB;$l.Location="28,$($script:Y+3)";$l.Size="110,22"
    $tb=New-Object System.Windows.Forms.TextBox;$tb.Font=$FM;$tb.ReadOnly=(-not $edit);$tb.BackColor=if($edit){$CB3}else{$CB};$tb.ForeColor=if($edit){$CT}else{$CE};$tb.BorderStyle="FixedSingle";$tb.Location="142,$($script:Y)";$tb.Size="388,26"
    if(-not $edit){$tb.Text="Cargando..."};$form.Controls.AddRange(@($l,$tb));$script:Fields[$key]=$tb;$script:Y+=32
}
Add-Section "DATOS DEL TECNICO";Add-Field "Nombre" "Nombre" $true;Add-Field "Obra" "Obra" $true
$script:Y+=6;Add-Section "INFORMACION DEL EQUIPO"
Add-Field "Marca" "Marca";Add-Field "Modelo" "Modelo";Add-Field "Serial" "N Serie";Add-Field "User" "Usuario";Add-Field "Computer" "Nombre equipo"
$script:Y+=6;Add-Section "PROGRAMAS INSTALADOS"
$lb=New-Object System.Windows.Forms.ListBox;$lb.Font=$FMO;$lb.BackColor=$CB3;$lb.ForeColor=$CE;$lb.BorderStyle="FixedSingle";$lb.SelectionMode="One";$lb.Location="28,$($script:Y)";$lb.Size="502,148";$form.Controls.Add($lb);$script:Y+=156
$lbSt=New-Object System.Windows.Forms.Label;$lbSt.Text="Cargando lista de programas...";$lbSt.Font=$FSM;$lbSt.ForeColor=$CD;$lbSt.BackColor=$CB;$lbSt.Location="28,$($script:Y)";$lbSt.Size="502,18";$form.Controls.Add($lbSt);$script:Y+=22
$s2=New-Object System.Windows.Forms.Panel;$s2.BackColor=$CBR;$s2.Location="0,$($script:Y+6)";$s2.Size="560,1";$form.Controls.Add($s2)
$ftr=New-Object System.Windows.Forms.Panel;$ftr.BackColor=$CB2;$ftr.Location="0,$($script:Y+8)";$ftr.Size="560,66";$form.Controls.Add($ftr)
$form.ClientSize=[System.Drawing.Size]::new(560,$script:Y+76)
$btn=New-Object System.Windows.Forms.Button;$btn.Text="GUARDAR REGISTRO";$btn.Font=[System.Drawing.Font]::new("Segoe UI",11,[System.Drawing.FontStyle]::Bold);$btn.BackColor=$CG;$btn.ForeColor=$CT;$btn.FlatStyle="Flat";$btn.FlatAppearance.BorderSize=0;$btn.Size="220,40";$btn.Location="170,10";$btn.Cursor="Hand"
$btn.Add_MouseEnter({$btn.BackColor=$CG2});$btn.Add_MouseLeave({$btn.BackColor=$CG});$ftr.Controls.Add($btn)
$lv=New-Object System.Windows.Forms.Label;$lv.Text="Version $VERSION";$lv.Font=$FSM;$lv.ForeColor=$CBR;$lv.BackColor=$CB2;$lv.TextAlign="MiddleCenter";$lv.Location="0,54";$lv.Size="560,14";$ftr.Controls.Add($lv)
$form.Add_Shown({
    $hw=Get-HardwareInfo
    $script:Fields["Marca"].Text=$hw.Brand;$script:Fields["Modelo"].Text=$hw.Model;$script:Fields["Serial"].Text=$hw.Serial
    $script:Fields["User"].Text="$env:COMPUTERNAME\$env:USERNAME";$script:Fields["Computer"].Text=$env:COMPUTERNAME
    $progs=Get-InstalledPrograms;$script:Programs=$progs
    $lb.Items.Clear();foreach($p in $progs){[void]$lb.Items.Add("  $p")}
    $lbSt.Text="  $($progs.Count) programas instalados detectados.";$lbSt.ForeColor=$CG2
})
$btn.Add_Click({
    $nombre=$script:Fields["Nombre"].Text.Trim();$obra=$script:Fields["Obra"].Text.Trim()
    if(-not $nombre){[System.Windows.Forms.MessageBox]::Show("Por favor ingresa el Nombre del tecnico.","Campo requerido","OK","Warning")|Out-Null;return}
    if(-not $obra){[System.Windows.Forms.MessageBox]::Show("Por favor ingresa el nombre de la Obra.","Campo requerido","OK","Warning")|Out-Null;return}
    if(-not(Test-Path $REGISTROS)){New-Item -ItemType Directory -Path $REGISTROS|Out-Null}
    $now=Get-Date;$ts=$now.ToString("yyyyMMdd_HHmmss")
    $nombreLimpio=$nombre -replace '[\\/:*?"<>|]','_'
    $file="${nombreLimpio}_${ts}.txt";$path=Join-Path $REGISTROS $file
    $sep="="*62;$sep2="-"*62
    $lines=@($sep,"        AURA SERIAL  -  REGISTRO DE EQUIPO","        Version $VERSION",$sep,"",
        "  Fecha y hora  : $($now.ToString('dd/MM/yyyy  HH:mm:ss'))","  Nombre        : $nombre","  Obra          : $obra","",
        $sep2,"  INFORMACION DEL EQUIPO",$sep2,
        "  Marca         : $($script:Fields['Marca'].Text)","  Modelo        : $($script:Fields['Modelo'].Text)",
        "  N Serie       : $($script:Fields['Serial'].Text)","  Usuario       : $($script:Fields['User'].Text)",
        "  Nombre equipo : $($script:Fields['Computer'].Text)","",
        $sep2,"  PROGRAMAS INSTALADOS  ($($script:Programs.Count) encontrados)",$sep2)
    $i=1;foreach($p in $script:Programs){$lines+="  {0,4}.  {1}" -f $i++,$p}
    $lines+=@("",$sep,"  Fin del registro",$sep)
    $lines|Out-File -FilePath $path -Encoding UTF8
    [System.Windows.Forms.MessageBox]::Show("Registro guardado correctamente.`n`nArchivo: $file","Guardado","OK","Information")|Out-Null
    Start-Process explorer.exe $REGISTROS;$form.Close()
})
[System.Windows.Forms.Application]::Run($form)
