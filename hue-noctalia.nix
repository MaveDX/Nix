{
  config,
  lib,
  pkgs,
  ...
}:
let
  configDir = config.xdg.configHome;

  # Rendered output file written by Noctalia from templates/Hue/hue-color.txt
  colorFile = "${configDir}/hue-sync/hue-color.txt";

  hueBlePkg = pkgs.python3Packages.buildPythonPackage {
    pname = "HueBLE";
    version = "2.4.1";
    pyproject = true;
    src = pkgs.fetchurl {
      url = "https://files.pythonhosted.org/packages/source/h/hueble/hueble-2.4.1.tar.gz";
      # Replace after the first `rebuild` prints the `got: sha256-...` hash.
      hash = "sha256-d9R8J0yx3i0HuwAkMkw+gztxdomrYi5Tb+TT8wthOVM=";
    };
    build-system = with pkgs.python3Packages; [ setuptools ];
    dependencies = with pkgs.python3Packages; [
      bleak
      bleak-retry-connector
      construct
    ];
    doCheck = false;
  };


  huePython = pkgs.python3.withPackages (ps: [
    ps.bleak
    ps.openrgb-python
    hueBlePkg
  ]);

  hueDaemonScript = pkgs.writeText "hue-daemon.py" ''
    #!${huePython}/bin/python3
    import asyncio
    import colorsys
    import os
    import sys
    import time
    from pathlib import Path
    from bleak import BleakScanner
    import HueBLE
    from openrgb import OpenRGBClient
    from openrgb.utils import RGBColor

    BULB_MACS = [
        "F8:DC:5F:AA:55:2F",
        "F9:08:35:9F:FB:78",
    ]
    COLOR_FILE = Path("${colorFile}")

    # Hue Play settings
    HUE_BRIGHTNESS_PERCENT = 25
    TARGET_HUE_BRIGHTNESS = max(1, min(255, round(HUE_BRIGHTNESS_PERCENT * 255 / 100)))

    # OpenRGB LED White-Balance & Vivid Color Calibration
    OPENRGB_R_GAIN = 1.00
    OPENRGB_G_GAIN = 0.82
    OPENRGB_B_GAIN = 0.72
    OPENRGB_MIN_SATURATION = 1.00
    OPENRGB_CONTRAST_GAMMA = 1.55
    OPENRGB_BRIGHTNESS = 1.00
    OPENRGB_PURPLE_HUE_SHIFT = 0.045


    def hex_to_xy(hex_code: str) -> tuple[float, float]:
        hex_code = hex_code.strip().lstrip("#")
        r, g, b = (int(hex_code[i:i+2], 16) / 255.0 for i in (0, 2, 4))
        r = ((r + 0.055) / 1.055) ** 2.4 if r > 0.04045 else r / 12.92
        g = ((g + 0.055) / 1.055) ** 2.4 if g > 0.04045 else g / 12.92
        b = ((b + 0.055) / 1.055) ** 2.4 if b > 0.04045 else b / 12.92
        X = r * 0.664511 + g * 0.154324 + b * 0.162028
        Y = r * 0.283881 + g * 0.668433 + b * 0.047685
        Z = r * 0.000088 + g * 0.072310 + b * 0.986039
        total = X + Y + Z
        return (0.3127, 0.3290) if total == 0 else (round(X / total, 4), round(Y / total, 4))


    def calibrate_openrgb(hex_code: str) -> RGBColor:
        clean = hex_code.strip().lstrip("#")
        r, g, b = (int(clean[i:i+2], 16) / 255.0 for i in (0, 2, 4))

        h, s, v = colorsys.rgb_to_hsv(r, g, b)
        if s > 0.08:
            s = max(s, OPENRGB_MIN_SATURATION)
            if 0.68 < h < 0.86:
                weight = 1.0 - abs(h - 0.75) / 0.09
                h = min(0.86, h + OPENRGB_PURPLE_HUE_SHIFT * max(0.0, weight))

        r, g, b = colorsys.hsv_to_rgb(h, s, v * OPENRGB_BRIGHTNESS)

        r = (r ** OPENRGB_CONTRAST_GAMMA) * OPENRGB_R_GAIN
        g = (g ** OPENRGB_CONTRAST_GAMMA) * OPENRGB_G_GAIN
        b = (b ** OPENRGB_CONTRAST_GAMMA) * OPENRGB_B_GAIN

        return RGBColor(
            int(round(min(1.0, r) * 255)),
            int(round(min(1.0, g) * 255)),
            int(round(min(1.0, b) * 255)),
        )


    def push_openrgb(hex_color: str, retries: int = 10, delay: float = 1.0) -> None:
        rgb = calibrate_openrgb(hex_color)
        for attempt in range(retries):
            try:
                client = OpenRGBClient()
                if not client.devices:
                    raise RuntimeError("OpenRGB SDK server running, but 0 devices enumerated yet")
                for device in client.devices:
                    modes_by_name = {m.name.lower(): m for m in device.modes}
                    if "direct" in modes_by_name:
                        device.set_mode(modes_by_name["direct"])
                    elif "static" in modes_by_name:
                        device.set_mode(modes_by_name["static"])
                    device.set_color(rgb)
                return
            except Exception as e:
                if attempt < retries - 1:
                    time.sleep(delay)
                else:
                    print(f"OpenRGB update failed after {retries} attempts: {e}", file=sys.stderr)


    async def push_color(lights: list[HueBLE.HueBleLight], hex_color: str) -> None:
        clean_hex = hex_color.strip().lstrip("#")
        if len(clean_hex) != 6:
            return
        x, y = hex_to_xy(clean_hex)

        push_openrgb(clean_hex)

        async def update_one(light: HueBLE.HueBleLight) -> None:
            try:
                if not light.connected:
                    await light.connect()
                if not light.power_state:
                    await light.set_power(True, transition_ms=0)
                await light.set_brightness(TARGET_HUE_BRIGHTNESS, transition_ms=50)
                await light.set_colour_xy(x, y, transition_ms=50)
            except Exception as e:
                print(f"Error updating {light.address}: {e}", file=sys.stderr)

        await asyncio.gather(*(update_one(l) for l in lights))


    async def connect_all() -> list[HueBLE.HueBleLight]:
        target_macs = {m.upper() for m in BULB_MACS}
        found = {}

        def on_detect(device, _adv):
            if device.address.upper() in target_macs:
                found[device.address.upper()] = device

        scanner = BleakScanner(detection_callback=on_detect)
        await scanner.start()
        for _ in range(50):
            if len(found) == len(target_macs):
                break
            await asyncio.sleep(0.1)
        await scanner.stop()

        lights = [HueBLE.HueBleLight(dev) for dev in found.values()]
        await asyncio.gather(*(l.connect() for l in lights))
        return lights


    async def watch_file(lights: list[HueBLE.HueBleLight]) -> None:
        last_mtime = 0.0
        last_color = ""
        while True:
            try:
                if COLOR_FILE.exists():
                    mtime = os.path.getmtime(COLOR_FILE)
                    if mtime != last_mtime:
                        last_mtime = mtime
                        color = COLOR_FILE.read_text().strip()
                        if color and color != last_color:
                            last_color = color
                            await push_color(lights, color)
            except Exception as e:
                print(f"Watcher error: {e}", file=sys.stderr)
            await asyncio.sleep(0.05)


    async def main() -> None:
        lights = await connect_all()
        if not lights:
            print("Could not find Hue Play lights on startup", file=sys.stderr)
            sys.exit(1)
        print(
            f"Connected to {len(lights)} Hue Play lights ({HUE_BRIGHTNESS_PERCENT}%) + OpenRGB sync active",
            flush=True,
        )
        await watch_file(lights)


    if __name__ == "__main__":
        asyncio.run(main())
  '';
in
{
  xdg.configFile."hue-sync/hue-daemon.py".source = hueDaemonScript;

  home.activation.seedHueColor = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    target="${colorFile}"
    if [ ! -e "$target" ]; then
      mkdir -p "$(dirname "$target")"
      printf '#cc7e8b\n' > "$target"
    fi
  '';

  systemd.user.services.hue-noctalia = {
    Unit = {
      Description = "Persistent Philips Hue BLE sync daemon for Noctalia";
      After = [
        "graphical-session.target"
        "bluetooth.target"
      ];
    };
    Service = {
      Type = "simple";
      ExecStart = "${huePython}/bin/python ${configDir}/hue-sync/hue-daemon.py";
      Restart = "always";
      RestartSec = 3;
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };
}
