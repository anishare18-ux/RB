--[[ Northline RP | AutoFarm Factory Loader v11 (box-aware + AntiAFK + Mobile GUI)
 Изменения v11:
  - Anti-AFK (Idled + резервный пинг каждые 50 сек)
  - GUI под телефон: крупные кнопки, drag пальцем, кнопка сворачивания, плавающая иконка
 X = вкл/выкл (ПК), RightShift = скрыть (ПК). На телефоне: кнопки в окне + иконка "FARM".
]]
local Players=game:GetService("Players")
local LP=Players.LocalPlayer
local UIS=game:GetService("UserInputService")
local VU=game:GetService("VirtualUser")
local RSWork=game:GetService("ReplicatedStorage"):WaitForChild("WorkEvents"):WaitForChild("Factory")

-- отключаем соединения от прошлого запуска
if _G.NL_FARM_CONNS then
  for _,c in ipairs(_G.NL_FARM_CONNS) do pcall(function() c:Disconnect() end) end
end
_G.NL_FARM_CONNS={}
local function keep(c) table.insert(_G.NL_FARM_CONNS,c); return c end

_G.NL_FARM_TOKEN=(_G.NL_FARM_TOKEN or 0)+1
local TOKEN=_G.NL_FARM_TOKEN
local Settings={Enabled=false}
local IS_TOUCH=UIS.TouchEnabled and not UIS.KeyboardEnabled

local function money() local ls=LP:FindFirstChild("leaderstats"); return ls and ls:FindFirstChild("Money") and ls.Money.Value or 0 end
local function hrp() local c=LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function hasBox()
  local c=LP.Character; if not c then return false end
  local function isBox(inst) return inst and inst.Name:match("^Box%d*$")~=nil end
  for _,d in ipairs(c:GetChildren()) do if isBox(d) then return true end end
  local bp=LP:FindFirstChild("Backpack"); if bp then for _,d in ipairs(bp:GetChildren()) do if isBox(d) then return true end end end
  return false
end
local function boxName() local c=LP.Character; if c then for _,d in ipairs(c:GetChildren()) do if d.Name:match("^Box%d*$") then return d.Name end end end; return "-" end
local function tpTo(part) local h=hrp(); if not h or not part then return false end; h.CFrame=CFrame.new(part.Position+Vector3.new(0,2,0)); pcall(function() h.AssemblyLinearVelocity=Vector3.zero end); return true end
local startMoney=money(); local cycles=0; local paid=0; local stage="Idle"

-- ===== ANTI-AFK =====
keep(LP.Idled:Connect(function()
  pcall(function()
    VU:CaptureController()
    VU:ClickButton2(Vector2.new(0,0))
  end)
end))
task.spawn(function()
  -- резервный пинг, если Idled не сработал
  while _G.NL_FARM_TOKEN==TOKEN do
    task.wait(50)
    if _G.NL_FARM_TOKEN~=TOKEN then break end
    pcall(function()
      VU:CaptureController()
      VU:Button2Down(Vector2.new(0,0),workspace.CurrentCamera.CFrame)
      task.wait(0.1)
      VU:Button2Up(Vector2.new(0,0),workspace.CurrentCamera.CFrame)
    end)
  end
end)

-- ===== убираем старые GUI =====
pcall(function()
  local roots={LP.PlayerGui}; if gethui then table.insert(roots,gethui()) end
  for _,r in ipairs(roots) do if r then for _,d in ipairs(r:GetDescendants()) do if d.Name=="NorthlineFarmGui" and d:IsA("ScreenGui") then d:Destroy() end end end end
end)
local host=LP:WaitForChild("PlayerGui"); pcall(function() if gethui then host=gethui() end end)
local gui=Instance.new("ScreenGui"); gui.Name="NorthlineFarmGui"; gui.ResetOnSpawn=false; gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; gui.Parent=host

-- ===== размеры (крупнее на телефоне) =====
local W=IS_TOUCH and 250 or 300
local BH=IS_TOUCH and 46 or 32
local TXT=IS_TOUCH and 14 or 13
local BARH=IS_TOUCH and 40 or 34
local STH=IS_TOUCH and 64 or 52
local GAP=6
local H=BARH+STH+GAP*2+(BH+GAP)*3

