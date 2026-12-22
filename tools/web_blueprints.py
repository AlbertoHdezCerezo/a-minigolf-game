#!/usr/bin/env python3
"""Draws the four animated blueprints of the web shell's manual (web/src/shell.html).

    python3 tools/web_blueprints.py <out dir>

Writes aim.svg, power.svg, cancel.svg and rotate.svg, plus blueprints.css with their
animations. tools/build-web-shell.sh runs it and inlines the result into web/shell.html.

The drawings are isometric line art. Each animation is one loop, sampled into CSS keyframes:
no script runs in the page. The shot HUD follows GDD SHOT-04 to SHOT-07: cancel circle, drag
line and dot, an arrow whose tip mirrors the dot, and a power arc that starts at the arrow's
base, runs clockwise seen from above and closes into a full circle at full power. They are placed
as the game's shot HUD places them (SHOT-05, SHOT-06), with its distances scaled up; only the
strokes and the arrow's head are heavier than the game's, to stay readable when small.
"""

import math
import sys
from pathlib import Path

UNIT = 34.0  # screen pixels per ground unit
LINE = "#2747A6"
PAPER = "#EDF2FB"
BALL_FILL = "#FFFFFF"
FLAG = "#F2542D"
BALL_RADIUS = 6.5  # screen pixels
CANCEL_RADIUS = 0.45  # ground units
# As far past the cancel distance as in the game: its max_power_distance to its cancel_distance.
MAX_POWER_DRAG = CANCEL_RADIUS * 0.3 / 0.08
SHAFT_STROKE = 2.6  # the arrow's shaft, in screen pixels
# The power arc is as wide as the arrow's shaft, so the two read as one shape (SHOT-06).
ARC_WIDTH = SHAFT_STROKE / UNIT
HEAD_LENGTH = 0.34  # the arrow's head, in ground units
HEAD_WIDTH = 0.32
SAMPLES = 180  # per loop, before the straight runs are dropped
FONT = "font-family=\"'IBM Plex Mono', ui-monospace, Menlo, monospace\" font-size=\"11\" letter-spacing=\"1\""
POINTER = (
    f'<polygon points="0,0 0,17 4.6,13 7.8,20 10.6,18.8 7.4,12 13,12" fill="{BALL_FILL}" '
    f'stroke="{LINE}" stroke-width="1.3" stroke-linejoin="round"/>'
)

# The ground plane as an SVG matrix, and its inverse: shapes drawn inside GROUND lie flat on
# the hole, and UPRIGHT stands a shape back up inside it (the pointer).
_KX = UNIT * 0.866
_KY = UNIT * 0.5
GROUND = f"matrix({_KX:.3f} {_KY:.3f} {-_KX:.3f} {_KY:.3f} 0 0)"
UPRIGHT = f"matrix({1 / (2 * _KX):.5f} {-1 / (2 * _KX):.5f} {1 / (2 * _KY):.5f} {1 / (2 * _KY):.5f} 0 0)"


def project(x, y, z=0.0):
    """Ground point (x, y) at height z, to screen pixels."""
    return ((x - y) * _KX, (x + y) * _KY - z * UNIT)


def on_screen(ground):
    """A vector on the ground, to screen pixels."""
    return ((ground[0] - ground[1]) * _KX, (ground[0] + ground[1]) * _KY)


def smooth(t):
    return t * t * (3 - 2 * t)


def keyed(keys, u):
    """Value at loop position u (0..1) from (position, values) keys, eased between them."""
    if u <= keys[0][0]:
        return keys[0][1]
    for (u0, v0), (u1, v1) in zip(keys, keys[1:]):
        if u <= u1:
            t = smooth((u - u0) / (u1 - u0)) if u1 > u0 else 1.0
            return tuple(a + (b - a) * t for a, b in zip(v0, v1))
    return keys[-1][1]


