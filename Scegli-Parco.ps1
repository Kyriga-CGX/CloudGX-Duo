param(
  [switch]$Testo
)

$ErrorActionPreference = 'Stop'
$regPath = 'D:\CloudGX-Duo\models.json'
$reg = Get-Content $regPath -Raw -Encoding UTF8 | ConvertFrom-Json

function Save-Reg($r) {
  $r | ConvertTo-Json -Depth 10 | Set-Content $regPath -Encoding UTF8
}

# fallback testuale, se le finestre non sono disponibili
if ($Testo) {
  $i = 1
  foreach ($m in $reg.modelli) {
    $mark = if ($m.attivo) { 'x' } else { ' ' }
    Write-Host ("  [{0}] {1}  {2}  ({3} GB)" -f $i, $m.id, $m.nome, $m.vram_gb)
    $i++
  }
  return
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Text = 'CloudGX - parco modelli'
$form.Width = 620
$form.Height = 420
$form.StartPosition = 'CenterScreen'
$form.BackColor = [System.Drawing.Color]::FromArgb(20, 18, 16)
$form.ForeColor = [System.Drawing.Color]::FromArgb(236, 226, 205)

$title = New-Object System.Windows.Forms.Label
$title.Text = 'Spunta i modelli che l orchestratore puo usare'
$title.AutoSize = $true
$title.Left = 18
$title.Top = 14
$title.Font = New-Object System.Drawing.Font('Segoe UI', 11, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($title)

$hint = New-Object System.Windows.Forms.Label
$hint.Text = 'Uno alla volta occupa la GPU: gli altri restano nel parco ma non caricati.'
$hint.AutoSize = $true
$hint.Left = 18
$hint.Top = 42
$hint.ForeColor = [System.Drawing.Color]::FromArgb(160, 150, 130)
$form.Controls.Add($hint)

$list = New-Object System.Windows.Forms.CheckedListBox
$list.Left = 18
$list.Top = 70
$list.Width = 570
$list.Height = 250
$list.CheckOnClick = $true
$list.BackColor = [System.Drawing.Color]::FromArgb(28, 24, 20)
$list.ForeColor = [System.Drawing.Color]::FromArgb(236, 226, 205)
$list.Font = New-Object System.Drawing.Font('Consolas', 10)

foreach ($m in $reg.modelli) {
  $label = ("{0}  -  {1}  ({2} GB)" -f $m.id, $m.nome, $m.vram_gb)
  $idx = $list.Items.Add($label)
  if ($m.attivo) { $list.SetItemChecked($idx, $true) }
}
$form.Controls.Add($list)

$ok = New-Object System.Windows.Forms.Button
$ok.Text = 'Salva'
$ok.Width = 110
$ok.Height = 34
$ok.Left = 478
$ok.Top = 334
$ok.DialogResult = [System.Windows.Forms.DialogResult]::OK
$form.Controls.Add($ok)

$cancel = New-Object System.Windows.Forms.Button
$cancel.Text = 'Annulla'
$cancel.Width = 100
$cancel.Height = 34
$cancel.Left = 368
$cancel.Top = 334
$cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
$form.Controls.Add($cancel)

$form.AcceptButton = $ok
$form.CancelButton = $cancel

$result = $form.ShowDialog()

if ($result -ne [System.Windows.Forms.DialogResult]::OK) {
  Write-Host 'Nessuna modifica.'
  exit 0
}

$checked = @{}
foreach ($idx in $list.CheckedIndices) { $checked[$idx] = $true }

for ($i = 0; $i -lt $reg.modelli.Count; $i++) {
  $reg.modelli[$i] | Add-Member -NotePropertyName attivo -NotePropertyValue ($checked.ContainsKey($i)) -Force
}

# il default deve restare attivo, altrimenti l orchestratore non ha il ripiego
$def = $reg.modelli | Where-Object { $_.id -eq $reg.default }
if ($def -and -not $def.attivo) {
  $def.attivo = $true
  Write-Host "Il default '$($reg.default)' e' stato riattivato: serve come ripiego."
}

Save-Reg $reg

Write-Host 'Parco aggiornato:'
foreach ($m in $reg.modelli) {
  $mark = if ($m.attivo) { 'spuntato' } else { '-' }
  Write-Host ("  {0,-12} {1}" -f $m.id, $mark)
}
