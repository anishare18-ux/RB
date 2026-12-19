--[[ Northline RP | AutoFarm Factory Loader v9 (box-aware)
 HasBox = Accessory "Box3" on character (appears after Load).
 Load phase: TP CP Start, repeat fireproximityprompt(Load,1) until Box3 appears (timeout -> restart cycle).
 Carry: only with Box3. If Box3 lost mid-carry -> back to Load phase.
 Sale phase: fire End, then WAIT polling money/box: re-fire End every 2s until money increases (sold). Timeout -> restart cycle.
 X=on/off RightShift=hide ]]
local Players=game:GetService("Players")
local LP=Players.LocalPlayer
local UIS=game:GetService("UserInputService")
local RSWork=game:GetService("ReplicatedStorage"):WaitForChild("WorkEvents"):WaitForChild("Factory")
_G.NL_FARM_TOKEN=(_G.NL_FARM_TOKEN or 0)+1
local TOKEN=_G.NL_FARM_TOKEN
local Settings={Enabled=false}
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
-- kill old farm GUIs everywhere
pcall(function()
  local roots={LP.PlayerGui}; if gethui then table.insert(roots,gethui()) end
  for _,r in ipairs(roots) do if r then for _,d in ipairs(r:GetDescendants()) do if d.Name=="NorthlineFarmGui" and d:IsA("ScreenGui") then d:Destroy() end end end end
end)
local host=LP:WaitForChild("PlayerGui"); pcall(function() if gethui then host=gethui() end end)
local gui=Instance.new("ScreenGui"); gui.Name="NorthlineFarmGui"; gui.ResetOnSpawn=false; gui.Parent=host
local main=Instance.new("Frame"); main.Size=UDim2.new(0,300,0,180); main.Position=UDim2.new(1,-316,0.5,-90); main.BackgroundColor3=Color3.fromRGB(14,18,16); main.BorderSizePixel=0; main.Active=true; main.Parent=gui
local mc=Instance.new("UICorner"); mc.CornerRadius=UDim.new(0,8); mc.Parent=main
local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,34); bar.BackgroundColor3=Color3.fromRGB(20,130,60); bar.BorderSizePixel=0; bar.Parent=main
local bc=Instance.new("UICorner"); bc.CornerRadius=UDim.new(0,8); bc.Parent=bar
local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,-10,1,0); title.Position=UDim2.new(0,10,0,0); title.BackgroundTransparency=1; title.Text="AUTO FARM v10 | AnyBox"; title.TextColor3=Color3.fromRGB(255,255,255); title.Font=Enum.Font.GothamBold; title.TextSize=14; title.TextXAlignment=Enum.TextXAlignment.Left; title.Parent=bar
local status=Instance.new("TextLabel"); status.Size=UDim2.new(1,-12,0,52); status.Position=UDim2.new(0,6,0,38); status.BackgroundTransparency=1; status.TextWrapped=true; status.Text="Idle"; status.TextColor3=Color3.fromRGB(255,210,80); status.Font=Enum.Font.GothamBold; status.TextSize=12; status.TextXAlignment=Enum.TextXAlignment.Left; status.Parent=main
local function mkBtn(text,y,col,cb) local b=Instance.new("TextButton"); b.Size=UDim2.new(1,-12,0,32); b.Position=UDim2.new(0,6,0,y); b.BackgroundColor3=col; b.Text=text; b.TextColor3=Color3.fromRGB(255,255,255); b.Font=Enum.Font.GothamBold; b.TextSize=13; b.BorderSizePixel=0; b.AutoButtonColor=false; b.Parent=main; local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,6); c.Parent=b; b.MouseButton1Click:Connect(cb); return b end
local toggleBtn
local function upd() status.Text=stage.." | Box:"..(hasBox() and "YES" or "no").." | Money: $"..money().." | Earned: $"..(money()-startMoney).." | Paid: "..paid.."/"..cycles end
local function setStage(s) stage=s; upd() end
local function setEnabled(on) Settings.Enabled=on; toggleBtn.Text=on and "STOP FARM (X)" or "START FARM (X)"; toggleBtn.BackgroundColor3=on and Color3.fromRGB(170,30,30) or Color3.fromRGB(25,140,65); upd() end
toggleBtn=mkBtn("START FARM (X)",96,Color3.fromRGB(25,140,65),function() setEnabled(not Settings.Enabled) end)
mkBtn("CLOSE / END JOB",132,Color3.fromRGB(70,70,80),function() Settings.Enabled=false; _G.NL_FARM_TOKEN+=1; pcall(function() RSWork:FireServer("EndWork","Loader") end); gui:Destroy() end)
local dragging=false; local ds=nil; local fs=nil
bar.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=true; ds=Vector2.new(i.Position.X,i.Position.Y); fs=main.Position; i.Changed:Connect(function() if i.UserInputState==Enum.UserInputState.End then dragging=false end end) end end)
bar.InputChanged:Connect(function(i) if dragging and i.UserInputType==Enum.UserInputType.MouseMovement and ds and fs then local d=Vector2.new(i.Position.X,i.Position.Y)-ds; main.Position=UDim2.new(fs.X.Scale,fs.X.Offset+d.X,fs.Y.Scale,fs.Y.Offset+d.Y) end end)
UIS.InputBegan:Connect(function(i,gp) if gp then return end; if i.KeyCode==Enum.KeyCode.X then setEnabled(not Settings.Enabled) end; if i.KeyCode==Enum.KeyCode.RightShift then main.Visible=not main.Visible end end)
task.spawn(function()
  local F=workspace:WaitForChild("Factory")
  local cpLoader=F:WaitForChild("CheckPointsHighlight"):WaitForChild("Loader")
  local wpLoader=F:WaitForChild("WorkingProximity"):WaitForChild("Loader")
  local cpStart=cpLoader:WaitForChild("Start"):FindFirstChildWhichIsA("BasePart",true)
  local cpEnd=cpLoader:WaitForChild("End"):FindFirstChildWhichIsA("BasePart",true)
  local prL=wpLoader:WaitForChild("Start"):FindFirstChildOfClass("ProximityPrompt")
  local prE=wpLoader:WaitForChild("End"):FindFirstChildOfClass("ProximityPrompt")
  print("[AUTOFARM v10] ready money=$"..money().." hasBox="..tostring(hasBox()))
  while gui.Parent and _G.NL_FARM_TOKEN==TOKEN do
    if Settings.Enabled then
      local ok,err=pcall(function()
        cycles+=1
        local cycleStartMoney=money()
        -- Stage 1: START WORK + GET BOX (wait until Box3 in hand)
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
          -- wait for box to appear, polling
          local t0=os.clock()
          while _G.NL_FARM_TOKEN==TOKEN and Settings.Enabled and os.clock()-t0<2 do
            if hasBox() then gotBox=true; break end
            task.wait(0.3)
          end
          if gotBox then break end
          print("[AUTOFARM v10] cycle #"..cycles.." no box yet, retrying Load...")
        end
        if not gotBox then
          print("[AUTOFARM v10] cycle #"..cycles.." FAILED to get box in 10s, restarting cycle")
          setStage("No box - restart")
          task.wait(1)
          return
        end
        print("[AUTOFARM v10] cycle #"..cycles.." BOX IN HAND ("..boxName().."), carrying...")
        setStage("Carrying box")
        -- Stage 2: CARRY to End (keep box check)
        task.wait(2)
        if not hasBox() then
          print("[AUTOFARM v10] cycle #"..cycles.." box lost during carry, restarting")
          setStage("Box lost - restart"); task.wait(1); return
        end
        tpTo(cpEnd); task.wait(0.8)
        -- Stage 3: SALE - wait until money increases, re-firing End
        setStage("Selling - waiting payment")
        local sold=false
        local saleDeadline=os.clock()+30
        local endFires=0
        while _G.NL_FARM_TOKEN==TOKEN and Settings.Enabled and os.clock()<saleDeadline do
          if money()>cycleStartMoney then sold=true; break end
          if prE then fireproximityprompt(prE,1); endFires+=1 end
          print("[AUTOFARM v10] cycle #"..cycles.." waiting sale... End fired x"..endFires.." money=$"..money().." box="..tostring(hasBox()))
          local t0=os.clock()
          while _G.NL_FARM_TOKEN==TOKEN and Settings.Enabled and os.clock()-t0<2 do
            if money()>cycleStartMoney then sold=true; break end
            task.wait(0.4)
          end
          if sold then break end
        end
        if sold then
          paid+=1
          print("[AUTOFARM v10] cycle #"..cycles.." SOLD +$"..(money()-cycleStartMoney).." money=$"..money().." earned=$"..(money()-startMoney).." paid="..paid)
        else
          print("[AUTOFARM v10] cycle #"..cycles.." NOT SOLD in 30s (money=$"..money().."), restarting cycle")
        end
        setStage("Farming")
        upd()
      end)
      if not ok then print("[AUTOFARM v10] cycle error: "..tostring(err)); task.wait(1) end
    else task.wait(0.3) end
  end
  print("[AUTOFARM v10] loop exited (token/gui)")
end)
setEnabled(true)
print("[AUTOFARM v10] Loaded STARTED money=$"..money().." hasBox="..tostring(hasBox()))
