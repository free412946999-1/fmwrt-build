m = Map("opassistant-relay", translate("OPAssistant 云端中继"),
	translate("路由器主动连接云端中转应用，使手机端可在外网经云端管理本机路由。"))

s = m:section(NamedSection, "main", "relay", translate("代理配置"))

e = s:option(Flag, "enabled", translate("启用代理"))
e.rmempty = false

o = s:option(Value, "cloud_url", translate("云端基址"))
o.placeholder = "https://host/app/app_xxxx"
o.datatype = "string"

k = s:option(Value, "device_key", translate("设备 Key"))
k.placeholder = "rt_xxxxxxxxxxxxxxxx"
k.datatype = "string"

a = s:option(Value, "access_key", translate("接入密钥"))
a.placeholder = "ak_xxxxxxxx-xxxx-..."
a.datatype = "string"

r = s:option(Value, "router_url", translate("本地路由器地址"))
r.placeholder = "http://127.0.0.1"
r.datatype = "string"

t = s:option(Value, "router_timeout", translate("本地请求超时（秒）"))
t.datatype = "uinteger"
t.placeholder = "8"

return m
