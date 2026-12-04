# Builds dist\SnR Helpdesk\SnR Helpdesk.exe (bundled Java runtime, no Java install needed).
# Usage:  powershell -ExecutionPolicy Bypass -File build-exe.ps1
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

# jpackage needs JDK 14+. Use JAVA_HOME if set, otherwise the JDK 19 on this machine.
$jdk = if ($env:JAVA_HOME -and (Test-Path "$env:JAVA_HOME\bin\jpackage.exe")) { $env:JAVA_HOME } else { 'C:\Program Files\Java\jdk-19' }
if (-not (Test-Path "$jdk\bin\jpackage.exe")) { throw "jpackage not found. Set JAVA_HOME to a JDK 17+." }
if (-not (Test-Path 'config.properties')) { throw "config.properties is missing (see README)." }

$appName = 'SnR Helpdesk'
Remove-Item -Recurse -Force build, dist -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force build\classes, build\jar | Out-Null

# 1. Compile
$sources = Get-ChildItem -Recurse src -Filter *.java | ForEach-Object { $_.FullName }
& "$jdk\bin\javac.exe" --release 17 -encoding UTF-8 -d build\classes $sources
if ($LASTEXITCODE) { throw "javac failed" }

# 2. Jar (config.properties bundled as a fallback; a config.properties next to the exe's working folder overrides it)
Copy-Item config.properties build\classes\
& "$jdk\bin\jar.exe" --create --file build\jar\snr-helpdesk.jar --main-class snr.Main -C build\classes .
if ($LASTEXITCODE) { throw "jar failed" }

# 3. Native app image with its own trimmed Java runtime
& "$jdk\bin\jpackage.exe" --type app-image --name $appName --app-version 1.0 `
    --input build\jar --main-jar snr-helpdesk.jar --main-class snr.Main `
    --add-modules java.base,java.desktop,java.net.http,java.prefs `
    --dest dist
if ($LASTEXITCODE) { throw "jpackage failed" }

Write-Host "`nBuilt: dist\$appName\$appName.exe  (share the whole 'dist\$appName' folder, e.g. as a zip)"
