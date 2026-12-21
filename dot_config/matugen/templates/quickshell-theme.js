.pragma library

// Copied from quickshell-dots by Juliuszjk (github.com/Juliuszjk/quickshell-dots), AGPL-3.0.
// Matugen template: renders ~/.config/quickshell/theme.js. Edit this, never theme.js.

// Surfaces and text: fixed neutral greys (utilitarian / Sway look, 2026-12-20).
// Colour comes only from matugen: the accent (primary of the picked scheme) and
// the chip colours (each dominant wallpaper colour as a pastel, ~/.local/bin/wp-palette).
var bgPanel = "#1c1f24"
var bgCard  = "#1c1f24"
var bgItem  = "#2a2e35"
var bgItemHover = "#353a42"
var bgOSD   = "#1c1f24"

var fgMain  = "#d6d9de"
var fgMuted = "#9097a1"
var fgOnAccent = "#16181c"

var accent = "{{colors.primary.default.hex}}"
var accentBlue = "{{chips.c1}}"
var accentRed  = "{{colors.error.default.hex}}"

// Bar chips: 1–4 wallpaper colours; chip0 == accent. Past chipCount they repeat.
var chipCount = {{chips.count}}
var chip0 = "{{chips.c0}}"
var chip1 = "{{chips.c1}}"
var chip2 = "{{chips.c2}}"
var chip3 = "{{chips.c3}}"
var chips = [chip0, chip1, chip2, chip3]
var fgOnChip = "#16181c"

// Aliases for compatibility
var textPrimary   = fgMain
var textSecondary = fgMuted
var textOnAccent  = fgOnAccent
var accentSlider  = accent
var accentSlider2 = accentBlue
var weatherColor  = fgMuted

// Lines, hovers, misc
var border          = "#4b515b"
var outline         = "#33363c"
var outlineHover    = "#4b515b"
var subtleFill      = "#0Dd6d9de"
var subtleFillHover = "#26d6d9de"
var hoverSpotlight  = "#24d6d9de"

// Sizing: compact, KDE-like density (utilitarian restyle, 2026-12-20).
// Panels square like the windows; buttons and items barely rounded.
var radiusOuter = 0
var radiusInner = 3

var padCard = 8
var gapCard = 6

var btnH = 30
var itemH = 26
var sliderH = 16

// Fonts: monospace everywhere, as in Sway setups
var textFont = 'JetBrainsMono Nerd Font'
var iconFont = 'JetBrainsMono Nerd Font Propo'
