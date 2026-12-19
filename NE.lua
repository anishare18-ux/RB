--[[ Lumberjack AutoFarm | Northline RP (PlaceId 15182389440)
 Flow (PROVEN in-game): Manager prompt -> Tool Selection -> Start Work (Axe1)
  -> TP to biggest tree (max SizedTree) -> prompt Tree + Axe Activate -> felled (PlayerTrees)
  -> anchor parts -> PivotTo SellTreeLumber zone -> WoodReceiver prompt Sell -> paid (~$1725-2100 x size)
 Anti-AFK (VirtualUser on Idled + periodic jump). Mobile GUI: touch drag, 42px buttons, X=toggle (PC).
 $/hour live from measured earnings. Death watchdog: clicks ToHospital if dead. ]]
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RS=game.ReplicatedStorage
local LP=Players.LocalPlayer
_G.LJ_FARM_TOKEN=(_G.LJ_FARM_TOKEN or 0)+1
local TOKEN=_G.LJ_FARM_TOKEN
local Settings={Running=false, AntiAFK=true}
local startMoney=0; local startTime=os.time(); local paidCycles=0; local stage="Idle"
local zonePosForClone=nil; local wrPosForClone=nil
local function alive() return _G.LJ_FARM_TOKEN==TOKEN end
local function money() local ls=LP:FindFirstChild("leaderstats"); local m=ls and ls:FindFirstChild("Money"); return m and m.Value or 0 end
local function ljxp() local ws=LP:FindFirstChild("WorkSkills"); local t=ws and ws:FindFirstChild("LumberJack"); return t and t.Value or 0 end
local function hrp() local c=LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c=LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function waitS(s) local t0=os.clock(); while os.clock()-t0<s and alive() and Settings.Running do task.wait(math.min(0.15,s)) end end
local function fmt(n) local s=tostring(math.floor(n)); local out=""; while #s>3 do out=","..s:sub(-3)..out; s=s:sub(1,-4) end; return s..out end
local function setAnchored(on) local h=hrp(); if h then h.Anchored=on==true end end
local function tp(pos,lookAt)
  local h=hrp(); if not h or not pos then return false end
  h.Anchored=false
  if lookAt then h.CFrame=CFrame.new(pos+Vector3.new(0,3,0), lookAt) else h.CFrame=CFrame.new(pos+Vector3.new(0,3,0)) end
  pcall(function() h.AssemblyLinearVelocity=Vector3.zero end)
  return true
end
local function tpHold(pos,lookAt,times)
  for i=1,(times or 3) do if not alive() or not Settings.Running then break end; tp(pos,lookAt); task.wait(0.45) end
end
-- GUI (mobile)
local host=LP:WaitForChild("PlayerGui")
pcall(function() if gethui then host=gethui() end end)
for _,d in ipairs(host:GetDescendants()) do if d.Name=="LumberjackAutoFarm" and d:IsA("ScreenGui") then d:Destroy() end end
for _,d in ipairs(LP.PlayerGui:GetDescendants()) do if d.Name=="LumberjackAutoFarm" and d:IsA("ScreenGui") then d:Destroy() end end
local gui=Instance.new("ScreenGui"); gui.Name="LumberjackAutoFarm"; gui.ResetOnSpawn=false; gui.DisplayOrder=999; gui.Parent=host
local main=Instance.new("Frame"); main.AnchorPoint=Vector2.new(1,0.5); main.Position=UDim2.new(1,-8,0.5,0); main.Size=UDim2.new(0,292,0,232); main.BackgroundColor3=Color3.fromRGB(13,17,22); main.BorderSizePixel=0; main.Active=true; main.Parent=gui
local mc=Instance.new("UICorner"); mc.CornerRadius=UDim.new(0,10); mc.Parent=main
local ms=Instance.new("UIStroke"); ms.Color=Color3.fromRGB(200,140,40); ms.Thickness=2; ms.Parent=main
local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,38); bar.BackgroundColor3=Color3.fromRGB(120,75,20); bar.BorderSizePixel=0; bar.Parent=main
local bc=Instance.new("UICorner"); bc.CornerRadius=UDim.new(0,10); bc.Parent=bar
local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,-12,1,0); title.Position=UDim2.new(0,10,0,0); title.BackgroundTransparency=1; title.Text="LUMBERJACK AUTO FARM"; title.TextColor3=Color3.fromRGB(255,255,255); title.Font=Enum.Font.GothamBold; title.TextSize=15; title.TextXAlignment=Enum.TextXAlignment.Left; title.Parent=bar
local status=Instance.new("TextLabel"); status.Size=UDim2.new(1,-12,0,74); status.Position=UDim2.new(0,6,0,42); status.BackgroundTransparency=1; status.TextWrapped=true; status.Text="Idle"; status.TextColor3=Color3.fromRGB(255,210,90); status.Font=Enum.Font.GothamBold; status.TextSize=12; status.TextXAlignment=Enum.TextXAlignment.Left; status.TextYAlignment=Enum.TextYAlignment.Top; status.Parent=main
local function upd()
  local elapsed=math.max(20,os.time()-startTime); local earned=math.max(0,money()-startMoney)
  local perHour=earned/elapsed*3600
  status.Text=stage.."\n$ "..fmt(money()).." (+$"..fmt(earned)..")\n$/hour: $"..fmt(perHour).." | $/min: $"..fmt(perHour/60).."\nTrees: "..paidCycles.." ("..fmt(paidCycles/elapsed*3600).."/hr) | XP "..ljxp()