class Sheet:
    """Collects the CSS animations. Each track is one class that loops its keyframes."""

    def __init__(self):
        self.rules = []
        self.stills = []
        # The loop position the next tracks hold when the reader asks for reduced motion:
        # each figure sets it to its most telling moment before it adds its tracks.
        self.still = 0.0

    def track(self, name, seconds, sample, style, tolerance):
        """Samples `sample(u)` (a tuple of numbers) over the loop and writes it with `style`.

        Samples that a straight line between their neighbours already gives, within
        `tolerance` per number, are dropped: the browser draws that line itself.
        """
        values = [sample(k / SAMPLES) for k in range(SAMPLES + 1)]
        frames = "".join(
            f"{k * 100 / SAMPLES:.2f}%{{{style(*values[k])}}}" for k in _corners(values, tolerance)
        )
        self._add(name, seconds, frames, "linear", style(*sample(self.still)))
        return name

    def steps(self, name, seconds, style):
        """A track that jumps between values: `style(u)` is held until it changes."""
        frames, last = [], None
        for k in range(SAMPLES + 1):
            current = style(k / SAMPLES)
            if current != last:
                frames.append(f"{k * 100 / SAMPLES:.2f}%{{{current}}}")
                last = current
        self._add(name, seconds, "".join(frames), "step-end", style(self.still))
        return name

    def _add(self, name, seconds, frames, timing, still):
        self.stills.append(f".{name}{{animation:none;{still}}}")
        self.rules.append(
            f"@keyframes {name}{{{frames}}}\n"
            f".{name}{{animation:{name} {seconds}s {timing} infinite}}"
        )

    def css(self):
        # Without motion each drawing holds one frame of its loop, not its unanimated parts.
        still = "@media (prefers-reduced-motion: reduce){" + "".join(self.stills) + "}"
        return "\n".join(self.rules + [still]) + "\n"


def _corners(values, tolerance):
    """Indexes of the samples to keep: the ends, and every point where the line bends."""
    kept, start, count = [0], 0, len(values)
    while start < count - 1:
        end = start + 1
        while end + 1 < count and _is_straight(values, start, end + 1, tolerance):
            end += 1
        kept.append(end)
        start = end
    return kept


def _is_straight(values, start, end, tolerance):
    for i in range(start + 1, end):
        t = (i - start) / (end - start)
        for j, limit in enumerate(tolerance):
            on_line = values[start][j] + (values[end][j] - values[start][j]) * t
            if abs(on_line - values[i][j]) > limit:
                return False
    return True


class Figure:
    """One drawing: SVG parts in paint order, and the points its frame must contain."""

    def __init__(self):
        self.parts = []
        self.extent = []

    def face(self, corners):
        points = [project(*corner) for corner in corners]
        self.extent += points
        listed = " ".join(f"{x:.1f},{y:.1f}" for x, y in points)
        self.parts.append(
            f'<polygon points="{listed}" fill="{PAPER}" stroke="{LINE}" stroke-width="1.4" '
            'stroke-linejoin="round"/>'
        )

    def slab(self, x0, y0, x1, y1, bottom, top):
        """A box seen from the front: its two near sides, then its top."""
        self.face([(x0, y1, top), (x1, y1, top), (x1, y1, bottom), (x0, y1, bottom)])
        self.face([(x1, y0, top), (x1, y1, top), (x1, y1, bottom), (x1, y0, bottom)])
        self.face([(x0, y0, top), (x1, y0, top), (x1, y1, top), (x0, y1, top)])

    def flag(self, cup):
        x, y = project(*cup)
        self.extent.append((x + 22, y - 48))
        self.parts.append(
            f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="8" ry="4.5" fill="{LINE}"/>'
            f'<line x1="{x:.1f}" y1="{y:.1f}" x2="{x:.1f}" y2="{y - 46:.1f}" stroke="{LINE}" '
            'stroke-width="1.6"/>'
            f'<polygon points="{x:.1f},{y - 46:.1f} {x + 22:.1f},{y - 39:.1f} {x:.1f},{y - 32:.1f}" '
            f'fill="{FLAG}"/>'
        )

    def label(self, x, y, text, css_class="", centred=False):
        width = len(text) * 7.3
        left = x - width / 2 if centred else x
        self.extent += [(left, y - 10), (left + width, y + 2)]
        anchor = ' text-anchor="middle"' if centred else ""
        named = f' class="{css_class}"' if css_class else ""
        self.parts.append(
            f'<text{named} x="{x:.1f}" y="{y:.1f}"{anchor} {FONT} fill="{LINE}">{text}</text>'
        )

    def svg(self, description):
        xs = [point[0] for point in self.extent]
        ys = [point[1] for point in self.extent]
        pad = 22
        box = f"{min(xs) - pad:.0f} {min(ys) - pad:.0f} {max(xs) - min(xs) + 2 * pad:.0f} {max(ys) - min(ys) + 2 * pad:.0f}"
        return (
            f'<svg role="img" aria-label="{description}" viewBox="{box}" '
            f'class="size-full">{"".join(self.parts)}</svg>\n'
        )


