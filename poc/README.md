# Proof of concept

`Sliders Vortex.html` is where this started — the original artifact export,
kept as-is for provenance. Open it in a browser to see the prototype run.

It is not the shipping scene and nothing builds from it. Structurally it's a
small React shell (the `__bundler_*` loading and thumbnail elements are part
of the export wrapper) that carries the whole vortex page as a single
JSON-escaped string and renders it into an iframe — which is why the file is
51 KB across ~200 lines, with one line of 41,778 characters.

The screensaver's [`Resources/vortex.html`](../Resources/vortex.html) is that
embedded scene, extracted and then evolved: the interactive mouse control was
replaced by an autopilot, several render passes were merged, the streak
geometry became indexed quads, the frame rate adapts to the display, and the
polar seam in the background fog was fixed. Expect the two to differ.
