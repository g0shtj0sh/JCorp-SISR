# JCORP-Postes-DNS - script de démarrage ordinateur (exécuté en SYSTEM par la GPO)
# Donne aux cartes réseau actives les 2 DNS du domaine : DC01 puis DC02.
$dns = '10.2.101.10','10.2.101.151'
$journal = 'C:\Windows\Temp\JCORP-DNS.log'
Get-NetAdapter -Physical | Where-Object Status -eq 'Up' | ForEach-Object {
    Set-DnsClientServerAddress -InterfaceIndex $_.ifIndex -ServerAddresses $dns
    "$(Get-Date -Format s) $($_.Name) -> $($dns -join ', ')" | Add-Content $journal
}
