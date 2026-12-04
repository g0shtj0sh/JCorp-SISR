# JCorp : premier démarrage de JCORP-DC02 (lancé une seule fois par autounattend.xml)
New-Item -ItemType Directory -Force C:\JCorp | Out-Null
Start-Transcript C:\JCorp\premier-demarrage.log -Force
$carte = Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1
# Adresse fixe hors du pool DHCP (.11-.150), passerelle du labo, DNS = JCORP-DC01
New-NetIPAddress -InterfaceIndex $carte.ifIndex -IPAddress 10.2.101.151 -PrefixLength 24 -DefaultGateway 10.2.101.1
Set-DnsClientServerAddress -InterfaceIndex $carte.ifIndex -ServerAddresses 10.2.101.10
# Administration à distance (WinRM, port 5985) + ping, pour piloter la suite sans console
Enable-PSRemoting -Force -SkipNetworkProfileCheck
Set-NetFirewallRule -Name 'WINRM-HTTP-In-TCP-PUBLIC' -RemoteAddress Any -ErrorAction SilentlyContinue
Enable-NetFirewallRule -Name 'FPS-ICMP4-ERQ-In' -ErrorAction SilentlyContinue
Stop-Transcript
