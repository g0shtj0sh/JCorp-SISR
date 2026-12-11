# Installe toutes les mises a jour Microsoft Update (sauf previsions), sans redemarrer. Journal : C:\JCorp\maj.log
$log = "C:\JCorp\maj.log"
function L($m) { "$(Get-Date -f 'yyyy-MM-dd HH:mm:ss') $m" | Out-File $log -Append -Encoding utf8 }
L "Debut"
$ses = New-Object -ComObject Microsoft.Update.Session
$s = $ses.CreateUpdateSearcher(); $s.ServerSelection = 2
$r = $s.Search("IsInstalled=0 and IsHidden=0")
$col = New-Object -ComObject Microsoft.Update.UpdateColl
foreach ($u in $r.Updates) { if ($u.Title -notmatch "Pr.version") { if (-not $u.EulaAccepted) { $u.AcceptEula() }; [void]$col.Add($u); L "A installer : $($u.Title)" } }
if ($col.Count -eq 0) { L "Rien a installer"; L "FIN"; exit }
$d = $ses.CreateUpdateDownloader(); $d.Updates = $col; $dr = $d.Download(); L "Telechargement : code $($dr.ResultCode)"
$i = $ses.CreateUpdateInstaller(); $i.Updates = $col; $ir = $i.Install()
for ($k = 0; $k -lt $col.Count; $k++) { L "Resultat $($ir.GetUpdateResult($k).ResultCode) : $($col.Item($k).Title)" }
L "Installation : code $($ir.ResultCode), redemarrage requis : $($ir.RebootRequired)"
L "FIN"
