-- Extra autostart processes.
-- o.launch_on_start("my-service")

-- Login session layout: browser on 1, herdr on 2, Claude on 3, ChatGPT on 4,
-- focus ending on 1.
-- The `[workspace N silent]` prefix is an exec rule, matched on the spawned
-- pid, and survives the uwsm-app wrapper that o.launch() adds (both Electron
-- launchers `exec` their binary, so the pid holds). `silent` places a window
-- without following it, but it cannot stop an app that asks to be activated
-- once mapped: ChatGPT does, and misc:focus_on_activate honours it. A second
-- rule in the prefix (`; suppress_event ...`) silently voids the workspace
-- rule, so focus is put back explicitly instead.
o.exec_on_start("[workspace 1 silent] " .. o.launch("chromium"))
o.exec_on_start("[workspace 2 silent] " .. o.launch("foot herdr"))
o.exec_on_start("[workspace 3 silent] " .. o.launch("claude-desktop"))
o.exec_on_start("[workspace 4 silent] " .. o.launch("chatgpt"))

-- Wait (up to a minute) for both Electron windows, let their activation
-- requests land, then focus workspace 1.
o.exec_on_start([[sh -c 'for _ in $(seq 60); do hyprctl clients -j | jq -e "[.[].class] | index(\"com.anthropic.Claude\") and index(\"chatgpt\")" >/dev/null && break; sleep 1; done; sleep 3; hyprctl dispatch "hl.dsp.focus({ workspace = \"1\" })"']])