def add_shot(
    figure,
    sheet,
    name,
    ball,
    height,
    drag_keys,
    press,
    release,
    target,
    arrive,
    seconds,
    sinks=False,
    cancelled=False,
):
    """Adds a ball with its shot HUD, animated through one drag and release.

    drag_keys: (loop position, (drag direction in degrees, drag length)) on the ground.
    press, release, arrive: loop positions of the press, the release and the ball's stop.

    Every part of the HUD lies in the ground plane and turns with one angle, the drag
    direction, so the dot, line, arrow, arc and pointer cannot drift apart. After the release
    the dot runs back to the ball while the HUD fades; the ball rolls once the dot reaches it.
    A cancelled shot (released inside the circle) only fades.
    """
    centre_x, centre_y = project(ball[0], ball[1], height)
    centre = (centre_x, centre_y - BALL_RADIUS)
    snap = 0.055  # how long the dot takes to run back, as a part of the loop
    contact = release + snap
    rest_from = release + 0.2  # the pointer waits here before going back to the start
    first_angle = drag_keys[0][1][0]
    last_angle, last_drag = drag_keys[-1][1]
    pointer_start = -0.9  # the pointer comes in from the far side of the ball

    def back_to_start(u):
        return smooth(min(1.0, (u - rest_from) / (0.97 - rest_from)))

    def angle(u):
        if u < rest_from:
            return keyed(drag_keys, u)[0]
        return last_angle + (first_angle - last_angle) * back_to_start(u)

    def drag(u):
        return keyed(drag_keys, u)[1] if press <= u < release else None

    def dot(u):
        length = drag(u)
        if length is not None:
            return min(length, MAX_POWER_DRAG)  # pulling further adds no power (SHOT-04)
        if not cancelled and release <= u < contact:
            t = (u - release) / snap
            return last_drag * (1 - t * t)
        return 0.0

    def shown_drag(u):
        """The drag the arrow and the arc show: kept at its last value while they fade."""
        length = drag(u)
        if length is not None:
            return length
        return last_drag if release <= u < contact else 0.0

    def hud_opacity(u):
        if press <= u < release:
            return 1.0
        if release <= u < contact:
            return 1 - (u - release) / snap
        return 0.0

    def dot_opacity(u):
        if cancelled:
            return hud_opacity(u)
        return 1.0 if press <= u < contact else 0.0

    def power(u):
        length = shown_drag(u)
        return max(0.0, min(1.0, (length - CANCEL_RADIUS) / (MAX_POWER_DRAG - CANCEL_RADIUS)))

    # The arrow starts on the inner edge of the power arc, and its tip mirrors the dot: as far
    # from the ball, on the other side, and no further than the max-power distance.
    arrow_start = CANCEL_RADIUS - ARC_WIDTH / 2

    def arrow_tip(u):
        return min(max(shown_drag(u), arrow_start), MAX_POWER_DRAG)

    def head_scale(u):
        """An arrow shorter than its head shrinks the head with it."""
        return min(1.0, (arrow_tip(u) - arrow_start) / HEAD_LENGTH)

    def arrow_opacity(u):
        return 1.0 if shown_drag(u) > CANCEL_RADIUS else 0.0

    # The arc's start is cut flat along the arrow's far side: that far before the arrow's
    # centre line, as a part of a turn.
    arc_lead = math.asin(ARC_WIDTH / 2 / CANCEL_RADIUS) / math.tau

    def arc_filled(u):
        """How much of the circle the arc covers: a full turn at full power."""
        share = power(u)
        return min(1.0, share + arc_lead) if share > 0 else 0.0

    def pointer(u):
        if u < press:
            return pointer_start * (1 - smooth(u / press))
        length = drag(u)
        if length is not None:
            return length
        if u < rest_from:
            return last_drag
        return last_drag + (pointer_start - last_drag) * back_to_start(u)

    roll = on_screen((target[0] - ball[0], target[1] - ball[1]))

    def ball_place(u):
        if cancelled or u < contact:
            return (0.0, 0.0, 1.0)
        if u > 0.96:  # back on the tee for the next loop
            return (0.0, 0.0, (u - 0.96) / 0.04)
        travelled = 1 - (1 - (u - contact) / (arrive - contact)) ** 3 if u < arrive else 1.0
        opacity = 1.0
        if sinks and u > arrive:
            opacity = max(0.0, 1 - (u - arrive) / 0.04)
        if u > 0.92:
            opacity = min(opacity, max(0.0, 1 - (u - 0.92) / 0.03))
        return (roll[0] * travelled, roll[1] * travelled, opacity)

    def track(part, sample, style, tolerance):
        return sheet.track(f"{name}-{part}", seconds, sample, style, tolerance)

    radius = CANCEL_RADIUS
    turn = track("turn", lambda u: (angle(u),), lambda a: f"transform:rotate({a:.2f}deg)", (0.04,))
    unturn = track(
        "unturn", lambda u: (-angle(u),), lambda a: f"transform:rotate({a:.2f}deg)", (0.04,)
    )
    hud = track("hud", lambda u: (hud_opacity(u),), lambda o: f"opacity:{o:.3f}", (0.004,))
    arc = track(
        "arc",
        lambda u: (arc_filled(u),),
        lambda filled: f"stroke-dasharray:{filled:.4f} {1 - filled:.4f}",
        (0.0015,),
    )
    # The arc's growing tip is round: a dot that rides its end.
    arc_tip = track(
        "arc-tip",
        lambda u: (power(u) * 360, 1.0 if power(u) > 0 else 0.0),
        lambda turned, o: f"opacity:{o:.2f};transform:rotate({turned:.2f}deg)",
        (0.3, 0.004),
    )
    shaft = track(
        "shaft",
        lambda u: (
            max(0.0, arrow_tip(u) - HEAD_LENGTH * head_scale(u) - arrow_start),
            arrow_opacity(u),
        ),
        lambda length, o: (
            f"opacity:{o:.2f};transform:translate({arrow_start:.4f}px,0px) scaleX({length:.4f})"
        ),
        (0.003, 0.004),
    )
    head = track(
        "head",
        lambda u: (arrow_tip(u), head_scale(u), arrow_opacity(u)),
        lambda x, scale, o: f"opacity:{o:.2f};transform:translate({x:.4f}px,0px) scale({scale:.4f})",
        (0.003, 0.004, 0.004),
    )
    line = track(
        "line",
        lambda u: (max(0.0, dot(u) - radius),),
        lambda length: f"transform:translate({radius}px,0px) scaleX({length:.4f})",
        (0.003,),
    )
    dot_class = track(
        "dot",
        lambda u: (dot(u), dot_opacity(u)),
        lambda x, o: f"opacity:{o:.2f};transform:translate({x:.4f}px,0px)",
        (0.003, 0.004),
    )
    pointer_class = track(
        "pointer", lambda u: (pointer(u),), lambda x: f"transform:translate({x:.4f}px,0px)", (0.003,)
    )
    ball_class = track(
        "ball",
        ball_place,
        lambda x, y, o: f"opacity:{o:.2f};transform:translate({x:.2f}px,{y:.2f}px)",
        (0.05, 0.05, 0.004),
    )
    circle_class = ""
    if cancelled:
        # The cancel circle thickens while the drag is inside it.
        inside = track(
            "circle",
            lambda u: (1.0 if (drag(u) is not None and drag(u) < radius) else 0.0,),
            lambda on: f"stroke-width:{1.2 + 1.8 * on:.2f}px",
            (0.01,),
        )
        circle_class = f' class="{inside}"'

    thin = 'vector-effect="non-scaling-stroke"'
    # The arc is drawn 1000 times too big and scaled down: browsers measure a circle this small
    # too roughly, and its dashes would start off the arrow's base.
    figure.parts.append(
        f"""<g transform="translate({centre[0]:.1f},{centre[1]:.1f})">
<g class="{hud}"><ellipse{circle_class} rx="{1.2247 * radius * UNIT:.1f}" ry="{0.7071 * radius * UNIT:.1f}" fill="none" stroke="{LINE}" stroke-width="1.2" stroke-dasharray="3 3"/>
<g transform="{GROUND}"><g class="{turn}">
<line class="{line}" x1="0" y1="0" x2="1" y2="0" stroke="{LINE}" stroke-width="1.2" {thin}/>
<g transform="rotate(180)"><g transform="rotate({-arc_lead * 360:.3f}) scale(0.001)"><circle class="{arc}" r="{radius * 1000:.0f}" fill="none" stroke="{LINE}" stroke-width="{ARC_WIDTH * 1000:.0f}" pathLength="1"/></g>
<g class="{arc_tip}"><circle cx="{radius}" r="{ARC_WIDTH / 2:.4f}" fill="{LINE}"/></g>
<line class="{shaft}" x1="0" y1="0" x2="1" y2="0" stroke="{LINE}" stroke-width="{SHAFT_STROKE}" {thin}/>
<polygon class="{head}" points="0,0 {-HEAD_LENGTH},{-HEAD_WIDTH / 2} {-HEAD_LENGTH},{HEAD_WIDTH / 2}" fill="{LINE}"/></g>
</g></g></g>
<g transform="{GROUND}"><g class="{turn}"><circle class="{dot_class}" r="0.13" fill="{LINE}"/></g></g>
<circle class="{ball_class}" r="{BALL_RADIUS}" fill="{BALL_FILL}" stroke="{LINE}" stroke-width="1.4"/>
<g transform="{GROUND}"><g class="{turn}"><g class="{pointer_class}"><g class="{unturn}"><g transform="{UPRIGHT}">{POINTER}</g></g></g></g></g>
</g>"""
    )
    # Room for everything that moves: the pointer and the arrow's tip, through the loop.
    for k in range(SAMPLES + 1):
        u = k / SAMPLES
        direction = math.radians(angle(u))
        tip = -arrow_tip(u) if arrow_opacity(u) else 0.0
        for along in (pointer(u), tip):
            x, y = on_screen((along * math.cos(direction), along * math.sin(direction)))
            figure.extent += [(centre[0] + x, centre[1] + y), (centre[0] + x + 13, centre[1] + y + 20)]
    return centre