local main=Instance.new("Frame"); main.Size=UDim2.new(0,W,0,H)
main.Position=IS_TOUCH and UDim2.new(1,-W-10,0,60) or UDim2.new(1,-W-16,0.5,-H/2)
main.BackgroundColor3=Color3.fromRGB(14,18,16); main.BorderSizePixel=0; main.Active=true; main.Parent=gui
local mc=Instance.new("UICorner"); mc.CornerRadius=UDim.new(0,8); mc.Parent=main
local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,BARH); bar.BackgroundColor3=Color3.fromRGB(20,130,60); bar.BorderSizePixel=0; bar.Parent=main
local bc=Instance.new("UICorner"); bc.CornerRadius=UDim.new(0,8); bc.Parent=bar
local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,-10,1,0); title.Position=UDim2.new(0,10,0,0); title.BackgroundTransparency=1
title.Text="AUTO FARM v11 | AFK+Mobile"; title.TextColor3=Color3.fromRGB(255,255,255); title.Font=Enum.Font.GothamBold; title.TextSize=14; title.TextXAlignment=Enum.TextXAlignment.Left; title.Parent=bar
local status=Instance.new("TextLabel"); status.Size=UDim2.new(1,-12,0,STH); status.Position=UDim2.new(0,6,0,BARH+4); status.BackgroundTransparency=1
status.TextWrapped=true; status.Text="Idle"; status.TextColor3=Color3.fromRGB(255,210,80); status.Font=Enum.Font.GothamBold; status.TextSize=IS_TOUCH and 13 or 12
status.TextXAlignment=Enum.TextXAlignment.Left; status.TextYAlignment=Enum.TextYAlignment.Top; status.Parent=main

local function mkBtn(text,y,col,cb)
  local b=Instance.new("TextButton"); b.Size=UDim2.new(1,-12,0,BH); b.Position=UDim2.new(0,6,0,y)
  b.BackgroundColor3=col; b.Text=text; b.TextColor3=Color3.fromRGB(255,255,255); b.Font=Enum.Font.GothamBold; b.TextSize=TXT
  b.BorderSizePixel=0; b.AutoButtonColor=true; b.Parent=main
  local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,6); c.Parent=b
  b.Activated:Connect(cb)  -- Activated работает и для мыши, и для касания
  return b
end

-- плавающая иконка (когда окно свёрнуто)
local icon=Instance.new("TextButton"); icon.Size=UDim2.new(0,IS_TOUCH and 56 or 44,0,IS_TOUCH and 56 or 44)
icon.Position=UDim2.new(1,-(IS_TOUCH and 70 or 60),0,IS_TOUCH and 60 or 100)
icon.BackgroundColor3=Color3.fromRGB(20,130,60); icon.Text="FARM"; icon.TextColor3=Color3.fromRGB(255,255,255)
icon.Font=Enum.Font.GothamBold; icon.TextSize=12; icon.BorderSizePixel=0; icon.AutoButtonColor=false; icon.Visible=false; icon.Parent=gui
local ic=Instance.new("UICorner"); ic.CornerRadius=UDim.new(1,0); ic.Parent=icon

local toggleBtn
local function upd() status.Text=stage.." | Box:"..(hasBox() and "YES" or "no").." | Money: $"..money().." | Earned: $"..(money()-startMoney).." | Paid: "..paid.."/"..cycles end
local function setStage(s) stage=s; upd() end
local function setEnabled(on)
  Settings.Enabled=on
  toggleBtn.Text=on and "STOP FARM (X)" or "START FARM (X)"
  toggleBtn.BackgroundColor3=on and Color3.fromRGB(170,30,30) or Color3.fromRGB(25,140,65)
  icon.BackgroundColor3=on and Color3.fromRGB(25,140,65) or Color3.fromRGB(110,110,120)
  upd()
end
local function setMinimized(m) main.Visible=not m; icon.Visible=m end

toggleBtn=mkBtn("START FARM (X)",BARH+STH+GAP,Color3.fromRGB(25,140,65),function() setEnabled(not Settings.Enabled) end)
mkBtn("СВЕРНУТЬ",BARH+STH+GAP+(BH+GAP),Color3.fromRGB(50,70,110),function() setMinimized(true) end)
mkBtn("CLOSE / END JOB",BARH+STH+GAP+(BH+GAP)*2,Color3.fromRGB(70,70,80),function()
  Settings.Enabled=false; _G.NL_FARM_TOKEN+=1
  pcall(function() RSWork:FireServer("EndWork","Loader") end)
  for _,c in ipairs(_G.NL_FARM_CONNS) do pcall(function() c:Disconnect() end) end
  gui:Destroy()
end)

-- ===== перетаскивание (мышь + палец) =====
local function makeDraggable(handle,target,onTap)
  local dragging=false; local startPos=nil; local startFrame=nil; local moved=false
  keep(handle.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
      dragging=true; moved=false
      startPos=Vector2.new(i.Position.X,i.Position.Y); startFrame=target.Position
      local ch; ch=i.Changed:Connect(function()
        if i.UserInputState==Enum.UserInputState.End then
          dragging=false; ch:Disconnect()
          if not moved and onTap then onTap() end
        end
      end)
    end
  end))
  keep(UIS.InputChanged:Connect(function(i)
    if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then
      local d=Vector2.new(i.Position.X,i.Position.Y)-startPos
      if d.Magnitude>6 then moved=true end
      if moved then
        target.Position=UDim2.new(startFrame.X.Scale,startFrame.X.Offset+d.X,startFrame.Y.Scale,startFrame.Y.Offset+d.Y)
      end
    end
  end))
