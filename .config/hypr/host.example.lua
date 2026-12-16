-- Machine-specific Hyprland overrides.
--
-- Adapt this example before saving it as host.lua beside this file.
-- Git ignores host.lua. Hyprland loads it only when present.
--
-- Example for an NVIDIA desktop:
return {
    env = {
        GBM_BACKEND = "nvidia-drm",
        __GLX_VENDOR_LIBRARY_NAME = "nvidia",
    },
    config = {
        cursor = { no_hardware_cursors = true },
    },
    workspace_pinning = false,
    configure = function()
        hl.monitor({ output = "DP-3", mode = "preferred", position = "0x0", scale = 1.5 })
        hl.workspace_rule({ workspace = "1", monitor = "DP-3", default = true })
        hl.on("hyprland.start", function()
            hl.dispatch(hl.dsp.focus({ workspace = 1 }))
        end)
    end,
}