def aim(sheet):
    sheet.still = 0.5  # aimed at the cup, just before the release
    figure = Figure()
    figure.slab(0, 0, 4, 5.2, 0, 0.25)
    cup = (3.1, 1.0)
    ball = (1.6, 3.8)
    figure.flag((cup[0], cup[1], 0.25))
    # The drag that sends the ball to the cup points straight away from it.
    away = math.degrees(math.atan2(ball[1] - cup[1], ball[0] - cup[0])) % 360
    keys = [
        (0.07, (90, 0)),
        (0.20, (90, 1.15)),
        (0.32, (58, 1.25)),
        (0.46, (away, 1.45)),
        (0.55, (away, 1.45)),
    ]
    centre = add_shot(figure, sheet, "bp-aim", ball, 0.25, keys, 0.07, 0.55, cup, 0.86, 9, sinks=True)
    figure.label(centre[0] - 70, centre[1] - 52, "AIM")
    figure.label(centre[0] - 112, centre[1] + 34, "DRAG")
    return figure.svg(
        "Blueprint: dragging back from the ball aims an arrow the opposite way; "
        "on release the ball rolls to the flag"
    )


def power(sheet):
    sheet.still = 0.4  # both drags at their full length
    figure = Figure()
    figure.slab(0, 0, 1.6, 5.6, 0, 0.25)
    figure.slab(2.4, 0, 4.0, 5.6, 0, 0.25)

    def keys(length):
        return [(0.08, (90, 0)), (0.34, (90, length)), (0.46, (90, length))]

    add_shot(figure, sheet, "bp-short", (0.8, 3.7), 0.25, keys(0.85), 0.08, 0.46, (0.8, 2.6), 0.84, 8)
    add_shot(figure, sheet, "bp-long", (3.2, 3.7), 0.25, keys(MAX_POWER_DRAG), 0.08, 0.46, (3.2, 0.5), 0.84, 8)
    short_end = project(0.8, 5.6)
    long_end = project(3.2, 5.6)
    figure.label(short_end[0] - 58, short_end[1] + 30, "SHORT DRAG")
    figure.label(long_end[0] - 20, long_end[1] + 38, "LONG DRAG")
    return figure.svg(
        "Blueprint: two balls, a short drag and a long drag; "
        "the long drag sends its ball much further"
    )


