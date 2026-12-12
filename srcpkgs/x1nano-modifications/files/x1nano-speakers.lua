-- WigNix, ThinkPad X1 Nano Gen 1: the speaker correction filter
-- ("x1nano-speakers", 90-x1nano-speakers.conf) plays only through the
-- built-in speakers. Whenever an ALSA card's active output route is its
-- speakers, the filter is enabled in front of that card's sink; for the
-- headphones, or when no speakers are active, it is disabled. The switch is
-- made through the "filters" metadata, which WirePlumber's smart filter
-- policy follows.

cutils = require ("common-utils")
log = Log.open_topic ("s-x1nano-speakers")

local FILTER = "x1nano-speakers"
local applied = {}

local function set (metadata, id, key, value)
  -- every change makes WirePlumber relink all filters: write only changes
  if applied [key] ~= value then
    applied [key] = value
    metadata:set (id, key, "Spa:String:JSON", value)
  end
end

local function update (source)
  local nodes_om = source:call ("get-object-manager", "node")
  local devices_om = source:call ("get-object-manager", "device")
  local metadata_om = source:call ("get-object-manager", "metadata")
  local metadata = metadata_om:lookup {
    Constraint { "metadata.name", "=", "filters" } }
  local filter = nodes_om:lookup { Constraint { "node.name", "=", FILTER } }
  if metadata == nil or filter == nil then
    return
  end

  -- the sink of the card whose active output route is its speakers
  local target = nil
  for device in devices_om:iterate { Constraint { "device.api", "=", "alsa" } } do
    for p in device:iterate_params ("Route") do
      local route = cutils.parseParam (p, "Route")
      if route and route.direction == "Output" and route.name and
          route.name:lower ():find ("speaker") then
        local sink = nodes_om:lookup {
          Constraint { "media.class", "=", "Audio/Sink" },
          Constraint { "device.id", "=", tostring (device ["bound-id"]) },
          Constraint { "card.profile.device", "=", tostring (route.device) },
        }
        if sink then
          target = sink.properties ["node.name"]
        end
      end
    end
  end

  local id = filter ["bound-id"]
  if applied.id ~= id then
    applied = { id = id }
  end
  if target then
    set (metadata, id, "filter.smart.target",
        Json.Object { ["node.name"] = target }:to_string ())
    set (metadata, id, "filter.smart.disabled", "false")
  else
    set (metadata, id, "filter.smart.disabled", "true")
  end
  log:info ("speaker correction " .. (target and ("on: " .. target) or "off"))
end

SimpleEventHook {
  name = "x1nano/speakers",
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "device-params-changed" },
      Constraint { "event.subject.param-id", "=", "Route" },
    },
    EventInterest {
      Constraint { "event.type", "=", "node-added" },
      Constraint { "media.class", "=", "Audio/Sink" },
    },
  },
  execute = function (event)
    update (event:get_source ())
  end
}:register ()