end
-- visual clone (doppelganger): manual rig copy, synced to farm stages
local cloneModel=nil; local cloneParts={}; local cloneTarget=nil
local function realSetTransparency(v)
  local c=LP.Character; if not c then return end
  for _,d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then pcall(function() d.Transparency=v end) end end
end
local function buildClone()
  local char=LP.Character; local ch=char and char:FindFirstChild("HumanoidRootPart"); if not ch then return nil end
  if cloneModel then pcall(function() cloneModel:Destroy() end) end
  local model=Instance.new("Model"); model.Name="LJ_CLONE"
  local parts={}
  for _,d in ipairs(char:GetDescendants()) do
    if d:IsA("BasePart") then
      local np
      if d:IsA("MeshPart") then np=Instance.new("MeshPart"); pcall(function() np.MeshId=d.MeshId; np.TextureID=d.TextureID end)
      else np=Instance.new("Part") end
      np.Name=d.Name; np.Size=d.Size; np.Color=d.Color; np.Material=d.Material
      np.Anchored=true; np.CanCollide=false; np.Massless=true
      table.insert(parts,{part=np,offset=ch.CFrame:ToObjectSpace(d.CFrame)})
      np.Parent=model
    end
  end
  model.Parent=workspace
  cloneModel=model; cloneParts=parts
  return model
end
local function setCloneAt(cf)
  if not cloneModel then return end
  for _,e in ipairs(cloneParts) do pcall(function() e.part.CFrame=cf*e.offset end) end
