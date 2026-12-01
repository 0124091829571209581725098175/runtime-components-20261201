local component = { PhowgRevision = 3 }
function component.new(context)
	local data = context.data
	local phowg = context.phowg
	local run_service = context.run_service
	local local_player = context.local_player
	local player_spawned = context.player_spawned
	local connections = context.connections
	local library = context.library
	local players = context.players
	local workspace_ = context.workspace
	local players_data = context.players_data
	local callbacks = context.callbacks
	local intelligence = context.intelligence
	local options = context.options
	local toggles = context.toggles
	local host_ = {}
	local function connect_shared(signal, callback, owner, label, priority, channel, signal_owner)
		local frame = owner == run_service
		local ancestors = {}
		local ancestor = owner
		while ancestor and typeof(ancestor) == "Instance" do
			ancestors[ancestor] = true
			ancestor = ancestor.Parent
		end
		local subscription = {
			Connected = true,
			Running = false,
			Callback = callback,
			Owner = owner,
			Ancestors = ancestors,
			Label = label or "event",
			Priority = priority or 0,
			Threads = {},
			Frame = frame,
			ErrorAt = 0,
		}
		function subscription:Disconnect()
			if not self.Connected then
				return
			end
			self.Connected = false
			if self.PlayerData then
				self.PlayerData.Watchers[self] = nil
				self.PlayerData = nil
			end
			local record = self.Record
			if record then
				local index = table.find(record.List, self)
				if index then
					table.remove(record.List, index)
				end
				record.Dirty = true
				if #record.List == 0 then
					record.Connection:Disconnect()
					data.SharedSignals[signal] = nil
					local channels = data.SharedSignalChannels and data.SharedSignalChannels[record.SignalOwner]
					if channels and record.Channel and channels[record.Channel] == signal then
						channels[record.Channel] = nil
					end
					data.SharedSignalCounts.Signals -= 1
				end
				data.SharedSignalCounts.Handlers -= 1
			end
			if self.Frame and self.Running then
				self.Running = false
				data.SharedSignalCounts.Workers -= 1
			end
			for thread in pairs(self.Threads) do
				if thread ~= coroutine.running() then
					pcall(task.cancel, thread)
				end
				if not self.Frame then
					data.SharedSignalCounts.Workers -= 1
				end
			end
			table.clear(self.Threads)
			self.Callback = nil
			self.Owner = nil
			self.Ancestors = nil
			self.Record = nil
			if self.IdleWorker then
				pcall(task.cancel, self.IdleWorker)
				self.IdleWorker = nil
			end
		end
		if data.SharedSignalsClosed or phowg:scope_retired(owner) then
			subscription:Disconnect()
			return subscription
		end
		signal_owner = signal_owner or owner
		if signal == player_spawned.Event and channel then
			channel = "event/Player_Spawned"
		end
		if channel and signal_owner then
			data.SharedSignalChannels = data.SharedSignalChannels or setmetatable({}, { __mode = "k" })
			local channels = data.SharedSignalChannels[signal_owner]
			if not channels then
				channels = setmetatable({}, { __mode = "v" })
				data.SharedSignalChannels[signal_owner] = channels
			end
			signal = channels[channel] or signal
			channels[channel] = signal
		end
		local record = data.SharedSignals[signal]
		if not record then
			record = { List = {}, Snapshot = {}, Channel = channel, SignalOwner = signal_owner }
			data.SharedSignals[signal] = record
			data.SharedSignalCounts.Signals += 1
			record.Connection = signal:Connect(function(...)
				local args = table.pack(...)
				if frame and signal == run_service.Heartbeat and data.Performance.Enabled then
					local performance = data.Performance
					local delta = args[1] or 0
					performance.Frames += 1
					performance.Seconds += delta
					performance.MaxFrame = math.max(performance.MaxFrame, delta)
					performance.FrameTimes = performance.FrameTimes or {}
					performance.FrameIndex = (performance.FrameIndex or 0) % 600 + 1
					performance.FrameTimes[performance.FrameIndex] = delta * 1000
					if delta > 1 / 30 then
						performance.Spikes += 1
					end
				end
				if record.Dirty then
					record.Snapshot = table.clone(record.List)
					record.Dirty = nil
				end
				for _, entry in ipairs(record.Snapshot) do
					if entry.Connected then
						if not entry.Frame and phowg:scope_retired(entry.Owner) then
							entry:Disconnect()
						elseif entry.Frame then
							if not entry.Running then
								entry.Running = true
								data.SharedSignalCounts.Workers += 1
								local work_at = data.Performance.Enabled and os.clock()
								task.spawn(entry.Worker, args)
								if work_at then
									phowg:record_performance(entry.Label .. "/initial execution", os.clock() - work_at)
								end
							end
						else
							local thread = entry.IdleWorker
								or coroutine.create(function(args)
									while entry.Connected do
										local started = data.Performance.Enabled and os.clock()
										local ok, err = pcall(entry.Callback, table.unpack(args, 1, args.n))
										if started then
											phowg:record_performance(entry.Label, os.clock() - started)
										end
										if entry.Threads[coroutine.running()] then
											entry.Threads[coroutine.running()] = nil
											data.SharedSignalCounts.Workers -= 1
										end
										if
											not ok
											and not data.SharedSignalsClosed
											and tick() - (entry.ErrorAt or 0) > 5
										then
											entry.ErrorAt = tick()
											warn("[Phowg] " .. entry.Label .. ": " .. tostring(err))
										end
										if not entry.Connected then
											return
										end
										entry.IdleWorker = coroutine.running()
										args = coroutine.yield()
									end
								end)
							entry.IdleWorker = nil
							local scope = entry.Owner
							if
								typeof(scope) == "Instance"
								and scope:IsA("Player")
								and (
									signal == scope.CharacterAdded
									or scope == local_player and signal == player_spawned.Event
								)
							then
								scope = args[1]
							end
							entry.Threads[thread] = scope or true
							data.SharedSignalCounts.Workers += 1
							local work_at = data.Performance.Enabled and os.clock()
							task.spawn(thread, args)
							if work_at then
								phowg:record_performance(entry.Label .. "/initial execution", os.clock() - work_at)
							end
						end
					end
				end
			end)
		end
		subscription.Record = record
		if frame then
			subscription.Worker = coroutine.create(function(args)
				while subscription.Connected do
					local started = data.Performance.Enabled and os.clock()
					local ok, err = pcall(subscription.Callback, table.unpack(args, 1, args.n))
					if started then
						phowg:record_performance(subscription.Label, os.clock() - started)
					end
					if subscription.Running then
						subscription.Running = false
						data.SharedSignalCounts.Workers -= 1
					end
					if not ok and not data.SharedSignalsClosed and tick() - (subscription.ErrorAt or 0) > 5 then
						subscription.ErrorAt = tick()
						warn("[Phowg] " .. subscription.Label .. ": " .. tostring(err))
					end
					if not subscription.Connected then
						break
					end
					args = coroutine.yield()
				end
			end)
			subscription.Threads[subscription.Worker] = owner
		end
		subscription.PlayerData = phowg:player_watch_data(signal_owner or owner)
		if subscription.PlayerData then
			subscription.PlayerData.Watchers[subscription] = true
		end
		local index = #record.List + 1
		for i, entry in ipairs(record.List) do
			if subscription.Priority < entry.Priority then
				index = i
				break
			end
		end
		table.insert(record.List, index, subscription)
		data.SharedSignalCounts.Handlers += 1
		record.Dirty = true
		return subscription
	end
	function host_.stomped(Player)
		if type(Player) == "table" and Player.ZombieModel then
			return false
		end
		local character = Player and Player.Character
		local effects = character and phowg:body_effects(character)
		local stomped = effects and effects:FindFirstChild("SDeath")
		local alternate = effects and effects:FindFirstChild("SDead")
		return stomped and stomped.Value == true or alternate and alternate.Value == true or false
	end
	function host_.dead(Player)
		local character = Player and Player.Character
		if not character then
			return true
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return true
		end
		return host_.stomped(Player)
	end
	function host_.knocked(Player)
		if type(Player) == "table" and Player.ZombieModel then
			return false
		end
		local character = Player and Player.Character
		local BodyEffects = character and phowg:body_effects(character)
		if not BodyEffects or host_.stomped(Player) then
			return false
		end
		local dead = BodyEffects:FindFirstChild("Dead")
		local knocked = BodyEffects:FindFirstChild("K.O") or BodyEffects:FindFirstChild("KO")
		return (dead and dead.Value == true) or (knocked and knocked.Value == true) or false
	end

	function host_.character(player)
		return player and player.Character or nil
	end
	function host_.has_character(player)
		local character = host_.character(player)
		return character ~= nil and character.Parent ~= nil
	end
	function host_.alive(player)
		return host_.has_character(player) and not host_.dead(player) and not host_.knocked(player)
	end
	function host_.remove_connection(name)
		local connection = connections[name]
		connections[name] = nil
		if connection then
			connection:Disconnect()
		end
	end
	function host_.create_connection(name, connection)
		if connections[name] == connection then
			return connection
		end
		host_.remove_connection(name)
		connections[name] = connection
		if library.GiveSignal then
			library:GiveSignal(connection)
		end
		return connection
	end
	host_.connect = connect_shared
	local create_connection = host_.create_connection
	function host_:record_performance(name, elapsed)
		if not data.Performance.Enabled then
			return
		end
		local samples = data.Performance.Samples
		local sample = samples[name]
		if not sample then
			sample = { Count = 0, Total = 0, Max = 0 }
			samples[name] = sample
		end
		sample.Count += 1
		sample.Total += elapsed
		sample.Max = math.max(sample.Max, elapsed)
	end

	function host_:scope_contains(scope, owner)
		if not scope or not owner then
			return false
		end
		if scope == owner then
			return true
		end
		if typeof(owner) == "Instance" and typeof(scope) == "Instance" then
			return owner:IsDescendantOf(scope)
		end
		local ok, inside = pcall(function()
			return owner:IsDescendantOf(scope)
		end)
		return ok and inside == true
	end

	function host_:scope_retired(owner)
		while owner do
			if data.RetiredScopes[owner] then
				return true
			end
			if typeof(owner) == "Instance" then
				owner = owner.Parent
			else
				local ok, parent = pcall(function()
					return owner.Parent
				end)
				if not ok then
					break
				end
				owner = parent
			end
		end
		return false
	end

	function host_:player_property_signal(object, property)
		local signals = players_data.PropertySignals[object]
		if not signals then
			signals = {}
			players_data.PropertySignals[object] = signals
		end
		local signal = signals[property]
		if not signal then
			signal = object:GetPropertyChangedSignal(property)
			signals[property] = signal
		end
		return signal
	end

	function host_:player_attribute_signal(object, attribute)
		local signals = players_data.PropertySignals[object]
		if not signals then
			signals = {}
			players_data.PropertySignals[object] = signals
		end
		local key = "attribute/" .. attribute
		if not signals[key] then
			signals[key] = object:GetAttributeChangedSignal(attribute)
		end
		return signals[key]
	end

	function host_:player_watch_data(owner)
		local object = owner
		while typeof(object) == "Instance" do
			local player = object:IsA("Player") and object
				or object:IsA("Model") and players:GetPlayerFromCharacter(object)
			if player then
				local record = players_data[player]
				if not record then
					record = { Watchers = {} }
					players_data[player] = record
				end
				record.Watchers = record.Watchers or {}
				return record
			end
			object = object.Parent
		end
		return nil
	end

	function host_:watch_player_property(object, property, callback)
		return connect_shared(
			phowg:player_property_signal(object, property),
			callback,
			object,
			"player data/" .. property,
			0,
			"property/" .. property,
			object
		)
	end

	function host_:watch_player_attribute(object, attribute, callback)
		return connect_shared(
			phowg:player_attribute_signal(object, attribute),
			callback,
			object,
			"player data/" .. attribute,
			0,
			"attribute/" .. attribute,
			object
		)
	end

	function host_:watch_player_event(object, event, callback)
		return connect_shared(object[event], callback, object, "player data/" .. event, 0, "event/" .. event, object)
	end

	function host_:register_cleanup(name, callback)
		data.CleanupOrder = data.CleanupOrder or {}
		if not data.CleanupRegistry[name] then
			data.CleanupOrder[#data.CleanupOrder + 1] = name
		end
		data.CleanupRegistry[name] = callback
	end

	function host_:compact_render_jobs()
		if not data.RenderOrderDirty or data.RenderDispatching then
			return
		end
		local write = 1
		for _, name in ipairs(data.RenderOrder) do
			local job = data.RenderJobs[name]
			if job and job.Connected then
				data.RenderOrder[write] = name
				write += 1
			else
				data.RenderOrderSet[name] = nil
			end
		end
		for index = #data.RenderOrder, write, -1 do
			data.RenderOrder[index] = nil
		end
		data.RenderOrderDirty = false
		if #data.RenderOrder == 0 and data.RenderDispatcher then
			data.RenderDispatcher:Disconnect()
			data.RenderDispatcher = nil
		end
	end

	function host_:run_render_jobs(delta)
		if data.RenderDispatching or data.SharedSignalsClosed then
			return
		end
		phowg:compact_render_jobs()
		data.RenderDispatching = true
		for _, name in ipairs(data.RenderOrder) do
			local job = data.RenderJobs[name]
			if not job or not job.Connected or job.Running then
				continue
			end
			if not job.Worker then
				job.Worker = coroutine.create(function(step)
					while job.Connected and not data.SharedSignalsClosed do
						local ok, problem = pcall(job.Callback, step)
						job.Running = false
						if not ok and tick() - (job.ErrorAt or -math.huge) > 5 then
							job.ErrorAt = tick()
							warn("[Phowg] render " .. name .. ": " .. tostring(problem))
						end
						if not job.Connected then
							return
						end
						step = coroutine.yield()
					end
				end)
			end
			job.Running = true
			task.spawn(job.Worker, delta)
		end
		data.RenderDispatching = false
	end

	function host_:register_render(callback, owner, label)
		local name = label or tostring(callback)
		local previous = data.RenderJobs[name]
		if previous then
			previous:Disconnect()
		end
		if not data.RenderOrderSet[name] then
			data.RenderOrder[#data.RenderOrder + 1] = name
			data.RenderOrderSet[name] = true
		end
		local job: { [string]: any } = { Callback = callback, Owner = owner, Connected = true, Running = false }
		function job:Disconnect()
			if not self.Connected then
				return
			end
			self.Connected = false
			if self.Worker and self.Worker ~= coroutine.running() then
				pcall(task.cancel, self.Worker)
			end
			self.Callback, self.Owner, self.Worker = nil, nil, nil
			if data.RenderJobs[name] == self then
				data.RenderJobs[name] = nil
			end
			data.RenderOrderDirty = true
		end
		data.RenderJobs[name] = job
		if not data.RenderDispatcher then
			data.RenderDispatcher = create_connection(
				"VisualRenderDispatcher",
				connect_shared(
					run_service.RenderStepped,
					callbacks.run_render_jobs,
					run_service,
					"frame/visual dispatcher",
					0,
					"event/RenderStepped",
					run_service
				)
			)
		end
		return job
	end

	function host_:body_effects(character)
		if not character then
			return nil
		end
		local record = players_data.Characters[character]
		if record then
			local effects = record.BodyEffects
			return effects and effects.Parent == character and effects or nil
		end
		record = { BodyEffects = character:FindFirstChild("BodyEffects"), Connections = {} }
		players_data.Characters[character] = record
		local player = players:GetPlayerFromCharacter(character)
		if player then
			local playerData = phowg:player_watch_data(player)
			playerData.Character, playerData.CharacterData = character, record
		end
		record.Connections.Added = connect_shared(character.ChildAdded, function(child)
			if child.Name == "BodyEffects" then
				record.BodyEffects = child
			end
		end, character, "player data/body effects added", -100, "event/ChildAdded", character)
		record.Connections.Removed = connect_shared(character.ChildRemoved, function(child)
			if record.BodyEffects == child then
				record.BodyEffects = nil
			end
		end, character, "player data/body effects removed", -100, "event/ChildRemoved", character)
		return record.BodyEffects
	end

	function host_:character_snapshot(character)
		if not character or not character.Parent then
			return nil
		end
		players_data.Snapshots = players_data.Snapshots or setmetatable({}, { __mode = "k" })
		local saved = players_data.Snapshots[character]
		local frame = data.MotionFrame or 0
		if
			saved
			and saved.Frame == frame
			and saved.Root
			and saved.Root.Parent == character
			and saved.Humanoid
			and saved.Humanoid.Parent == character
		then
			return saved
		end
		saved = {
			Frame = frame,
			Root = character:FindFirstChild("HumanoidRootPart"),
			Humanoid = character:FindFirstChildOfClass("Humanoid"),
			Head = character:FindFirstChild("Head"),
			Torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"),
			BodyEffects = phowg:body_effects(character),
		}
		players_data.Snapshots[character] = saved
		return saved
	end

	function host_:queue_background(lane, key, callback, optional)
		if data.SharedSignalsClosed or library.Unloaded then
			return
		end
		data.BackgroundQueues = data.BackgroundQueues or {}
		local queue = data.BackgroundQueues[lane]
		if not queue then
			queue = { Items = {}, Keys = {}, Head = 1, Tail = 0, Name = lane }
			data.BackgroundQueues[lane] = queue
		end
		local entry = queue.Keys[key]
		if entry then
			entry.Callback, entry.Revision = callback, entry.Revision + 1
			entry.Optional = entry.Optional and optional == true
			return
		end
		entry = { Key = key, Callback = callback, Revision = 1, Optional = optional == true }
		queue.Tail += 1
		queue.Items[queue.Tail], queue.Keys[key] = entry, entry
	end

	function host_:run_background_work()
		if not data.StartupReady or library.SuppressSave or data.SharedSignalsClosed then
			return
		end
		local started = os.clock()
		while (data.BackgroundActive or 0) < 4 and os.clock() - started < 0.002 do
			local selected, score
			for lane, queue in pairs(data.BackgroundQueues or {}) do
				local ready = not queue.Worker
					and queue.Head <= queue.Tail
					and (lane ~= "protection" or (data.ShieldActiveChecks or 0) == 0)
					and tick() >= (queue.ReadyAt or 0)
				local first = queue.Items[queue.Head]
				local priority = lane == "protection" and 0
					or lane == "metadata" and 1
					or (first and first.Optional or lane:find("warmup", 1, true)) and 3
					or 2
				if ready and (not score or priority < score) then
					selected, score = queue, priority
				end
			end
			if not selected then
				break
			end
			local queue = selected
			local entry = queue.Items[queue.Head]
			queue.Items[queue.Head], queue.Head = nil, queue.Head + 1
			local revision = entry.Revision
			local worker = coroutine.create(function()
				entry.Running = true
				local ok, problem = pcall(entry.Callback)
				entry.Running, queue.Worker = false, nil
				data.BackgroundActive = math.max(0, (data.BackgroundActive or 1) - 1)
				queue.ReadyAt = tick() + (queue.Name == "metadata" and 0.05 or 0)
				if data.SharedSignalsClosed or library.Unloaded then
					return
				end
				if not ok then
					data.BackgroundFailures = (data.BackgroundFailures or 0) + 1
					warn("[phowg] background " .. queue.Name .. ": " .. tostring(problem))
				end
				if entry.Revision ~= revision then
					queue.Tail += 1
					queue.Items[queue.Tail] = entry
				else
					queue.Keys[entry.Key] = nil
				end
				if queue.Head > queue.Tail then
					table.clear(queue.Items)
					queue.Head, queue.Tail = 1, 0
				end
			end)
			queue.Worker = worker
			data.BackgroundActive = (data.BackgroundActive or 0) + 1
			task.spawn(worker)
		end
	end

	function host_:close_lookup_cache(state)
		if not state then
			return
		end
		for _, connection in pairs(state.Connections or {}) do
			connection:Disconnect()
		end
	end

	-- One structural cache per tool. Ammo values and handle size remain live;
	-- client classification and descendant scans change only on tool events.
	local toolMetadata = setmetatable({}, { __mode = "k" })
	local function releaseToolMetadata(tool)
		local record = toolMetadata[tool]
		if not record then return end
		toolMetadata[tool] = nil
		for _, connection in pairs(record.Connections) do connection:Disconnect() end
		for connection in pairs(record.Listeners) do connection:Disconnect() end
		for connection in pairs(record.ChildListeners) do connection:Disconnect() end
	end
	function host_:classify_tool(Tool)
		if not Tool then return nil end
		local record = toolMetadata[Tool]
		if not record then
			record = { Dirty = true, Connections = {}, Listeners = {}, ChildListeners = {}, Character = local_player.Character }
			toolMetadata[Tool] = record
			local function dirty()
				record.Dirty = true
				if record.Pending or next(record.Listeners) == nil then return end
				record.Pending = true
				task.defer(function()
					record.Pending = false
					if toolMetadata[Tool] ~= record then return end
					for connection, callback in pairs(table.clone(record.Listeners)) do
						if connection.Connected then
							local ok, problem = pcall(callback)
							if not ok then warn('[phowg] tool metadata: ' .. tostring(problem)) end
						end
					end
				end)
			end
			local function publishChild(child, kind)
				dirty()
				for connection, callbacks in pairs(table.clone(record.ChildListeners)) do
					local callback = callbacks[kind]
					if connection.Connected and callback then
						local ok, problem = pcall(callback, child)
						if not ok then warn('[phowg] tool child: ' .. tostring(problem)) end
					end
				end
			end
			record.PublishChild = publishChild
			record.Connections.Added = connect_shared(Tool.DescendantAdded, dirty,
				Tool, "tool metadata/added", -110, "event/DescendantAdded", Tool)
			record.Connections.Removed = connect_shared(Tool.DescendantRemoving, function()
				dirty()
				-- DescendantRemoving can run before Roblox detaches the child.
				task.defer(dirty)
			end, Tool, "tool metadata/removed", -110, "event/DescendantRemoving", Tool)
			record.Connections.Parent = connect_shared(Tool.AncestryChanged, function()
				task.defer(function()
					local backpack, character = local_player:FindFirstChild("Backpack"), local_player.Character
					if not (character and Tool:IsDescendantOf(character)) and not (backpack and Tool:IsDescendantOf(backpack)) then
						releaseToolMetadata(Tool)
					end
				end)
			end, Tool, "tool metadata/released", 0, "event/AncestryChanged", Tool)
			if not data.ToolMetadataCleanup then
				data.ToolMetadataCleanup = true
				host_:register_cleanup("tool metadata", function(scope, reason)
					for tool, cached in pairs(toolMetadata) do
						if reason == "unload" or scope == tool or cached.Character == scope then releaseToolMetadata(tool) end
					end
				end)
			end
		end
		if record.Dirty then
			record.Dirty = false
			record.Handle, record.Ammo, record.MaxAmmo = Tool:FindFirstChild("Handle"), Tool:FindFirstChild("Ammo"), Tool:FindFirstChild("MaxAmmo")
			record.Gun = Tool:FindFirstChild("GunClient") ~= nil
			record.Shotgun = Tool:FindFirstChild("GunClientShotgun") ~= nil
			record.Automatic = false
			for _, child in ipairs(Tool:GetDescendants()) do
				if string.find(string.lower(child.Name), "automatic", 1, true) then record.Automatic = true; break end
			end
		end
		local handle, ammo, maximum = record.Handle, record.Ammo, record.MaxAmmo
		if not handle or handle.Parent ~= Tool then return nil end
		return {
			instance = Tool, handle = handle, offset = Vector3.new(0, 0, -handle.Size.Z / 2),
			ammo = ammo and ammo.Parent == Tool and ammo.Value or 0,
			max_ammo = maximum and maximum.Parent == Tool and maximum.Value or 0,
			has_ammo = ammo ~= nil and ammo.Parent == Tool,
			gun = record.Gun, shotgun = record.Shotgun, automatic = record.Automatic,
			client = not (record.Gun or record.Shotgun or record.Automatic),
		}
	end

	function host_:watch_tool_metadata(tool, callback)
		host_:classify_tool(tool)
		local record = toolMetadata[tool]
		local connection = { Connected = true }
		function connection:Disconnect()
			self.Connected = false
			record.Listeners[self] = nil
		end
		record.Listeners[connection] = callback
		return connection
	end

	function host_:watch_tool_children(tool, added, removed)
		host_:classify_tool(tool)
		local record = toolMetadata[tool]
		if not record.Connections.ChildAdded then
			record.Connections.ChildAdded = connect_shared(tool.ChildAdded, function(child)
				record.PublishChild(child, 'Added')
			end, tool, 'tool metadata/child added', -110, 'event/ChildAdded', tool)
			record.Connections.ChildRemoved = connect_shared(tool.ChildRemoved, function(child)
				record.PublishChild(child, 'Removed')
			end, tool, 'tool metadata/child removed', -110, 'event/ChildRemoved', tool)
		end
		local connection = { Connected = true }
		function connection:Disconnect()
			self.Connected = false
			record.ChildListeners[self] = nil
		end
		record.ChildListeners[connection] = { Added = added, Removed = removed }
		return connection
	end

	local characterParts = setmetatable({}, { __mode = 'k' })
	local function releaseCharacterParts(character)
		local record = characterParts[character]
		if not record then return end
		characterParts[character] = nil
		for _, connection in pairs(record.Connections) do connection:Disconnect() end
		table.clear(record.Parts)
	end
	function host_:character_parts(character)
		local record = characterParts[character]
		if record then return record.Parts end
		record = { Parts = {}, Connections = {} }
		characterParts[character] = record
		local function added(part) if part:IsA('BasePart') then record.Parts[part] = true end end
		record.Connections.Added = connect_shared(character.DescendantAdded, added, character,
			'character parts/added', -150, 'event/DescendantAdded', character)
		record.Connections.Removed = connect_shared(character.DescendantRemoving, function(part)
			record.Parts[part] = nil
		end, character, 'character parts/removed', -150, 'event/DescendantRemoving', character)
		record.Connections.Destroyed = connect_shared(character.Destroying, function()
			releaseCharacterParts(character)
		end, character, 'character parts/destroyed', -150, 'event/Destroying', character)
		for _, part in ipairs(character:GetDescendants()) do added(part) end
		if not data.CharacterPartsCleanup then
			data.CharacterPartsCleanup = true
			host_:register_cleanup('character part membership', function(scope, reason)
				if reason == 'unload' then
					for owner in pairs(characterParts) do releaseCharacterParts(owner) end
				elseif scope then releaseCharacterParts(scope) end
			end)
		end
		return record.Parts
	end

	function host_:get_tool_cache()
		local character = local_player.Character
		local entry = players_data.Presentation and players_data.Presentation[local_player]
		local tool
		if entry and entry.Character == character then tool = entry.Tool
		else tool = character and character:FindFirstChildOfClass("Tool") end
		return host_:classify_tool(tool)
	end

	function host_:get_data_cache(player: Player)
		local Plr = player or local_player
		if not Plr then
			return nil
		end
		local DF = Plr:FindFirstChild("DataFolder")
		if not DF then
			return nil
		end
		local Info = DF:FindFirstChild("Information")
		local Crew = Info and Info:FindFirstChild("Crew") or DF:FindFirstChild("Crew")
		local Wanted = Info and Info:FindFirstChild("Wanted") or DF:FindFirstChild("Wanted")
		local Currency = DF:FindFirstChild("Currency")
		local Muscle = DF:FindFirstChild("MuscleInformation") or (Info and Info:FindFirstChild("MuscleInformation"))
		local Char = Plr.Character
		local BE = Char and phowg:body_effects(Char) or nil
		local Cuff = BE and BE:FindFirstChild("Cuff") or nil
		local CuffVal = Cuff and Cuff.Value or nil
		local Grabbed = BE and BE:FindFirstChild("Grabbed") or nil
		local Carrying = Grabbed and Grabbed.Value or nil
		return {
			Crew = Crew and Crew.Value or nil,
			Wanted = Wanted and Wanted.Value or nil,
			Currency = Currency and Currency.Value or nil,
			MuscleInformation = Muscle and Muscle.Value or nil,
			Cuff = CuffVal,
			Jailed = CuffVal == true,
			carrying = Carrying,
			Carrying = Carrying,
		}
	end

	function host_:get_status_cache(player: Player)
		local Plr = player or local_player
		if not intelligence:get_character_cache(Plr) then
			return nil
		end
		local Char = Plr.Character
		local BE = phowg:body_effects(Char)
		if not BE then
			return nil
		end
		local function get_val(Name)
			local V = BE:FindFirstChild(Name)
			return V and V.Value or nil
		end
		local Grabbed = Char:FindFirstChild("GRABBING_CONSTRAINT", true) ~= nil
		if not Grabbed then
			Grabbed = Char:FindFirstChild("GRABBING_CONSTRAINT") ~= nil
		end
		local GrabbedObj = BE:FindFirstChild("Grabbed")
		local Carrying = GrabbedObj and GrabbedObj.Value or nil
		return {
			MousePos = get_val("MousePos"),
			FireArmor = get_val("FireArmor"),
			Armor = get_val("Armor"),
			Dead = get_val("Dead"),
			Defense = get_val("Defense"),
			Anonymous = get_val("Anonymous"),
			Reload = get_val("Reload"),
			["K.O"] = get_val("K.O") or get_val("KO"),
			SDeath = get_val("SDeath"),
			Grabbed = Grabbed,
			carrying = Carrying,
			Carrying = Carrying,
		}
	end

	function host_:get_character_cache(player: Player)
		if not player then
			return nil
		end
		local Plr = player
		if not Plr.Character then
			return nil
		end
		local Char = Plr.Character
		if not Char.Parent or not Char:IsDescendantOf(workspace_) then
			return nil
		end
		local snapshot = phowg:character_snapshot(Char)
		local Hum = snapshot and snapshot.Humanoid
		if not Hum then
			return nil
		end
		if Hum.Health <= 0 then
			local effects = phowg:body_effects(Char)
			local dead = effects and effects:FindFirstChild("Dead")
			local knocked = effects and (effects:FindFirstChild("K.O") or effects:FindFirstChild("KO"))
			if not ((dead and dead.Value == true) or (knocked and knocked.Value == true)) then
				return nil
			end
		end
		local Root = snapshot.Root
		if not Root or not Root.Parent then
			return nil
		end
		if not snapshot.Head then
			return nil
		end
		if not snapshot.Torso then
			return nil
		end
		if not Root:IsA("BasePart") then
			return nil
		end
		local BE = snapshot.BodyEffects
		if BE then
			local S = BE:FindFirstChild("SDeath")
			if S and S.Value then
				return nil
			end
		end
		return Char
	end
	function host_:cleanup_scope(scope, reason)
		if not scope and data.CleanupFinished then
			return
		end
		if scope and data.RetiredScopes[scope] then
			return
		end
		if scope then
			data.RetiredScopes[scope] = true
		else
			data.SharedSignalsClosed = true
		end
		for _, record in pairs(data.SharedSignals) do
			for _, entry in ipairs(table.clone(record.List)) do
				if
					not scope
					or (entry.Ancestors and entry.Ancestors[scope])
					or phowg:scope_contains(scope, entry.Owner)
				then
					entry:Disconnect()
				end
				if scope then
					for thread, threadScope in pairs(entry.Threads) do
						if phowg:scope_contains(scope, threadScope) then
							if thread ~= coroutine.running() then
								pcall(task.cancel, thread)
							end
							entry.Threads[thread] = nil
							if not entry.Frame then
								data.SharedSignalCounts.Workers -= 1
							end
						end
					end
				end
			end
		end
		local phases = {
			loops = 10,
			["heartbeat jobs"] = 10,
			["visual render jobs"] = 10,
			["background work"] = 10,
			["protection checks"] = 10,
			["server cframe"] = 20,
			["esp runtime"] = 40,
			["legacy visuals"] = 95,
			["runtime exports"] = 100,
			["character state"] = 30,
			["avatar cache"] = 80,
			["visual budget"] = 90,
		}
		local ordered = table.clone(data.CleanupOrder or {})
		local sequence = {}
		for index, name in ipairs(ordered) do
			sequence[name] = index
		end
		table.sort(ordered, function(a, b)
			local left, right = phases[a] or 50, phases[b] or 50
			return left < right or left == right and sequence[a] < sequence[b]
		end)
		for _, name in ipairs(ordered) do
			local callback = data.CleanupRegistry[name]
			local ok, err = pcall(callback, scope, reason)
			if not ok then
				warn("[Phowg] cleanup " .. name .. ": " .. tostring(err))
			end
		end
		if not scope then
			data.CleanupFinished = true
			data.SharedSignalSweep, data.SharedSignalChannels = nil, nil
			if getgenv().PhowgSharedConnect == connect_shared then
				getgenv().PhowgSharedConnect = nil
			end
		end
	end

	function host_:sort_heartbeats()
		if not data.HeartbeatOrderDirty then
			return
		end
		table.sort(data.HeartbeatOrder, function(a, b)
			local ap, bp = data.HeartbeatPriorities[a] or 0, data.HeartbeatPriorities[b] or 0
			return ap < bp or ap == bp and data.HeartbeatJobs[a].Sequence < data.HeartbeatJobs[b].Sequence
		end)
		data.HeartbeatOrderDirty = nil
	end

	function host_:run_heartbeats(delta)
		data.MotionFrame = (data.MotionFrame or 0) + 1
		phowg:sort_heartbeats()
		for _, name in ipairs(data.HeartbeatOrder) do
			local job = data.HeartbeatJobs[name]
			local enabled = job.Enabled == nil or job.Enabled() == true
			if not enabled and job.Active == false then
				continue
			end
			if job.Active ~= enabled and not job.Running then
				job.First, job.Elapsed = true, 0
			end
			local interval = job.Interval
			if interval == "information" then
				interval = 1 / data.InformationHz
			elseif interval == "preview" then
				interval = 1 / data.PreviewHz
			end
			job.Elapsed += delta
			if not job.Running and (job.First or interval == 0 or job.Elapsed >= interval) then
				local elapsed = job.Elapsed
				job.Elapsed = interval > 0 and job.Elapsed % interval or 0
				job.First = false
				job.Active = enabled
				job.Running = true
				job.Scope = local_player.Character
				if job.Direct then
					local started = data.Performance.Enabled and os.clock()
					local ok, err = pcall(data.HeartbeatFns[name], elapsed)
					if started then
						phowg:record_performance("heartbeat/" .. name .. "/elapsed", os.clock() - started)
					end
					job.Running, job.Scope = false, nil
					if not ok and tick() - (job.ErrorAt or 0) > 5 then
						job.ErrorAt = tick()
						warn("[Phowg] heartbeat " .. name .. ": " .. tostring(err))
					end
					continue
				end
				if not job.Worker then
					job.Worker = coroutine.create(function(step)
						while not data.SharedSignalsClosed and data.HeartbeatJobs[name] == job do
							local started = data.Performance.Enabled and os.clock()
							local ok, err = pcall(data.HeartbeatFns[name], step)
							if started then
								phowg:record_performance("heartbeat/" .. name, os.clock() - started)
							end
							job.Running = false
							job.Scope = nil
							if not ok and tick() - (job.ErrorAt or 0) > 5 then
								job.ErrorAt = tick()
								warn("[Phowg] heartbeat " .. name .. ": " .. tostring(err))
							end
							if data.SharedSignalsClosed or data.HeartbeatJobs[name] ~= job then
								break
							end
							step = coroutine.yield()
						end
					end)
				end
				local workAt = data.Performance.Enabled and os.clock()
				task.spawn(job.Worker, elapsed)
				if workAt then
					phowg:record_performance("heartbeat/" .. name .. "/initial execution", os.clock() - workAt)
				end
			end
		end
	end

	function host_:prune_shared_signals(limit)
		local sweep = data.SharedSignalSweep
		if not sweep then
			sweep = { Records = {}, Index = 1 }
			for _, record in pairs(data.SharedSignals) do
				sweep.Records[#sweep.Records + 1] = record
			end
			data.SharedSignalSweep = sweep
		end
		local last = math.min(#sweep.Records, sweep.Index + (limit or #sweep.Records) - 1)
		for index = sweep.Index, last do
			local record = sweep.Records[index]
			if not record.Connection.Connected then
				for _, entry in ipairs(table.clone(record.List)) do
					entry:Disconnect()
				end
			end
			sweep.Records[index] = false
		end
		sweep.Index = last + 1
		if sweep.Index > #sweep.Records then
			data.SharedSignalSweep = nil
		end
	end

	function host_:queue_assets(assets)
		if library.Unloaded or data.SharedSignalsClosed then
			return
		end
		data.VisualAssets = data.VisualAssets or {}
		data.AssetRetries = data.AssetRetries or {}
		local queue = data.AssetPreloadQueue
		if not queue then
			queue = { Items = {}, Head = 1, Tail = 0 }
			data.AssetPreloadQueue = queue
		end
		for _, asset in ipairs(assets) do
			if
				type(asset) == "string"
				and asset ~= ""
				and not data.VisualAssets[asset]
				and tick() >= (data.AssetRetries[asset] or 0)
			then
				data.VisualAssets[asset] = "queued"
				data.AssetLoadTotal = (data.AssetLoadTotal or 0) + 1
				queue.Tail += 1
				queue.Items[queue.Tail] = asset
			end
		end
		if queue.Worker or queue.Head > queue.Tail then
			return
		end
		local worker = coroutine.create(function()
			local provider = game:GetService("ContentProvider")
			while queue.Head <= queue.Tail and not library.Unloaded and not data.SharedSignalsClosed do
				local batch, results = {}, {}
				for _ = 1, 16 do
					if queue.Head > queue.Tail then
						break
					end
					local asset = queue.Items[queue.Head]
					queue.Items[queue.Head] = nil
					queue.Head += 1
					data.VisualAssets[asset] = "loading"
					batch[#batch + 1] = asset
				end
				local ok = pcall(function()
					provider:PreloadAsync(batch, function(asset, status)
						local success = status == Enum.AssetFetchStatus.Success
						results[asset] = success
						local id = type(asset) == "string" and asset:match("[?/=](%d+)")
						if id then
							results[id] = results[id] ~= false and success
						end
					end)
				end)
				for _, asset in ipairs(batch) do
					local status = results[asset]
					if status == nil then
						status = results[asset:match("[?/=](%d+)") or asset]
					end
					data.VisualAssets[asset] = ok and status == true and "loaded" or nil
					data.AssetLoadCompleted = (data.AssetLoadCompleted or 0) + 1
					if not data.VisualAssets[asset] then
						data.AssetLoadFailed = (data.AssetLoadFailed or 0) + 1
					end
					if not data.VisualAssets[asset] then
						data.AssetRetries[asset] = tick() + 10
					end
				end
				if queue.Head <= queue.Tail then
					task.wait()
				end
			end
			table.clear(queue.Items)
			queue.Head, queue.Tail, queue.Worker = 1, 0, nil
		end)
		queue.Worker = worker
		task.spawn(worker)
	end

	function host_:queue_asset_tree(root)
		if not root then
			return
		end
		local assets = {}
		local function add(object)
			if object:IsA("Animation") then
				assets[#assets + 1] = object.AnimationId
			elseif object:IsA("Sound") then
				assets[#assets + 1] = object.SoundId
			elseif
				object:IsA("ParticleEmitter")
				or object:IsA("Beam")
				or object:IsA("Trail")
				or object:IsA("Decal")
				or object:IsA("Texture")
			then
				assets[#assets + 1] = object.Texture
			elseif object:IsA("MeshPart") then
				assets[#assets + 1], assets[#assets + 2] = object.MeshId, object.TextureID
			elseif object:IsA("SpecialMesh") then
				assets[#assets + 1], assets[#assets + 2] = object.MeshId, object.TextureId
			elseif
				object:IsA("StringValue")
				and type(object.Value) == "string"
				and object.Value:find("rbxasset", 1, true)
			then
				assets[#assets + 1] = object.Value
			elseif object:IsA("ImageLabel") or object:IsA("ImageButton") then
				assets[#assets + 1] = object.Image
			end
		end
		add(root)
		for index, object in ipairs(root:GetDescendants()) do
			add(object)
			if index % 128 == 0 then
				phowg:queue_assets(assets)
				table.clear(assets)
				if library.Unloaded or data.SharedSignalsClosed then
					return
				end
				task.wait()
			end
		end
		phowg:queue_assets(assets)
	end

	function host_:preload_visual_assets(emitters)
		local assets = {}
		for _, emitter in ipairs(emitters) do
			assets[#assets + 1] = emitter.Texture
		end
		phowg:queue_assets(assets)
	end
	function host_:loadout_catalog(force)
		local ignored = workspace_:FindFirstChild("Ignored")
		local shop = ignored and ignored:FindFirstChild("Shop")
		local state = data.LoadoutCatalogCache
		local observe = toggles.loadout_manager and toggles.loadout_manager.Value == true
		local selected = phowg:ammo_supply_selection(options.loadout_weapons and options.loadout_weapons.Value)
		if not state or state.Shop ~= shop or state.Observe ~= observe then
			phowg:close_lookup_cache(state)
			state = { Shop = shop, Observe = observe, Dirty = true, Connections = {}, Names = {}, NextFullAt = 0 }
			data.LoadoutCatalogCache = state
			if shop and observe then
				local function dirty()
					state.Dirty = true
					data.LoadoutCheckAt = 0
				end
				state.MarkDirty = dirty
				state.Connections.Added = connect_shared(
					shop.DescendantAdded,
					dirty,
					shop,
					"loadout/shop added",
					0,
					"event/DescendantAdded",
					shop
				)
				state.Connections.Removed = connect_shared(
					shop.DescendantRemoving,
					dirty,
					shop,
					"loadout/shop removed",
					0,
					"event/DescendantRemoving",
					shop
				)
				state.Connections.Names = {
					Disconnect = function()
						for item, connection in pairs(state.Names) do
							connection:Disconnect()
							state.Names[item] = nil
						end
					end,
				}
			end
		end
		local selectionChanged = state.Selection == nil
		if not selectionChanged then
			for name, wanted in pairs(selected) do
				if (wanted == true) ~= (state.Selection[name] == true) then selectionChanged = true; break end
			end
			if not selectionChanged then
				for name in pairs(state.Selection) do
					if selected[name] ~= true then selectionChanged = true; break end
				end
			end
		end
		if selectionChanged then
			state.Selection, state.SelectedKeys = {}, {}
			for name, wanted in pairs(selected) do
				if wanted then
					state.Selection[name] = true
					state.SelectedKeys[#state.SelectedKeys + 1] = host_.normalize_weapon_name(name)
				end
			end
			table.sort(state.SelectedKeys)
			state.Dirty = true
		end
		local selectedKeys = state.SelectedKeys
		if not force and observe and not state.Dirty and tick() < state.NextFullAt then
			return state.Weapons, state.Values
		end
		local entries, ammo = {}, {}
		for _, item in ipairs(shop and shop:GetChildren() or {}) do
			local name = item.Name:match("%[(.-)%]")
			local price = host_.shop_item_price(item)
			if
				name
				and price
				and item:FindFirstChildWhichIsA("ClickDetector", true)
				and item:FindFirstChildWhichIsA("BasePart", true)
			then
				local base = name:match("^(.-)%s+[Aa][Mm][Mm][Oo]$")
				local key = host_.normalize_weapon_name(base or name)
				local target = base and ammo or entries
				if not target[key] or price < target[key].Price then
					target[key] = { Item = item, Price = price, Name = "[" .. (base or name) .. "]" }
				end
			end
		end
		local weapons, values, changed = {}, {}, false
		for key, entry in pairs(entries) do
			if ammo[key] or key == "knife" then
				entry.Ammo = key ~= "knife" and ammo[key] or nil
				weapons[key] = entry
				values[#values + 1] = entry.Name
				if key ~= "knife" and not data.GunWeaponKeys[key] then
					data.GunWeaponKeys[key] = true
					data.GunWeaponNames[#data.GunWeaponNames + 1] = entry.Name
					changed = true
				end
			end
		end
		if changed then
			phowg:sync_gun_weapon_choices()
		end
		table.sort(values)
		if observe and state.MarkDirty then
			local wanted = {}
			for _, key in ipairs(selectedKeys) do
				local entry = weapons[key]
				if entry then
					wanted[entry.Item] = true
					if entry.Ammo then
						wanted[entry.Ammo.Item] = true
					end
				end
			end
			for item, connection in pairs(state.Names) do
				if not wanted[item] then
					connection:Disconnect()
					state.Names[item] = nil
				end
			end
			for item in pairs(wanted) do
				if not state.Names[item] then
					state.Names[item] = connect_shared(
						phowg:player_property_signal(item, "Name"),
						state.MarkDirty,
						item,
						"loadout/shop name",
						0,
						"property/Name",
						item
					)
				end
			end
		end
		state.Weapons, state.Values, state.Dirty, state.NextFullAt = weapons, values, false, tick() + 5
		return weapons, values
	end

	function host_:loadout_tool(key)
		local character, backpack = local_player.Character, local_player:FindFirstChild("Backpack")
		local containers = {}
		if character then
			containers[#containers + 1] = character
		end
		if backpack then
			containers[#containers + 1] = backpack
		end
		local state = data.LoadoutToolCache
		if not state or state.Character ~= character or state.Backpack ~= backpack then
			phowg:close_lookup_cache(state)
			state =
				{ Character = character, Backpack = backpack, Connections = {}, Names = {}, Dirty = true, Tools = {} }
			data.LoadoutToolCache = state
			local function dirty()
				state.Dirty = true
			end
			local function added(tool)
				dirty()
				if not tool:IsA("Tool") or state.Names[tool] then
					return
				end
				state.Names[tool] = connect_shared(
					phowg:player_property_signal(tool, "Name"),
					dirty,
					tool,
					"loadout/tool name",
					0,
					"property/Name",
					tool
				)
			end
			local function removed(tool)
				dirty()
				local connection = state.Names[tool]
				if connection then
					connection:Disconnect()
					state.Names[tool] = nil
				end
			end
			for _, container in ipairs(containers) do
				state.Connections[#state.Connections + 1] = connect_shared(
					container.ChildAdded,
					added,
					container,
					"loadout/tool added",
					0,
					"event/ChildAdded",
					container
				)
				state.Connections[#state.Connections + 1] = connect_shared(
					container.ChildRemoved,
					removed,
					container,
					"loadout/tool removed",
					0,
					"event/ChildRemoved",
					container
				)
				for _, tool in ipairs(container:GetChildren()) do
					added(tool)
				end
			end
			state.Connections.Names = {
				Disconnect = function()
					for tool, connection in pairs(state.Names) do
						connection:Disconnect()
						state.Names[tool] = nil
					end
				end,
			}
		end
		if state.Dirty then
			table.clear(state.Tools)
			for _, container in ipairs(containers) do
				for _, tool in ipairs(container:GetChildren()) do
					if tool:IsA("Tool") then
						local name = host_.normalize_weapon_name(tool.Name)
						if not state.Tools[name] then
							state.Tools[name] = tool
						end
					end
				end
			end
			state.Dirty = false
		end
		return state.Tools[key]
	end
	return host_
end
return component
