-- Extra autostart processes.
-- o.launch_on_start("my-service")

-- Login session layout: Chrome on workspace 1.
-- The `[workspace 1 silent]` prefix is an exec rule, matched on the spawned
-- pid, and survives the uwsm-app wrapper that o.launch() adds (`google-chrome-stable`
-- ends in `exec`, so the pid holds).
o.exec_on_start("[workspace 1 silent] " .. o.launch("google-chrome-stable"))
