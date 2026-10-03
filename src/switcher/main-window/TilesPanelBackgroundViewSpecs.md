# See-through switcher review

`ai/verify-no-panel-background.swift [AltTab binary]` covers the screen with stripes, shows the running
switcher and compares the panel's padding with the same strips before it appeared. It exits 0 when they
are identical and 1 when a background tints them, as it should once the background opacity is above 0.

Check by hand:

- Summon Thumbnails, App Icons and Titles over a white window, a page of text and a dark window, in both
  appearances. Titles, status icons and the windowless-app indicator stay readable.
- Change each Fine-tune slider and summon. Choosing a Size resets the font, icon and rows to that Size.
- A short window gets a short card, with the selection ring around the card rather than the whole tile.
- Over a scrollable page, scroll and click in the gaps between tiles. The page behind must not react.
- With more windows than fit, no scroller appears. Wheel, trackpad and arrow keys still scroll.
- The search discovery hint keeps its glass.

# Glass corner review

Raise the background opacity to 100% first.

On macOS 26 and later, repeatedly summon and dismiss the switcher over contrasting backgrounds
in both appearances. Switch between Titles, Thumbnails and all App Icons sizes. Inspect every
corner for rectangular highlights after each change. Exercise scrolling, selection and search.

On a new macOS release also compare with the rounded clip disabled before retiring the workaround
for [#5757](https://github.com/lwouis/alt-tab-macos/issues/5757). A rectangular clip or disabling
the window shadow alone left the artifacts visible.
