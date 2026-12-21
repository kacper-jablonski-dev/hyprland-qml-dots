# Tabs drawn like tab_bar_style separator, plus a dim key hint at the right
# end of the bar. kitty loads this file because of "tab_bar_style custom".
from kitty.fast_data_types import Screen
from kitty.rgb import alpha_blend
from kitty.tab_bar import (
    DrawData, ExtraData, TabBarData, as_rgb, color_as_int, draw_tab_with_separator,
)

# Longest first; the first one that fits is shown, none if the tabs fill the bar.
HINTS = (
    'Ctrl+Shift+T new tab · Ctrl+Tab switch · Ctrl+Shift+,/. move · Ctrl+Shift+W close',
    'Ctrl+Shift+T new · Ctrl+Tab switch · Ctrl+Shift+,/. move',
    'Ctrl+Shift+T new tab',
)


def draw_tab(
    draw_data: DrawData, screen: Screen, tab: TabBarData, before: int,
    max_tab_length: int, index: int, is_last: bool, extra_data: ExtraData,
) -> int:
    end = draw_tab_with_separator(
        draw_data, screen, tab, before, max_tab_length, index, is_last, extra_data)
    if is_last:
        free = screen.columns - screen.cursor.x - 2  # a gap after the tabs, one cell at the edge
        hint = next((h for h in HINTS if len(h) <= free), '')
        if hint:
            # Halfway between the inactive tab text and the background: follows matugen colours
            grey = alpha_blend(draw_data.inactive_fg, draw_data.default_bg, 0.5)
            screen.cursor.x = screen.columns - len(hint) - 1
            screen.cursor.fg = as_rgb(color_as_int(grey))
            screen.cursor.bg = 0
            screen.cursor.bold = screen.cursor.italic = False
            screen.draw(hint)
            screen.cursor.fg = 0
    return end
