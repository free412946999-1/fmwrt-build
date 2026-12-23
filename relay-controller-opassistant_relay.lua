module("luci.controller.opassistant_relay", package.seeall)

function index()
	entry({"admin", "services", "opassistant_relay"},
		cbi("opassistant_relay"),
		_("OPAssistant 中继"), 60)
end
