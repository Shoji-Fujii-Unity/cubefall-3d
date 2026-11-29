# CUBEFALL 3D — debug: greedy bot performance per difficulty
$stamp=Get-Date -Format 'HHmmss'
$script:port=9860 + (Get-Random -Minimum 0 -Maximum 40)
$script:ud="$env:TEMP\cf_cdp_udata_$stamp"
$script:win="900,600"
$scriptDir=if($PSScriptRoot){$PSScriptRoot}else{(Get-Location).Path}
$htmlCandidate=Join-Path $scriptDir "index.html"
if(-not (Test-Path $htmlCandidate)){ $htmlCandidate=Join-Path $scriptDir "cubefall-3d\index.html" }
$html=Resolve-Path $htmlCandidate
$script:url="file:///" + $html.Path.Replace('\','/') + "?b=" + $stamp
$script:outdir=Join-Path (Split-Path $html.Path) "shots"
Invoke-Expression ([IO.File]::ReadAllText((Join-Path (Split-Path $html.Path) "_cdp_lib.ps1")))

foreach($d in @('easy','normal','hard','normal')){
  Eval ('__CT.title(); __CT.start("' + $d + '"); __CT.bot(true,"smart"); 1') | Out-Null
  $dl=(Get-Date).AddSeconds(120)
  $st=''
  while((Get-Date) -lt $dl){
    Pump 4000
    $st=Eval 'JSON.stringify(__CT.stats())'
    if($st -like '*running*:false*'){ break }
  }
  Eval '__CT.bot(false); 1' | Out-Null
  Pump 400
  Write-Host ($d + ' => ' + $st)
}
Report-Errors
Close-Browser
Write-Host 'DONE'