end
task.spawn(function()
  local t0=os.clock()
  while alive() and gui.Parent do
    if cloneModel and Settings.Running and cloneTarget then
      local bob=0
      if stage:find("chop") then bob=math.sin((os.clock()-t0)*7)*0.18 end
      pcall(function() setCloneAt(CFrame.new(cloneTarget+Vector3.new(0,2,0), cloneTarget+Vector3.new(0,2,1))*CFrame.Angles(bob,0,0)) end)
    end
    task.wait(0.08)
  end
end)
pcall(function() local o=workspace:FindFirstChild("LJ_CLONE"); if o then o:Destroy() end; realSetTransparency(0) end)
local startBtn,afkBtn
startBtn=Instance.new("TextButton"); startBtn.Name="StartBtn"; startBtn.Size=UDim2.new(1,-12,0,46); startBtn.Position=UDim2.new(0,6,0,122); startBtn.BackgroundColor3=Color3.fromRGB(25,140,65); startBtn.Text="START"; startBtn.TextColor3=Color3.fromRGB(255,255,255); startBtn.Font=Enum.Font.GothamBold; startBtn.TextSize=16; startBtn.BorderSizePixel=0; startBtn.AutoButtonColor=false; startBtn.Parent=main
local sc1=Instance.new("UICorner"); sc1.CornerRadius=UDim.new(0,8); sc1.Parent=startBtn
startBtn.MouseButton1Click:Connect(function() Settings.Running=not Settings.Running; if Settings.Running then startMoney=money(); startTime=os.time();  end; startBtn.Text=Settings.Running and "STOP" or "START"; startBtn.BackgroundColor3=Settings.Running and Color3.fromRGB(180,35,35) or Color3.fromRGB(25,140,65); upd() end)
afkBtn=Instance.new("TextButton"); afkBtn.Size=UDim2.new(0.48,-8,0,42); afkBtn.Position=UDim2.new(0,6,0,176); afkBtn.BackgroundColor3=Color3.fromRGB(30,120,55); afkBtn.Text="ANTI-AFK: ON"; afkBtn.TextColor3=Color3.fromRGB(255,255,255); afkBtn.Font=Enum.Font.GothamBold; afkBtn.TextSize=14; afkBtn.BorderSizePixel=0; afkBtn.AutoButtonColor=false; afkBtn.Parent=main
local sc2=Instance.new("UICorner"); sc2.CornerRadius=UDim.new(0,8); sc2.Parent=afkBtn
afkBtn.MouseButton1Click:Connect(function() Settings.AntiAFK=not Settings.AntiAFK; afkBtn.Text="ANTI-AFK: "..(Settings.AntiAFK and "ON" or "OFF"); afkBtn.BackgroundColor3=Settings.AntiAFK and Color3.fromRGB(30,120,55) or Color3.fromRGB(70,70,80) end)
local closeBtn=Instance.new("TextButton"); closeBtn.Size=UDim2.new(0.48,-8,0,42); closeBtn.Position=UDim2.new(0.52,2,0,176); closeBtn.BackgroundColor3=Color3.fromRGB(140,35,35); closeBtn.Text="CLOSE"; closeBtn.TextColor3=Color3.fromRGB(255,255,255); closeBtn.Font=Enum.Font.GothamBold; closeBtn.TextSize=14; closeBtn.BorderSizePixel=0; closeBtn.AutoButtonColor=false; closeBtn.Parent=main
local sc3=Instance.new("UICorner"); sc3.CornerRadius=UDim.new(0,8); sc3.Parent=closeBtn
closeBtn.MouseButton1Click:Connect(function() Settings.Running=false; _G.LJ_FARM_TOKEN+=1; gui:Destroy() end)
local dragging=false; local ds=nil; local fs=nil
local function isDrag(i) return i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch end
bar.InputBegan:Connect(function(i) if isDrag(i) then dragging=true; ds=Vector2.new(i.Position.X,i.Position.Y); fs=main.Position; i.Changed:Connect(function() if i.UserInputState==Enum.UserInputState.End then dragging=false end end) end end)
bar.InputChanged:Connect(function(i) if dragging and ds and fs and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then local d=Vector2.new(i.Position.X,i.Position.Y)-ds; main.Position=UDim2.new(fs.X.Scale,fs.X.Offset+d.X,fs.Y.Scale,fs.Y.Offset+d.Y) end end)
UIS.InputBegan:Connect(function(i,gp) if gp then return end; if i.KeyCode==Enum.KeyCode.X then startBtn.MouseButton1Click:Fire() end; if i.KeyCode==Enum.KeyCode.RightShift then main.Visible=not main.Visible end end)
LP.Idled:Connect(function()
  if not Settings.AntiAFK or not alive() then return end
  pcall(function() local vu=game:GetService("VirtualUser"); vu:CaptureExcessMouseSensitivity(-1); vu:Button2Down(Vector2.new(0,0),workspace.CurrentCamera.CFrame); task.wait(1); vu:Button2Up(Vector2.new(0,0),workspace.CurrentCamera.CFrame) end)
end)
task.spawn(function()
  while alive() and gui.Parent do
    if Settings.AntiAFK and Settings.Running then pcall(function() local h=hum(); if h and h.Health>0 then h.Jump=true end end) end
    if Settings.Running then upd() end
    task.wait(5)
  end
end)
-- TESTS
local function runTests()
  local res={}
  local function T(name,cond,extra) table.insert(res,{ok=cond==true}); print((cond and "[PASS] " or "[FAIL] ")..name..(extra and " | "..tostring(extra) or "")) end
  T("LocalPlayer exists",LP~=nil,LP and LP.Name)
  T("Character+HRP exists",hrp()~=nil)
  T("leaderstats Money/Level",LP:FindFirstChild("leaderstats")~=nil and LP.leaderstats:FindFirstChild("Money")~=nil,money().." Lv"..(LP.leaderstats and LP.leaderstats.Level and LP.leaderstats.Level.Value))
  T("WorkSkills.LumberJack XP",LP:FindFirstChild("WorkSkills")~=nil and LP.WorkSkills:FindFirstChild("LumberJack")~=nil,ljxp())
  T("LumberJack remote exists",RS.WorkEvents~=nil and RS.WorkEvents:FindFirstChild("LumberJack")~=nil)
  T("PlayerSelectWorkEvent exists",RS.GeneralEvents~=nil and RS.GeneralEvents:FindFirstChild("PlayerSelectWorkEvent")~=nil)
  local lw=workspace:FindFirstChild("LumberjackWork")
  T("LumberjackWork exists",lw~=nil)
  T("Manager NPC prompt",lw~=nil and lw.NPCs~=nil and lw.NPCs:FindFirstChild("ManagerLumb")~=nil)
  T("WoodReceiver NPC prompt",lw~=nil and lw.NPCs~=nil and lw.NPCs:FindFirstChild("WoodReceiver")~=nil)
  T("Sell zone checkpoint",lw~=nil and lw.CheckPoints~=nil and lw.CheckPoints:FindFirstChild("SellTreeLumber")~=nil)
  T("Trees folder",lw~=nil and lw.Trees~=nil and #lw.Trees:GetChildren()>0,lw and lw.Trees and #lw.Trees:GetChildren())
  T("fireproximityprompt available",fireproximityprompt~=nil)
  T("VirtualUser available (Anti-AFK)",pcall(function() return game:GetService("VirtualUser") end))
  T("GUI created (mobile)",gui.Parent~=nil,"292x232, 42-46px touch buttons")
  T("Level>=2 for Lumberjack",LP.leaderstats and LP.leaderstats.Level and LP.leaderstats.Level.Value>=2,"Lv"..(LP.leaderstats and LP.leaderstats.Level and LP.leaderstats.Level.Value))
  local passed=0; for _,r in ipairs(res) do if r.ok then passed+=1 end end
  print("[LJFarm] Tests: "..passed.."/"..#res.." passed")
end
-- flow helpers
local function findAxe()
  local b=LP.Backpack and LP.Backpack:FindFirstChild("Axe1")
  local c=LP.Character and LP.Character:FindFirstChild("Axe1")
  return c or b
end
local function ensureWork()
  if findAxe() then return true end
  stage="LJ: start work (manager)"; upd()
  pcall(function() local sf=LP.PlayerGui.AllFrames:FindFirstChild("SellectWork"); if sf then sf.Visible=true; local b=sf.Sellected.Scrolling.ScrollingFrame.Lumberjack.Button; if b then firesignal(b.MouseButton1Click) end end end)
  waitS(1)
  tp(Vector3.new(-1165,50,-9930)); waitS(3)
  local mgr=workspace.LumberjackWork:WaitForChild("NPCs",15).ManagerLumb:WaitForChild("HumanoidRootPart",15)
  tpHold(mgr.Position,mgr.Position,3)
  local pp=mgr:FindFirstChildOfClass("ProximityPrompt"); if pp then fireproximityprompt(pp,1) end
  waitS(2)
  local AF=LP.PlayerGui.AllFrames; local f=AF:FindFirstChild("LamberJackWorkFrame")
  if f then
    local function btnAt(path) local o=f; for p in path:gmatch("[^.]+") do o=o and o:FindFirstChild(p) end; return o end
    local tb=btnAt("SellectWork.FramesInfos.LumberJack.Buttons.SellectButton.Button")
    if tb then firesignal(tb.MouseButton1Click) end
    waitS(1.5)
    local sb=btnAt("SellectAxe.FramesInfos.Axe1.Buttons.SellectButton.Button")
    if sb then firesignal(sb.MouseButton1Click) end
    waitS(2)
  end
  return findAxe()~=nil
end
local function myTree()
  return workspace.LumberjackWork.PlayerTrees:FindFirstChild("Tree"..LP.Name)
end
local function bestTree(from)
  local best,bestSize=nil,-1
  for _,t in ipairs(workspace.LumberjackWork.Trees:GetChildren()) do
    local stob=t:FindFirstChild("Stob"); local att=stob and stob:FindFirstChild("Attachment1")
    local sz=t:FindFirstChild("SizedTree"); local size=sz and sz.Value or 1
    if att and size>bestSize then bestSize=size; best={att=att,pos=att.WorldPosition,size=size} end
  end
  return best,bestSize
end
local function cycle()
  if not ensureWork() then stage="LJ: no axe (start failed)"; upd(); return false end
  local axe=findAxe(); local h=hum()
  if axe and axe.Parent==LP.Backpack and h then pcall(function() h:EquipTool(axe) end); waitS(0.8) end
  axe=findAxe()
  local bt,bsize=bestTree(hrp().Position)
  if not bt then stage="LJ: no trees loaded"; upd(); return false end
  local preTree=myTree()
  local felled=false
  if preTree and preTree.Stob and preTree.Stob.Position.Y>-100 then felled=true end
  if not felled then
    stage="LJ: chop tree size "..string.format("%.2f",bsize); cloneTarget=bt.pos; upd()
    tpHold(bt.pos,bt.pos,1); setAnchored(true)
    local pp=bt.att:FindFirstChildOfClass("ProximityPrompt")
    local t0=os.clock()
    while os.clock()-t0<18 and alive() and Settings.Running do
      pcall(function() if axe then axe:Activate() end end)
      if pp then fireproximityprompt(pp,1) end
      waitS(0.35)
      local mt=myTree()
      if mt and mt.Stob and mt.Stob.Position.Y>-100 then felled=true; break end
      tp(bt.pos,bt.pos); setAnchored(true)
    end
  end
  if not felled then stage="LJ: chop timeout"; upd(); return false end
  local tree=myTree(); local moneyBefore=money()
  stage="LJ: transport to zone"; cloneTarget=zonePosForClone or cloneTarget; upd()
  for _,d in ipairs(tree:GetDescendants()) do if d:IsA("BasePart") then d.Anchored=true end end
  local zone=workspace.LumberjackWork.CheckPoints.SellTreeLumber:FindFirstChildWhichIsA("BasePart",true); zonePosForClone=zone.Position
  local piv=tree:GetPivot()
  tree:PivotTo(piv+Vector3.new(zone.Position.X-piv.Position.X,0,zone.Position.Z-piv.Position.Z))
  waitS(0.35)
  for _,d in ipairs(tree:GetDescendants()) do if d:IsA("BasePart") then d.Anchored=false; pcall(function() d.AssemblyLinearVelocity=Vector3.zero end) end end
  waitS(0.5)
  stage="LJ: selling"; cloneTarget=wrPosForClone or cloneTarget; upd()
  tp(zone.Position)
  local wr=workspace.LumberjackWork.NPCs.WoodReceiver.HumanoidRootPart; wrPosForClone=wr.Position
  tpHold(wr.Position,wr.Position,1); setAnchored(true)
  local spp=wr:FindFirstChildOfClass("ProximityPrompt")
  local t1=os.clock()
  while os.clock()-t1<12 and alive() and Settings.Running do
    if money()>moneyBefore then break end
    if spp then fireproximityprompt(spp,1) end
    waitS(0.8)
  end
  if money()>moneyBefore then
    paidCycles+=1
    print("[LJFarm] SOLD +$"..(money()-moneyBefore).." size="..string.format("%.2f",bsize).." money=$"..money().." xp="..ljxp())
    upd(); return true
  end
  stage="LJ: sell timeout"; upd(); print("[LJFarm] Sell timeout (tree may have fallen)"); return false
end
local function deathWatchdog()
  if hrp() then return end
  pcall(function()
    local dg=LP.PlayerGui:FindFirstChild("DeathGUI")
    local b=dg and dg.DeathSellectFrame.Frames.Buttons.ToHospital.Button
    if b then firesignal(b.MouseButton1Click) end
  end)
end
task.spawn(function()
  runTests()
  startMoney=money(); startTime=os.time()
  while alive() and gui.Parent do
    if Settings.Running then
      if not hrp() then deathWatchdog(); task.wait(2)
      else local ok,err=pcall(cycle); if not ok then print("[LJFarm] cycle err: "..tostring(err)); task.wait(1) end end
    else task.wait(0.4) end
  end
  print("[LJFarm] loop exited")
end)
print("[LJFarm] Lumberjack farm loaded. Press START. $/tree ~1725-2100 x size (best tree auto-picked).")
