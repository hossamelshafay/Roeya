$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$java = Get-ChildItem (Join-Path $project '.tooling/firebase-java21') -Filter java.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
if ($java) {
  $env:JAVA_HOME = Split-Path (Split-Path $java.FullName -Parent) -Parent
  $env:PATH = "$env:JAVA_HOME/bin;$env:PATH"
}
$firebase = Get-Command firebase.cmd -ErrorAction SilentlyContinue
$firebasePath = if ($firebase) { $firebase.Source } else { $null }
if (!$firebasePath) {
  $candidate = Join-Path $env:APPDATA 'npm/firebase.cmd'
  if (Test-Path -LiteralPath $candidate) { $firebasePath = $candidate }
}
if (!$firebasePath) { throw 'The existing Firebase CLI must be available on PATH.' }
Push-Location (Join-Path $project 'firebase')
try {
  & $firebasePath emulators:exec --config emulator.json --project demo-roaye-rules --only auth,firestore,storage 'node run-acceptance.mjs'
  $result = $LASTEXITCODE
} finally { Pop-Location }
exit $result
