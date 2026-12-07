# JCORP-Postes-AgentGLPI - script de démarrage ordinateur (exécuté en SYSTEM par la GPO)
# Installe GLPI Agent 1.21 s'il est absent, puis l'agent envoie l'inventaire à GLPI (JCORP-SRV01).
$journal = 'C:\Windows\Temp\JCORP-AgentGLPI.log'
if (Get-Service glpi-agent -ErrorAction SilentlyContinue) { "$(Get-Date -Format s) agent deja installe" | Add-Content $journal; exit 0 }
$msi = '\\ad.jcorp\NETLOGON\GLPI\GLPI-Agent-1.21-x64.msi'
$args = "/i `"$msi`" /quiet SERVER=http://10.2.101.153/front/inventory.php TAG=JCorp RUNNOW=1 ADD_FIREWALL_EXCEPTION=1"
$p = Start-Process msiexec.exe -ArgumentList $args -Wait -PassThru
"$(Get-Date -Format s) installation terminee, code $($p.ExitCode)" | Add-Content $journal
