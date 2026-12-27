# N Button Reset Fix

<img src="package/icon.png" width="96" align="right" alt="">

A [NEMESIS](https://github.com/xwtk/hmg_nemesis) package for Hyundai N cars whose N1 and N2 steering wheel buttons forget the modes you gave them and go back to N.

Choose your modes in the car's own Button settings, as usual. The package remembers them and sets them again after a reset. There is nothing else to set up.

## Will it work on my car?

| Car | |
| --- | --- |
| 2026 Elantra N, Canada (`CN7NPE.CAN`, 260206) | Tested |
| Other facelift Elantra N, 2024 and later (`CN7NPE`) | Made for them, not tested yet |
| Elantra N 2022 and 2023, Kona N | Should work, not tested yet. NEMESIS may warn that it may not be compatible, because the head unit can name itself like a regular Elantra. You can install it anyway |
| Other N cars with N1 and N2 buttons | May work. NEMESIS warns that it may not be compatible, and you can install it anyway |
| Veloster N, and cars without those pages | No. It says so and sends nothing |

The car needs NEMESIS 1.18.0 or newer, and the Left / Right N Button pages in Button settings. NEMESIS itself needs an Android-based Gen5W head unit with `S5W_M` in its version (General Settings > SW Info).

If you try it on another car, please open an issue with the model, year and software version, and whether it worked.

## Install

1. Unzip the `-usb.zip` from Releases to the top of a USB drive. Leave the zip inside `packages` as it is.
2. Plug it in and install it from NEMESIS.
3. In the car's Button settings, choose a mode for each N button.
4. Open the package in NEMESIS Manager. After about 15 seconds, **Status** names both modes.

To pause it, turn off **Keep My N Buttons**. Uninstalling removes it completely; your buttons stay on whatever they are set to.

## How it works

When you tap a mode in Button settings, the car's app does two things: it writes the mode to Android's settings, and it sends it to the car. A reset changes only what the car reports. So:

| The car's mode | Android's settings | What happened | What the package does |
| --- | --- | --- | --- |
| changed | changed | You chose a mode | Remembers it |
| changed | same | The car forgot | Sets your mode again |

- It makes the same call Button settings makes, `IEngineeringMode.setNBtn1` / `setNBtn2`. It sends nothing onto the car's network itself.
- The numbers of those calls differ between firmwares. `codes.jar` looks them up by name on each car. If they are not there, nothing is sent.
- **At a start or wake it sends your modes at once**, without asking first, and again after 30 and 120 seconds. In those moments the head unit may still show an old value, so asking would not be reliable.
- **After that it checks**, every second for the first 3 minutes and every 10 seconds from then on, and only sends when a mode is wrong. That is also how it notices when you choose a new one.
- Your modes are kept in the head unit's storage. They survive power cycles, days of parking and updates of this package.
- It is light: two short calls for each check, no app, nothing on screen, and it writes to storage only when something changes.
- After five corrections in a row that do not hold, it stops until the next start.
- It changes no system files.

## Good to know

- **There can be a short gap.** The package can only act once the car's software is up, so if you press a button in the first moments after a full start it can still select N. After that, a reset is put right within a second or two in the first 3 minutes, and within about 10 seconds later on.
- It keeps one mode for each button for the whole car, not one for each driver profile.
- It only sets which mode a button selects. It never changes the drive mode or what is in your Custom modes.
- If Status shows N for a button and you did not choose N, please open an issue with the log: `/data/nemesis/logs/nbutton.resetfix/keeper.log`

## Build and test

```sh
SMALI=smali.jar NEMESIS_TOOLS=path/to/hmg_nemesis/"NEMESIS Source"/tools ./build.sh
MKSH=path/to/mksh test/run.sh
```

The tests run the service in `mksh`, the head unit's shell, against a simulated car.

## Disclaimer

Not made by, or connected to, Hyundai Motor Company or the NEMESIS project. Use it at your own risk.