def cancel(sheet):
    sheet.still = 0.58  # the drag back inside the ring
    figure = Figure()
    figure.slab(0, 0, 2.4, 5, 0, 0.25)
    ball = (1.2, 2.9)
    keys = [(0.08, (90, 0)), (0.3, (90, 1.5)), (0.52, (90, 0.2)), (0.64, (90, 0.2))]
    centre = add_shot(
        figure, sheet, "bp-cancel", ball, 0.25, keys, 0.08, 0.64, ball, 0.8, 7, cancelled=True
    )
    figure.parts.append(
        f'<line x1="{centre[0] + 16:.1f}" y1="{centre[1] + 8:.1f}" x2="{centre[0] + 56:.1f}" '
        f'y2="{centre[1] + 46:.1f}" stroke="{LINE}" stroke-width="1"/>'
    )
    figure.label(centre[0] + 60, centre[1] + 54, "CANCEL RING")
    no_shot = sheet.steps("bp-cancel-note", 7, lambda u: f"opacity:{1 if 0.64 <= u < 0.9 else 0}")
    figure.label(centre[0] + 60, centre[1] + 72, "NO SHOT", no_shot)
    return figure.svg(
        "Blueprint: the drag comes back inside the ring around the ball; "
        "on release the ball does not move"
    )


