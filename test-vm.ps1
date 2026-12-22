<#
  Raji Linux - test it in a Hyper-V virtual machine. Your PC's own disks are never touched.
    -Action Start       download and check the Bazzite installer (once), make the VM (once), start it, open its window
    -Action Stop        shut the VM down
    -Action SecureBoot  turn Secure Boot on (only after enrolling the key inside the VM)
    -Action Remove      delete the VM and its virtual disk (the installer is kept)
  Needs an administrator window and Hyper-V.
#>
param([ValidateSet('Start', 'Stop', 'SecureBoot', 'Remove')][string]$Action = 'Start',
      [string]$Name = 'RajiLinux-Test', [string]$Folder = 'C:\RajiLabs\RajiLabs-VMs', [int]$MemoryGB = 8, [int]$Cpu = 4, [int]$DiskGB = 100)
$ErrorActionPreference = 'Stop'
$isoName = 'bazzite-stable-live-amd64.iso'      # KDE desktop, AMD graphics
$url = "https://download.bazzite.gg/$isoName"
function Say($t, $c = 'Gray') { Write-Host $t -ForegroundColor $c }

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Open PowerShell as administrator, then run this again.' }
if (-not (Get-Command New-VM -ErrorAction SilentlyContinue)) { throw 'Hyper-V is not turned on.' }
$vm = Get-VM -Name $Name -ErrorAction SilentlyContinue
if ($Action -ne 'Start' -and -not $vm) { Say "There is no VM called $Name." Yellow; return }

if ($Action -eq 'Stop') { if ($vm.State -ne 'Off') { Stop-VM -Name $Name -Force }; Say 'VM is off.' Green; return }
if ($Action -eq 'SecureBoot') {
    if ($vm.State -ne 'Off') { Stop-VM -Name $Name -Force }
    Set-VMFirmware -VMName $Name -EnableSecureBoot On -SecureBootTemplate MicrosoftUEFICertificateAuthority
    Start-VM -Name $Name
    Start-Process vmconnect.exe -ArgumentList 'localhost', $Name
    Say 'Secure Boot is on and the VM is starting. In it, "raji check" should now say Secure Boot is on.' Green
    return
}
if ($Action -eq 'Remove') {
    if ((Read-Host "Delete the VM $Name and everything inside it? Type YES") -cne 'YES') { Say 'Nothing was deleted.'; return }
    if ($vm.State -ne 'Off') { Stop-VM -Name $Name -TurnOff -Force }
    $disk = Join-Path $Folder "$Name.vhdx"
    Remove-VM -Name $Name -Force
    if (Test-Path -LiteralPath $disk) { Remove-Item -LiteralPath $disk }
    Say 'VM deleted.' Green
    return
}

# ---- Start: installer
if (-not $vm) {
    New-Item -ItemType Directory -Force $Folder | Out-Null
    $iso = Join-Path $Folder $isoName
    if (-not (Test-Path -LiteralPath $iso)) {
        $free = [math]::Round((Get-Item -LiteralPath $Folder).PSDrive.Free / 1GB)
        if ($free -lt 80) { throw "Only $free GB free on that drive. The test needs about 80 GB." }
        Say 'The Bazzite installer is a very large download, several GB. Use home Wi-Fi or a cable, not a phone hotspot.' Yellow
        if ((Read-Host 'Download it now? Type YES') -cne 'YES') { Say 'Stopped. Nothing was downloaded.'; return }
        $want = ((& curl.exe -fsSL "$url-CHECKSUM") -join ' ')
        if ($want -notmatch '\b([0-9a-fA-F]{64})\b') { throw 'Could not read the official checksum. Check your connection and run this again.' }
        $want = $Matches[1]
        # -C - continues where a dropped download stopped
        & curl.exe -fL --retry 5 --retry-delay 5 -C - -o "$iso.part" $url
        $got = $LASTEXITCODE
        if (-not (Test-Path -LiteralPath "$iso.part")) { throw "The download did not start (curl $got). Run this again." }
        Say 'Checking the download...'
        if ((Get-FileHash -LiteralPath "$iso.part" -Algorithm SHA256).Hash -ne $want) {
            if ($got -ne 0) { throw 'The download stopped early. Run this again and it will continue from there.' }
            Remove-Item -LiteralPath "$iso.part"
            throw 'The download did not match the official checksum, so it was deleted. Run this again.'
        }
        Move-Item -LiteralPath "$iso.part" -Destination $iso
        Say 'Download matches the official checksum.' Green
    }

    # ---- Start: VM
    $disk = Join-Path $Folder "$Name.vhdx"
    if (Test-Path -LiteralPath $disk) { throw "$disk already exists without its VM. Move or delete it first." }
    New-VHD -Path $disk -SizeBytes ([int64]$DiskGB * 1GB) -Dynamic | Out-Null
    New-VM -Name $Name -Generation 2 -MemoryStartupBytes ([int64]$MemoryGB * 1GB) -Path $Folder -VHDPath $disk -SwitchName 'Default Switch' | Out-Null
    Set-VMMemory -VMName $Name -DynamicMemoryEnabled $false
    Set-VMProcessor -VMName $Name -Count $Cpu
    Set-VM -Name $Name -AutomaticCheckpointsEnabled $false
    Set-VMKeyProtector -VMName $Name -NewLocalKeyProtector
    Enable-VMTPM -VMName $Name
    # Bazzite's own key is not enrolled yet, so Secure Boot starts off. -Action SecureBoot turns it on later.
    Set-VMFirmware -VMName $Name -EnableSecureBoot Off
    Add-VMDvdDrive -VMName $Name -Path $iso
    # Virtual disk first: it is empty now, so the installer starts; after installing, the new system starts
    Set-VMFirmware -VMName $Name -BootOrder (Get-VMHardDiskDrive -VMName $Name), (Get-VMDvdDrive -VMName $Name)
    Say "VM made: $Cpu processors, $MemoryGB GB memory, $DiskGB GB virtual disk, virtual security chip." Green
}
if ((Get-VM -Name $Name).State -ne 'Running') { Start-VM -Name $Name }
Start-Process vmconnect.exe -ArgumentList 'localhost', $Name
Say ''
Say 'The VM window is opening. INSIDE that window:' Cyan
Say '  1. Install Bazzite on the one disk shown. It is the empty virtual disk.'
Say '     Turn on disk encryption if you want to test it. Restart when it finishes.'
Say '  2. If a blue screen about keys appears, choose Continue boot.'
Say '  3. Open the Terminal in Bazzite, not PowerShell, and type:'
Say '       sudo bootc switch ghcr.io/rajilabs/raji-linux:latest' White
Say '       systemctl reboot' White
Say '  4. After the restart, open Terminal again and type:  raji check'
