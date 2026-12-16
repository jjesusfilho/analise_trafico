# Acabamento do DOCX com o Word: capa, tabelas e sumário.
# Uso, em reports/: powershell -ExecutionPolicy Bypass -File estilo/finalizar_docx.ps1 relatorio.docx [pdf de conferência]
param([string]$docx, [string]$pdf)
$w = New-Object -ComObject Word.Application; $w.Visible = $false; $w.DisplayAlerts = 0
try {
  $d = $w.Documents.Open((Resolve-Path $docx).Path)
  $s = $d.Shapes.AddPicture((Resolve-Path (Join-Path $PSScriptRoot 'capa.png')).Path, $false, $true, 0, 0, 595.3, 841.9, $d.Paragraphs.Item(1).Range)
  $s.LockAspectRatio = 0; $s.RelativeHorizontalPosition = 1; $s.RelativeVerticalPosition = 1; $s.Left = 0; $s.Top = 0; $s.Width = 595.3; $s.Height = 841.9; $s.WrapFormat.Type = 5
  $s.AlternativeText = 'Capa do relatorio'
  foreach ($ext in $d.Tables) { foreach ($t in $ext.Tables) {
    $n = $t.Columns.Count; $texto = ($t.Rows.Item(1).Range.Text -match 'Como interpretar')
    $t.Rows.Alignment = 1
    for ($c = 1; $c -le $n; $c++) { foreach ($cel in $t.Columns.Item($c).Cells) { if ($c -eq 1 -or $texto) { $cel.Range.ParagraphFormat.Alignment = 0 } else { $cel.Range.ParagraphFormat.Alignment = 2 } } }
    if ($texto) { $t.AllowAutoFit = $false; $k = 1; foreach ($l in 90, 95, 250) { $t.Columns.Item($k).Width = $l; $k++ } } else { $t.AllowAutoFit = $true; $t.AutoFitBehavior(1) }
    $t.TopPadding = 1.5; $t.BottomPadding = 1.5
    foreach ($b in -1, -3) { $t.Borders.Item($b).LineStyle = 1; $t.Borders.Item($b).LineWidth = 8 }
    $t.Rows.Item(1).Borders.Item(-3).LineStyle = 1; $t.Rows.Item(1).Borders.Item(-3).LineWidth = 4; $t.Rows.Item(1).Range.Font.Bold = 1
  } }
  foreach ($id in -20, -21) { $e = $d.Styles.Item($id).ParagraphFormat; $e.SpaceBefore = 2; $e.SpaceAfter = 1; $e.LineSpacingRule = 0 }
  foreach ($t in $d.TablesOfContents) { $t.Update() }
  $d.Save(); if ($pdf) { $d.ExportAsFixedFormat($pdf, 17) }
  Write-Output ("paginas " + $d.ComputeStatistics(2)); $d.Close($false)
} finally { $w.Quit() }