def rotate(sheet):
    """A small stepped hole that turns a quarter turn and back, drawn every 10 degrees."""
    sheet.still = 0.3  # mid-drag, the hole partly turned
    figure = Figure()
    size = 1.5
    cells = [(0, 0, 1.7, False), (1, 0, 1.1, False), (1, 1, 0.5, True)]  # x, y, height, has cup
    pivot = (size, size)
    step = 10
    seconds = 9
    turn_keys = [(0, (0,)), (0.24, (0,)), (0.46, (90,)), (0.62, (90,)), (0.84, (0,)), (1, (0,))]

    def frame_shown(u):
        return round(keyed(turn_keys, u)[0] / step) * step

    for degrees in range(0, 91, step):
        cos_a = math.cos(math.radians(degrees))
        sin_a = math.sin(math.radians(degrees))

        def turned(x, y):
            dx, dy = x - pivot[0], y - pivot[1]
            return (pivot[0] + dx * cos_a - dy * sin_a, pivot[1] + dx * sin_a + dy * cos_a)

        frame = sheet.steps(
            f"bp-rotate-{degrees}",
            seconds,
            lambda u, degrees=degrees: f"opacity:{1 if frame_shown(u) == degrees else 0}",
        )
        figure.parts.append(f'<g class="{frame}">')
        blocks = []
        for cell_x, cell_y, top, has_cup in cells:
            corners = [
                turned(cell_x * size, cell_y * size),
                turned((cell_x + 1) * size, cell_y * size),
                turned((cell_x + 1) * size, (cell_y + 1) * size),
                turned(cell_x * size, (cell_y + 1) * size),
            ]
            middle = turned((cell_x + 0.5) * size, (cell_y + 0.5) * size)
            blocks.append((middle[0] + middle[1], corners, top, has_cup, middle))
        for _, corners, top, has_cup, middle in sorted(blocks):  # far blocks first
            for i in range(4):
                a, b = corners[i], corners[(i + 1) % 4]
                faces_viewer = (a[0] + b[0]) / 2 - middle[0] + (a[1] + b[1]) / 2 - middle[1] > 1e-6
                if faces_viewer:
                    figure.face([(a[0], a[1], top), (b[0], b[1], top), (b[0], b[1], 0), (a[0], a[1], 0)])
            figure.face([(x, y, top) for x, y in corners])
            if has_cup:
                figure.flag((middle[0], middle[1], top))
        figure.parts.append("</g>")

    centre = project(size, size)
    swipe = 96.0
    start = (centre[0] - swipe / 2, centre[1] + 78)
    end = (start[0] + swipe, start[1])
    pointer_keys = [(0, start), (0.24, start), (0.46, end), (0.62, end), (0.84, start), (1, start)]
    clicks = [0.08, 0.15, 0.5, 0.57]  # two clicks before each drag

    def ripple(u):
        for click in clicks:
            if click <= u < click + 0.06:
                t = (u - click) / 0.06
                return (1 - t, 0.4 + 1.5 * t)
        return (0.0, 0.4)

    pointer = sheet.track(
        "bp-rotate-pointer",
        seconds,
        lambda u: keyed(pointer_keys, u),
        lambda x, y: f"transform:translate({x:.2f}px,{y:.2f}px)",
        (0.05, 0.05),
    )
    ripple_class = sheet.track(
        "bp-rotate-click",
        seconds,
        ripple,
        lambda o, scale: f"opacity:{o:.2f};transform:scale({scale:.2f})",
        (0.004, 0.004),
    )
    pressed = sheet.steps(
        "bp-rotate-press",
        seconds,
        lambda u: f"opacity:{1 if (0.2 <= u < 0.48 or 0.6 <= u < 0.86) else 0}",
    )
    figure.parts.append(
        f'<path d="M {start[0]:.1f} {start[1]:.1f} H {end[0]:.1f}" stroke="{LINE}" '
        'stroke-width="1.2" stroke-dasharray="3 4" fill="none"/>'
        f'<g class="{pointer}"><circle class="{ripple_class}" r="11" fill="none" stroke="{LINE}" '
        f'stroke-width="1.4"/><circle class="{pressed}" r="4.2" fill="{LINE}"/>{POINTER}</g>'
    )
    figure.extent += [(start[0] - 14, start[1] - 14), (end[0] + 16, end[1] + 24)]
    # Keep the hole in the middle of the frame, whatever sticks out on one side.
    half = max(abs(x - centre[0]) for x, _ in figure.extent)
    figure.extent += [(centre[0] - half, centre[1]), (centre[0] + half, centre[1])]
    figure.label(centre[0], start[1] + 44, "DOUBLE CLICK + DRAG", centred=True)
    return figure.svg("Blueprint: a double click and a drag turn the hole a quarter turn, and back")


def main():
    if len(sys.argv) != 2:
        print("usage: tools/web_blueprints.py <out dir>", file=sys.stderr)
        return 2
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    sheet = Sheet()
    for name, draw in (("aim", aim), ("power", power), ("cancel", cancel), ("rotate", rotate)):
        (out / f"{name}.svg").write_text(draw(sheet), encoding="utf-8")
    (out / "blueprints.css").write_text(sheet.css(), encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
