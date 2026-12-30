# RMX1921 AIO Builder

Personal build tool for Realme XT (RMX1921) kernel and OrangeFox Recovery using GitHub Actions.

I'm tired of managing separate builders, so I combined everything into this AIO tool.

---

## 📱 Device

**Realme XT (RMX1921)**

---

## 🛠️ Usage

1. Fork this repo
2. Set your sources in `scripts/config.sh`
3. Add a `WORKFLOW_TOKEN` secret (fine-grained token for this repo, **Contents** and **Workflows** read and write)
4. Go to Actions → **Sync branch from Kernel Source** → Run workflow to fill the branch dropdown
5. Run **Kernel RMX1921** or **OrangeFox RMX1921**

### Kernel options

| Input | Description |
|---|---|
| Branch | Kernel source branch (synced every 6 hours) |
| Config tambahan | Comma-separated config fragments, later files override earlier ones (default `petrichor.config`) |
| Patch | `Ya` applies `patches/kernel/<branch>/` |
| Release | Publish a GitHub Release (the 2 newest per branch are kept) |
| OTA | Update the `<branch>-ota` branch for Franco / SmartPack Kernel Manager |

### Outputs

- **Release:** flashable kernel zip, `System.map`, `vmlinux.xz`, and `modules.zip` if modules are built
- **Artifacts:** kernel files and `<branch>.log`
- **OTA URL:** `https://raw.githubusercontent.com/<user>/<repo>/<branch>-ota/<branch>.json`

### Patches

Put them in `patches/kernel/<branch>/`. Both `1.name.patch` and `git format-patch` names (`0001-name.patch`) work. See [patches/kernel](patches/kernel/README.md).

---

## 📝 Credits

### Kernel & Recovery Sources
- [kaderbava](https://github.com/kaderbava) - Kernel [source code](https://github.com/kaderbava/android_kernel_realme_sdm710)
- [improbir](https://github.com/improbir) - Recovery [device tree](https://github.com/improbir/recovery_device_realme_nicky/tree/f2fs)

### Tools
- [ZyCromerZ](https://github.com/ZyCromerZ/Clang) - Clang toolchain
- [LineageOS](https://github.com/LineageOS) - GCC 4.9 prebuilts
- [osm0sis](https://github.com/osm0sis/AnyKernel3) - AnyKernel3

### Recovery
- [kinguser981](https://github.com/kinguser981) - [Builder workflow](https://github.com/kinguser981/OrangeFox-Recovery-Builder-2024) and recovery installer
- [TeamWin](https://github.com/TeamWin) - Team Win Recovery Project
- [OrangeFox Recovery](https://gitlab.com/OrangeFox) - OrangeFox Recovery Project

---

## 📄 License

This project is licensed under **GNU General Public License v3.0**

---

## ⚠️ Disclaimer

This is a personal build tool. You're free to fork and adapt it for your own needs.

**Use at your own risk. Always backup your data before flashing custom kernels or recoveries.**
