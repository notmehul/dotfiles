# 🪄 SketchyBar

<div align="center">

<br/>
<a href="https://github.com/FelixKratz/SketchyBar"><img src="https://img.shields.io/badge/SketchyBar-macOS-C13584?style=for-the-badge&logoColor=white" alt="macOS Status Bar"/></a>

_A customizable replacement for the macOS status bar_

</div>

## 📸 Preview

![Tmux](../docs/images/sketchybar.png)

## 🚀 Installation

**Install SketchyBar**

```bash
brew install felixkratz/formulae/sketchybar
```

**Install jq**

```bash
brew install jq
```

## 🔤 Font Setup

**Install SF Pro Font**

```bash
brew install font-sf-pro
```

**Install SF Symbols**

```bash
brew install --cask sf-symbols
```

**Install SketchyBar App Font** (ligatures like `:safari:` → glyphs)

```bash
brew install --cask font-sketchybar-app-font
# declared in nix/modules/darwin/homebrew.nix — also installed by darwin-rebuild
```

`icon_map.sh` in this repo maps app names → those ligatures (keep custom entries
when bumping the upstream map).

## ⚙️ Configuration

The configuration files are organized as follows:

- `sketchybarrc` - Main configuration file
- `colors.sh` - Color definitions
- `items/` - Individual component configurations
- `plugins/` - Interactive plugin scripts

## 🔗 Useful Links

- [Official SketchyBar Repository](https://github.com/FelixKratz/SketchyBar)
- [SketchyBar Wiki](https://github.com/FelixKratz/SketchyBar/wiki)
- [SketchyBar Examples](https://github.com/FelixKratz/SketchyBar/discussions/47)
