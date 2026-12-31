# Tests the FHM app on simulated iPhones with GitHub Actions (Windows PowerShell).
# Keep this file, personas.json and fhm.md in your my-testers folder, then run one of:
#   .\run-iphones.ps1 try      2 iPhones, do this first
#   .\run-iphones.ps1 1        batch 1: 7 iPhones
#   .\run-iphones.ps1 2        batch 2: 7 iPhones
#   .\run-iphones.ps1 3        batch 3: 6 iPhones
param([Parameter(Mandatory = $true)][ValidateSet('try', '1', '2', '3')][string]$Batch)
Set-Location $PSScriptRoot
if (-not (Test-Path AGENT_BRIEF.md)) { Write-Host 'Put this file in your my-testers folder first.'; exit 1 }

$groups = @{
  'try' = 'mina,ruth'
  '1'   = 'mina,samir,teta,peterh,ruth,youssef,isaac'
  '2'   = 'george,daniel,mariam,hanna,nadia,tim,esther'
  '3'   = 'lydia,boulos,sara,mark,claire,simon'
}

if (Test-Path fhm.md) { Move-Item -Force fhm.md briefs/fhm.md }
if (-not (Test-Path briefs/fhm.md)) { Write-Host 'fhm.md is missing from this folder.'; exit 1 }
if (-not (Select-String -Quiet -SimpleMatch '"id": "mina"' personas.json)) { Write-Host 'Replace personas.json with the FHM one first.'; exit 1 }

git add personas.json briefs/fhm.md
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
  git commit -m 'Add FHM iPhone testers'
  if ($LASTEXITCODE -ne 0) { Write-Host 'Commit failed. Nothing was started.'; exit 1 }
}
git push
if ($LASTEXITCODE -ne 0) { Write-Host 'Push failed. Nothing was started.'; exit 1 }

# The iPhone app is a shell that opens the live site, so the website itself is not built here.
# Capacitor 8 needs Node 22+, and the workflow uses Node 20.
# No double quotes inside the command: older PowerShell drops them.
$build = "npm ci && npx -y node@24 node_modules/@capacitor/cli/bin/capacitor sync ios && xcodebuild -project ios/App/App.xcodeproj -scheme App -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath dd CODE_SIGNING_ALLOWED=NO build"
gh workflow run agent-testers.yml -f android_personas=none -f "ios_personas=$($groups[$Batch])" `
  -f source_repo=savankajo/FHM -f app_dir=. -f app_id=com.savankajo.fhm -f brief=briefs/fhm.md `
  -f "ios_build=$build" -f ios_app_path=dd/Build/Products/Debug-iphonesimulator/App.app
if ($LASTEXITCODE -ne 0) { Write-Host 'GitHub did not start the run.'; exit 1 }
Write-Host 'Started. Watch it on GitHub: my-testers, Actions tab.'