end
makeDraggable(bar,main)
makeDraggable(icon,icon,function() setMinimized(false) end)

keep(UIS.InputBegan:Connect(function(i,gp)
  if gp then return end
  if i.KeyCode==Enum.KeyCode.X then setEnabled(not Settings.Enabled) end
  if i.KeyCode==Enum.KeyCode.RightShift then setMinimized(main.Visible) end
end))

-- ===== основной цикл фарма (логика без изменений) =====
task.spawn(function()
  local F=workspace:WaitForChild("Factory")
  local cpLoader=F:WaitForChild("CheckPointsHighlight"):WaitForChild("Loader")
  local wpLoader=F:WaitForChild("WorkingProximity"):WaitForChild("Loader")
  local cpStart=cpLoader:WaitForChild("Start"):FindFirstChildWhichIsA("BasePart",true)
  local cpEnd=cpLoader:WaitForChild("End"):FindFirstChildWhichIsA("BasePart",true)
  local prL=wpLoader:WaitForChild("Start"):FindFirstChildOfClass("ProximityPrompt")
  local prE=wpLoader:WaitForChild("End"):FindFirstChildOfClass("ProximityPrompt")
  print("[AUTOFARM v11] ready money=$"..money().." hasBox="..tostring(hasBox()))
  while gui.Parent and _G.NL_FARM_TOKEN==TOKEN do
    if Settings.Enabled then
      local ok,err=pcall(function()
        cycles+=1
        local cycleStartMoney=money()
        -- Stage 1: START WORK + GET BOX
        setStage("Starting+waiting box")
        pcall(function() RSWork:FireServer("StartWork","Loader") end)
        task.wait(0.9)
        local gotBox=false
        local loadDeadline=os.clock()+10
        while _G.NL_FARM_TOKEN==TOKEN and Settings.Enabled and os.clock()<loadDeadline do
          if hasBox() then gotBox=true; break end
          tpTo(cpStart); task.wait(0.8)
          if hasBox() then gotBox=true; break end
          if prL then fireproximityprompt(prL,1) end
          local t0=os.clock()
          while _G.NL_FARM_TOKEN==TOKEN and Settings.Enabled and os.clock()-t0<2 do
            if hasBox() then gotBox=true; break end
            task.wait(0.3)
          end
          if gotBox then break end
          print("[AUTOFARM v11] cycle #"..cycles.." no box yet, retrying Load...")
        end
        if not gotBox then
          print("[AUTOFARM v11] cycle #"..cycles.." FAILED to get box in 10s, restarting cycle")
          setStage("No box - restart")
          task.wait(1)
          return
        end
        print("[AUTOFARM v11] cycle #"..cycles.." BOX IN HAND ("..boxName().."), carrying...")
        setStage("Carrying box")
        -- Stage 2: CARRY
        task.wait(2)
        if not hasBox() then
          print("[AUTOFARM v11] cycle #"..cycles.." box lost during carry, restarting")
          setStage("Box lost - restart"); task.wait(1); return
        end
        tpTo(cpEnd); task.wait(0.8)
        -- Stage 3: SALE
        setStage("Selling - waiting payment")
        local sold=false
        local saleDeadline=os.clock()+30
        local endFires=0
        while _G.NL_FARM_TOKEN==TOKEN and Settings.Enabled and os.clock()<saleDeadline do
          if money()>cycleStartMoney then sold=true; break end
          if prE then fireproximityprompt(prE,1); endFires+=1 end
          print("[AUTOFARM v11] cycle #"..cycles.." waiting sale... End fired x"..endFires.." money=$"..money().." box="..tostring(hasBox()))
          local t0=os.clock()
          while _G.NL_FARM_TOKEN==TOKEN and Settings.Enabled and os.clock()-t0<2 do
            if money()>cycleStartMoney then sold=true; break end
            task.wait(0.4)
          end
          if sold then break end
        end
        if sold then
          paid+=1
          print("[AUTOFARM v11] cycle #"..cycles.." SOLD +$"..(money()-cycleStartMoney).." money=$"..money().." earned=$"..(money()-startMoney).." paid="..paid)
        else
          print("[AUTOFARM v11] cycle #"..cycles.." NOT SOLD in 30s (money=$"..money().."), restarting cycle")
        end
        setStage("Farming")
        upd()
      end)
      if not ok then print("[AUTOFARM v11] cycle error: "..tostring(err)); task.wait(1) end
    else task.wait(0.3) end
  end
  print("[AUTOFARM v11] loop exited (token/gui)")
end)
setEnabled(true)
print("[AUTOFARM v11] Loaded STARTED money=$"..money().." hasBox="..tostring(hasBox()).." touch="..tostring(IS_TOUCH))
