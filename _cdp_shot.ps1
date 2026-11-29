# CUBEFALL 3D — screenshot pass (run via Invoke-Expression)
$stamp=Get-Date -Format 'HHmmss'
$script:port=9900 + (Get-Random -Minimum 0 -Maximum 40)
$script:ud="$env:TEMP\cf_cdp_udata_$stamp"
$script:win="1280,760"
$scriptDir=if($PSScriptRoot){$PSScriptRoot}else{(Get-Location).Path}
$htmlCandidate=Join-Path $scriptDir "index.html"
if(-not (Test-Path $htmlCandidate)){ $htmlCandidate=Join-Path $scriptDir "cubefall-3d\index.html" }
$html=Resolve-Path $htmlCandidate
$script:url="file:///" + $html.Path.Replace('\','/') + "?s=" + $stamp
$script:outdir=Join-Path (Split-Path $html.Path) "shots"
Invoke-Expression ([IO.File]::ReadAllText((Join-Path (Split-Path $html.Path) "_cdp_lib.ps1")))

# desktop title (ja)
Pump 2500
Shot 'v_title_ja.png'

function Ensure-Game{
  if((Eval 'JSON.stringify(__CT.stats())') -notlike '*"running":true*'){
    Eval '__CT.title(); __CT.start("normal"); 1' | Out-Null; Pump 1400
  }
}

# gameplay on a phone-sized landscape viewport
Set-Viewport 844 390 $true
Eval '__CT.langSet("ja"); __CT.start("normal"); 1' | Out-Null
Pump 2000
Eval '(() => { __CT.force(3); __CT.moveGrid(0,-1); __CT.drop(); return 1; })()' | Out-Null; Pump 700
Eval '(() => { __CT.force(5); __CT.moveGrid(1,1);  __CT.drop(); return 1; })()' | Out-Null; Pump 700
Eval '(() => { __CT.force(0); __CT.moveGrid(-1,0); __CT.drop(); return 1; })()' | Out-Null; Pump 700
Ensure-Game
Eval '__CT.bot(true,"smart"); 1' | Out-Null; Pump 1300; Shot 'v_phone_landscape.png'; Eval '__CT.bot(false); 1' | Out-Null; Pump 500
Write-Host ("phoneGame=" + (Eval 'JSON.stringify(__CT.stats())'))

# a mid-stack view from a rotated camera
Eval '(() => { __CT.cam.theta += 0.9; __CT.cam.phi = 1.15; return 1; })()' | Out-Null; Pump 500
Ensure-Game
Eval '__CT.bot(true,"smart"); 1' | Out-Null; Pump 1700; Shot 'v_phone_rotated.png'; Eval '__CT.bot(false); 1' | Out-Null; Pump 400

# pause + game over on phone
Ensure-Game
Click-El '#btn-pause'; Pump 700
Shot 'v_phone_pause.png'
if((Eval 'JSON.stringify(__CT.stats())') -like '*paused*:true*'){ Click-El '#btn-resume'; Pump 400 }
Eval '__CT.bot(true,"smart"); 1' | Out-Null
$dl=(Get-Date).AddSeconds(120)
while((Get-Date) -lt $dl){ Pump 3000; if((Eval 'JSON.stringify(__CT.stats())') -like '*running*:false*'){ break } }
Eval '__CT.bot(false); 1' | Out-Null; Pump 800
Shot 'v_phone_over.png'

# portrait hint
Set-Viewport 390 844 $true
Pump 700
Shot 'v_phone_portrait.png'
Clear-Viewport

# title in english / chinese (desktop)
Eval '__CT.title(); __CT.langSet("en"); 1' | Out-Null; Pump 900
Shot 'v_title_en.png'
Eval '__CT.langSet("zh"); 1' | Out-Null; Pump 900
Shot 'v_title_zh.png'
# help screen
Eval '__CT.langSet("ja"); 1' | Out-Null; Pump 600
Click-El '#btn-help2'; Pump 900
Write-Host ("helpScreens=[" + (Eval '__CT.stats().screens') + "] rules=" + (Eval 'String(document.querySelectorAll("#rules li").length)'))
Shot 'v_help.png'
Write-Host ("errors:")
Report-Errors
Close-Browser
Write-Host 'DONE'
