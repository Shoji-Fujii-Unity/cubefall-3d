# CUBEFALL 3D — smoke test (run via Invoke-Expression)
$stamp=Get-Date -Format 'HHmmss'
$script:port=9700 + (Get-Random -Minimum 0 -Maximum 60)
$script:ud="$env:TEMP\cf_cdp_udata_$stamp"
$script:win="1200,700"
$scriptDir=if($PSScriptRoot){$PSScriptRoot}else{(Get-Location).Path}
$htmlCandidate=Join-Path $scriptDir "index.html"
if(-not (Test-Path $htmlCandidate)){ $htmlCandidate=Join-Path $scriptDir "cubefall-3d\index.html" }
$html=Resolve-Path $htmlCandidate
$script:url="file:///" + $html.Path.Replace('\','/') + "?t=" + $stamp
$script:outdir=Join-Path (Split-Path $html.Path) "shots"
Invoke-Expression ([IO.File]::ReadAllText((Join-Path (Split-Path $html.Path) "_cdp_lib.ps1")))

function Key($code,$vk,$key){
  Send-Msg 'Input.dispatchKeyEvent' ([ordered]@{type='keyDown';code=$code;key=$key;windowsVirtualKeyCode=$vk;nativeVirtualKey=$vk}) | Out-Null
  Pump 60
  Send-Msg 'Input.dispatchKeyEvent' ([ordered]@{type='keyUp';code=$code;key=$key;windowsVirtualKeyCode=$vk;nativeVirtualKey=$vk}) | Out-Null
  Pump 120
}

# ---- boot ----
Write-Host ("ready=" + (Eval 'String(!!window.__CUBEFALL_READY__)') + " fatalHidden=" + (Eval 'String(document.getElementById("fatal").hidden)'))
Write-Host ("dom=" + (Eval 'String(document.querySelectorAll("#rules li").length) + " rules / " + String(document.querySelectorAll(".key").length) + " keys"'))
Write-Host ("title=" + (Eval 'JSON.stringify(__CT.stats())'))
Shot 't_title.png'

# ---- start with a real click ----
Click-El '#btn-start'
Pump 1500
Write-Host ("afterStart=" + (Eval 'JSON.stringify(__CT.stats())'))
Shot 't_game.png'

# ---- keyboard move / pad rotate / pad drop ----
$p0=Eval '(function(){var c=__CT.G.piece; return c? JSON.stringify(c[0]) : "none"})()'
Key 'ArrowLeft' 37 'ArrowLeft'
$p1=Eval '(function(){var c=__CT.G.piece; return c? JSON.stringify(c[0]) : "none"})()'
Key 'ArrowUp' 38 'ArrowUp'
$pA=Eval '(function(){var c=__CT.G.piece; return c? JSON.stringify(c[0]) : "none"})()'
Write-Host ("keyMove " + $p0 + " -> " + $p1 + " -> " + $pA)
Click-El '#k-rotX'; Pump 300
Write-Host ("afterRotate=" + (Eval '(function(){var c=__CT.G.piece; return c? JSON.stringify(c) : "none"})()'))
for($i=0;$i -lt 6;$i++){ Click-El '#k-drop'; Pump 420 }
Write-Host ("settled=" + (Eval 'JSON.stringify(__CT.stats())'))
Shot 't_stack.png'

# ---- camera drag ----
Send-Msg 'Input.dispatchMouseEvent' ([ordered]@{type='mousePressed';x=600.0;y=320.0;button='left';buttons=1;clickCount=1}) | Out-Null
for($i=1;$i -le 12;$i++){ Send-Msg 'Input.dispatchMouseEvent' ([ordered]@{type='mouseMoved';x=[double](600-($i*15));y=[double](320-($i*3));button='left';buttons=1}) | Out-Null; Pump 40 }
Send-Msg 'Input.dispatchMouseEvent' ([ordered]@{type='mouseReleased';x=[double]420.0;y=[double]284.0;button='left';buttons=0;clickCount=1}) | Out-Null
Pump 600
Write-Host ("camAfterDrag=" + (Eval '"theta=" + __CT.cam.theta.toFixed(2) + " phi=" + __CT.cam.phi.toFixed(2) + " r=" + __CT.cam.radius.toFixed(1)'))

# ---- deterministic layer clear (easy = 3x3 shaft, forced straight-3 pieces) ----
Eval '__CT.start("easy"); 1' | Out-Null; Pump 1000
Write-Host ("clearTest start=" + (Eval 'JSON.stringify(__CT.stats())'))
Eval '__CT.force(0); __CT.drop(); 1' | Out-Null; Pump 800                       # middle row
Eval '__CT.force(0); __CT.moveGrid(0,-1); __CT.drop(); 1' | Out-Null; Pump 800  # front row
Write-Host ("twoRows=" + (Eval 'JSON.stringify(__CT.stats())'))
Eval '__CT.force(0); __CT.moveGrid(0,1); __CT.drop(); 1' | Out-Null; Pump 1200  # back row -> layer clear
$cl=Eval 'JSON.stringify(__CT.stats())'
Write-Host ("afterClear=" + $cl)
if($cl -like '*"layers":0*'){ Write-Host 'LAYER CLEAR TEST: FAIL' } else { Write-Host 'LAYER CLEAR TEST: PASS' }
Shot 't_clear.png'

# ---- pause / resume ----
Click-El '#btn-pause'; Pump 700
Write-Host ("paused=" + (Eval 'JSON.stringify(__CT.stats())'))
Shot 't_pause.png'
Click-El '#btn-resume'; Pump 700
Write-Host ("resumed=" + (Eval 'JSON.stringify(__CT.stats())'))

# ---- smart bot play until game over (proves layers can be cleared repeatedly) ----
Eval '__CT.start("normal"); __CT.bot(true,"smart"); 1' | Out-Null
$dl=(Get-Date).AddSeconds(150)
$st=''
while((Get-Date) -lt $dl){
  Pump 4000
  $st=Eval 'JSON.stringify(__CT.stats())'
  if($st -like '*running*:false*'){ break }
  if($st -like '*sc-over*'){ break }
}
Eval '__CT.bot(false); 1' | Out-Null; Pump 500
Write-Host ("smartBotMid=" + (Eval 'JSON.stringify(__CT.stats())'))
# まだ生存しているなら、ランダムプレイに切り替えて確実にゲームオーバーまで進める
if((Eval 'JSON.stringify(__CT.stats())') -like '*"running":true*'){
  Eval '__CT.bot(true); 1' | Out-Null
  $dl2=(Get-Date).AddSeconds(90)
  while((Get-Date) -lt $dl2){ Pump 2500; if((Eval 'JSON.stringify(__CT.stats())') -like '*"running":false*'){ break } }
  Eval '__CT.bot(false); 1' | Out-Null; Pump 800
}
Write-Host ("smartBotEnd=" + (Eval 'JSON.stringify(__CT.stats())'))
Write-Host ("overTitle=" + (Eval 'document.getElementById("over-title").textContent') + " | score=" + (Eval 'document.getElementById("over-score").textContent') + " | " + (Eval 'document.getElementById("over-text").textContent'))
Shot 't_over.png'

# ---- languages ----
Write-Host ("overScreens=[" + (Eval '__CT.stats().screens') + "]")
Eval '__CT.title(); 1' | Out-Null; Pump 700
Write-Host ("backToTitle=[" + (Eval '__CT.stats().screens') + "]")
Click-El '#seg-lang button[data-l="ja"]'; Pump 500
Write-Host ("ja=" + (Eval 'document.documentElement.lang + " / " + document.getElementById("btn-start").textContent + " / " + document.querySelector("#rules li").textContent.slice(0,14)'))
Click-El '#seg-lang button[data-l="zh"]'; Pump 500
Write-Host ("zh=" + (Eval 'document.documentElement.lang + " / " + document.getElementById("btn-start").textContent + " / " + document.querySelector(".stat span").textContent'))
Shot 't_title_zh.png'
Click-El '#seg-lang button[data-l="en"]'; Pump 400

# ---- difficulty + sound ----
Click-El '#seg-diff button[data-d="hard"]'; Pump 400
Click-El '#seg-sound button[data-s="0"]'; Pump 400
Write-Host ("settings=" + (Eval '__CT.saved()'))
Eval '__CT.start("hard"); 1' | Out-Null; Pump 1200
Write-Host ("hardGame=" + (Eval 'JSON.stringify(__CT.stats())'))
Click-El '#btn-sound'; Pump 400
Write-Host ("hudSoundToggle=" + (Eval 'JSON.stringify(__CT.save.sound)') + " saved=" + (Eval '__CT.saved()'))

# ---- portrait hint ----
Set-Viewport 420 820 $true
Write-Host ("portraitScreens=[" + (Eval '__CT.stats().screens') + "]")
Shot 't_portrait.png'
Clear-Viewport
Write-Host ("landscapeScreens=[" + (Eval '__CT.stats().screens') + "]")

# ---- reload: save survives ----
Send-Msg 'Page.navigate' ([ordered]@{url=($url + "&r=2")}) | Out-Null
Pump 10000
Write-Host ("afterReload=" + (Eval '(__CT ? ("ready=" + (window.__CUBEFALL_READY__?1:0) + " best=" + JSON.stringify(__CT.save.best) + " layers=" + __CT.save.layers + " lang=" + __CT.save.lang + " sound=" + __CT.save.sound + " diff=" + __CT.save.diff) : "NOHOOK")'))

Report-Errors
Close-Browser
Write-Host 'DONE'
