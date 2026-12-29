// The manual drawn as a real notebook with three.js: a wire-bound pad lying on the desk, whose
// pages bend as they turn over the wire, and which leans toward the pointer. On a phone it is
// the same notebook, smaller, drawn over the whole screen while the manual is up.
// The notebook in the page (#notebook, built from HTML) stays where it is, unseen: it still takes
// the clicks, the swipes and the keyboard, and screen readers read it. This file only draws what
// it says: the text and the blueprints are read from it, and manual.js reports every page turn.
// The author's card is drawn the same way: a stiff card under the notebook that slips out, and
// flips to the front when its own element (#card) is opened.
// Where WebGL is missing, the page's own notebook and card show instead.
import {
	AdditiveBlending,
	AmbientLight,
	BackSide,
	BoxGeometry,
	BufferAttribute,
	BufferGeometry,
	CanvasTexture,
	ConeGeometry,
	CylinderGeometry,
	DirectionalLight,
	DoubleSide,
	Euler,
	ExtrudeGeometry,
	FrontSide,
	Group,
	LinearFilter,
	Mesh,
	MeshBasicMaterial,
	MeshLambertMaterial,
	NearestFilter,
	PCFSoftShadowMap,
	PerspectiveCamera,
	PlaneGeometry,
	Quaternion,
	RepeatWrapping,
	Scene,
	Shape,
	ShadowMaterial,
	SRGBColorSpace,
	TorusGeometry,
	Vector2,
	Vector3,
	WebGLRenderer,
} from 'three';
import { onLanguageChange } from './language.js';

// ---- Sizes, in the scene's units: one is 100 design pixels (see --u in theme.css). The wire
// runs along z = 0; the pages lie below it (toward +z), centred on x = 0. ----
const PAGE_WIDTH = 3.76;
const PAGE_HEIGHT = 5.28;
const HINGE = 0.07; // from the wire's axis to the top edge of a page
const STACK = 0.16; // the block of pages
const SHEET = 0.012; // from one loose page to the next
const COLUMNS = 48; // quads down a page: enough for a smooth bend
const TAB_SHOWN = 0.36; // how far a tab sticks out past the page's left edge
const TAB_HIDDEN = 0.3; // and how far it reaches under the page
const TAB_HEIGHT = 1.08;
const TAB_FIRST = 0.7; // from the top of the page to the first tab
const TAB_STEP = 1.18;
const TAB_OUT = 0.08; // the current page's tab sticks out this much more
const RING_FIRST = 0.33; // from the page's left edge to the first pair of wires
const RING_STEP = 0.3;
const RING_COUNT = 11;
// Where the page's centre sits from the desk's centre, as in shell.html (18 and -32 design pixels).
const OFFSET_X = 0.18;
const OFFSET_Z = -0.32;
const REST_TURN = -0.021; // the notebook lies a touch askew
const TURN_SECONDS = 0.75;
const TILT = 0.28; // how far the view leans back from straight above, in radians
// Each sheet lies a little askew, as in a real notebook: its turn about the page's middle.
const ASKEW = [0.004, -0.007, 0.006, -0.004];
// How the free corner of a sticker or a tab peels, as the game's stickers do (PaperLookConfig):
// under the pointer it goes down to this share, pressed or chosen it lies flat.
const PEEL_HOVERED = 0.5;
const PEEL_RATE = 24;
const PEEL_DAMPING = 0.7;
const PEEL_STUCK = 0.05; // with less than this left it counts as stuck down
const STICKER_PEEL = { reach: 0.17, height: 0.075 };
const TAB_PEEL = { across: 0.34, down: 0.5, height: 0.26 };
const PEEL_CREASE = 0.22; // how much darker the hollow of a bend is
const SUN_SLANT = 0.425; // how far a shadow falls to the left and down for each unit of height
const SHADOW_OFF = { left: 0.6, down: 1.1 }; // how far a flat sticker's shadow lies off it, in design pixels
const TURN_STAGGER = 0.14; // between two pages that turn together
const SHADOW = 0.3; // the desk's share of the notebook's shadow
const LIFT = 0.1; // how far the notebook floats above the desk once it has come to rest
// The author's card: 343 by 217 design pixels, as in shell.html.
const CARD_WIDTH = 3.43;
const CARD_HEIGHT = 2.17;
const CARD_THICK = 0.05;
const CARD_CORNER = 0.1;
// Its centre from the desk's centre, put away under the notebook's foot (and its turn there), and
// brought out over the middle of the desk.
const CARD_AWAY = { x: 0.175, z: 1.675, turn: 0.017 };
const CARD_OUT = { x: 0, z: 0, turn: REST_TURN }; // out, it lies as the notebook does at rest
const PENCIL_FACE = 0.5; // how the pencil lies: a yellow face and a black one toward the reader
const PENCIL_DIP = 0.3; // how far an end dips, and how far it rolls, to the view's lean
const PENCIL_ROLL = 5;
const COUNTER = 2; // how hard a thing leans against the view: 2 mirrors the view's own lean
const CARD_PEEK = 0.14; // under the pointer the card comes this much further out
const BOOK_PEEK = 0.1; // and the notebook draws back this much
const CARD_SECONDS = 1.35; // from put away to out, and back
const CARD_CLEAR = 1.1; // how far the card slides down to come out from under the notebook
const BOOK_CLEAR = 0.8; // and how far the notebook moves up to let it out

// ---- Page art, in pixels of a page's texture: three to a design pixel ----
const PX = 3;
const DOT_STEP = 16 * PX; // the dotted paper's grid, as in the page's own (`paper-grain`)
const TEXTURE_WIDTH = PAGE_WIDTH * 100 * PX;
const TEXTURE_HEIGHT = PAGE_HEIGHT * 100 * PX;
const MARGIN = 34 * PX;
const TEXT_BOTTOM = TEXTURE_HEIGHT - 20 * PX;
const FIGURE_WIDTH = 100 * PX;
const FIGURE_HEIGHT = (FIGURE_WIDTH * 2) / 3;
// Text sizes to try, largest first, until a section fits its page.
const TEXT_SCALES = [1, 0.94, 0.88, 0.82, 0.76];
const DISPLAY = '"Josefin Sans"';
const TYPED = '"IBM Plex Mono"';
const HAND = 'Gochi Hand';

// The palette of theme.css, for what is painted on a canvas or lit in the scene.
const COLOUR = {
	sky: '#3a3647',
	ink: '#26232e',
	rule: 'rgba(38,35,46,.18)',
	paper: '#f8f4e9',
	paperUnder: '#e9e3d3',
	punch: '#2b2733',
	cover: '#c8475c',
	coverBack: '#b23d51',
	blueprint: '#2747a6',
	blueprintPaper: '#edf2fb',
	wire: '#c9ccd3',
	card: '#b9c76a',
	cardEdge: '#a3b157',
	cardSoft: '#55603a',
	avatar: '#dfe6b4',
	ball: '#f4f3f8',
	dimple: '#bdb9cc',
	flag: '#f2542d',
	tabs: ['#b9c76a', '#f1dc6b', '#f0a384', '#b9aee6'],
};

const body = document.body;
const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
const wideLayout = window.matchMedia('(min-width: 64rem)');

export function startNotebook() {
	const canvas = document.getElementById('notebook-canvas');
	let renderer = null;
	try {
		renderer = new WebGLRenderer({ canvas, antialias: true, alpha: true });
	} catch (error) {
		// No WebGL: the page's own notebook stays.
		console.warn('The 3D notebook needs WebGL; showing the page\'s own.', error);
		return;
	}
	// Anything that stops the notebook from drawing brings the page's own back.
	let stopped = false;
	function giveUp(error) {
		if (stopped) {
			return;
		}
		stopped = true;
		console.error(error);
		renderer.setAnimationLoop(null);
		renderer.dispose();
		delete body.dataset.notebook;
	}
	start(renderer, canvas).then(function () {
		if (stopped) {
			renderer.setAnimationLoop(null); // given up while it was still being built
		} else {
			body.dataset.notebook = '';
		}
	}, giveUp);
	// The browser can take the drawing context away (the game has its own on the same page). If
	// it does not hand it back shortly, the page's own notebook returns.
	let lost = 0;
	canvas.addEventListener('webglcontextlost', function (event) {
		event.preventDefault(); // asks the browser to restore it
		lost = window.setTimeout(() => giveUp(new Error('The notebook lost its WebGL context.')), 3000);
	});
	canvas.addEventListener('webglcontextrestored', function () {
		window.clearTimeout(lost);
		canvas.dispatchEvent(new Event('redraw'));
	});
}

// ---- The manual's text ----

function textOf(element) {
	// "2.1&nbsp; Aim" keeps its wide gap; line breaks and indentation in the markup do not count.
	return element.textContent
		.replace(/[ \t\n]+/g, ' ')
		.replace(/\u00a0/g, ' ')
		.trim();
}

// One page per section: its heading, its loose paragraphs, and its numbered entries, each with
// the blueprint drawn beside it when it has one.
function readManual(manual) {
	return Array.from(manual.querySelectorAll('[data-page]'), function (section) {
		const [number, title] = Array.from(section.querySelectorAll('h2 span'), textOf);
		const entries = Array.from(section.querySelectorAll('h3'), function (heading) {
			const box = heading.closest('li, details') || heading.parentElement;
			const paragraphs = box.querySelectorAll('p');
			return {
				box,
				title: textOf(heading).toUpperCase(),
				text: textOf(paragraphs[paragraphs.length - 1]),
				drawing: box.querySelector('svg'),
			};
		});
		const paragraphs = Array.from(section.querySelectorAll('p')).filter(
			(paragraph) => !entries.some((entry) => entry.box.contains(paragraph))
		);
		return {
			heading: `${number}  ${title.toUpperCase()}`,
			lead: paragraphs.filter((paragraph) => 'lead' in paragraph.dataset).map(textOf),
			paragraphs: paragraphs.filter((paragraph) => !('lead' in paragraph.dataset)).map(textOf),
			entries,
		};
	});
}

// ---- The blueprints ----
// A blueprint is an SVG animated by the page's styles. A canvas cannot draw it as it moves, so
// each one is copied with its own animation rules, paused at a chosen moment of its loop, and
// loaded as a picture: once for the page, then again and again while the page is in view.

const PAUSED_AT = 'animation-delay:-0s';

const blueprintsRead = new Map();
function readBlueprint(drawing) {
	// A drawing is the same in every language: only less motion asks for another reading.
	const key = reducedMotion.matches;
	const known = blueprintsRead.get(drawing);
	if (known && known.key === key) {
		return known.blueprint;
	}
	const blueprint = parseBlueprint(drawing);
	blueprintsRead.set(drawing, { key, blueprint });
	return blueprint;
}

function parseBlueprint(drawing) {
	const names = new Set();
	for (const element of drawing.querySelectorAll('[class]')) {
		for (const name of element.classList) {
			names.add(name);
		}
	}
	const named = (rule) => rule instanceof CSSStyleRule && names.has(rule.selectorText.slice(1));
	let rules = '';
	let stills = '';
	let seconds = 0;
	for (const sheet of document.styleSheets) {
		let list = [];
		try {
			list = sheet.cssRules;
		} catch {
			continue; // a style sheet from another site: not ours to read
		}
		for (const rule of list) {
			if (named(rule)) {
				rules += rule.cssText;
				seconds = Math.max(seconds, parseFloat(rule.style.animationDuration) || 0);
			} else if (rule instanceof CSSKeyframesRule && names.has(rule.name)) {
				rules += rule.cssText;
			} else if (rule instanceof CSSMediaRule && rule.conditionText.includes('prefers-reduced-motion')) {
				// The still drawing the page shows to whoever asked for less motion.
				stills += Array.from(rule.cssRules).filter(named).map((still) => still.cssText).join('');
			}
		}
	}
	const copy = drawing.cloneNode(true);
	const [, , width, height] = copy.getAttribute('viewBox').split(' ').map(Number);
	copy.removeAttribute('class');
	copy.setAttribute('width', width * 3);
	copy.setAttribute('height', height * 3);
	const style = document.createElementNS('http://www.w3.org/2000/svg', 'style');
	const pause = `*{animation-play-state:paused!important;${PAUSED_AT}!important}`;
	style.textContent = reducedMotion.matches ? rules + stills : rules + pause;
	copy.prepend(style);
	// As a data URL, in two halves around the moment it is paused at: only that changes from one
	// picture to the next, so the long text is encoded once. (A data URL, not a blob: some
	// browsers refuse to hand a canvas drawn from an SVG blob to WebGL.)
	const [before, after = ''] = new XMLSerializer().serializeToString(copy).split(PAUSED_AT);
	return {
		before: `data:image/svg+xml;charset=utf-8,${encodeURIComponent(before)}`,
		after: encodeURIComponent(after),
		still: reducedMotion.matches,
		seconds,
	};
}

// The blueprint as a picture, the given number of seconds into its loop.
function loadBlueprint(blueprint, seconds) {
	const moment = blueprint.still ? '' : encodeURIComponent(`animation-delay:-${seconds.toFixed(3)}s`);
	return new Promise(function (resolve) {
		const picture = new Image();
		picture.onload = () => resolve(picture);
		picture.onerror = () => resolve(null);
		picture.src = blueprint.before + moment + blueprint.after;
	});
}

// The stickers in the page's top corners: the languages (#languages), and on a phone the one that
// puts the notebook away (#close-manual). Each is a piece of its own, so its corner can peel.
const LANGUAGES = { x: 248, y: 18 }; // the first one on a page, in design pixels
const CLOSE = { x: 32, y: 18 };
const STICKER = { width: 32, height: 40, radius: 12.5 }; // the room of each, and of its disc
const MARK_ROOM = 10; // the ring reaches this far out of it

// The pencilled ring round the language in use, which is drawn on the paper under its sticker.
function loadMark() {
	const buttons = Array.from(document.querySelectorAll('#languages [data-language]'));
	const index = buttons.findIndex((button) => button.getAttribute('aria-pressed') === 'true');
	if (index < 0) {
		return Promise.resolve(null);
	}
	const drawing = sized(buttons[index].querySelector('svg'));
	drawing.querySelector('[data-flag]').remove();
	drawing.setAttribute('x', MARK_ROOM);
	drawing.setAttribute('y', MARK_ROOM);
	const box = {
		x: LANGUAGES.x + index * STICKER.width - MARK_ROOM,
		y: LANGUAGES.y - MARK_ROOM,
		width: STICKER.width + 2 * MARK_ROOM,
		height: STICKER.height + 2 * MARK_ROOM,
	};
	return loadStickers(box, drawing.outerHTML).then((picture) => picture && { picture, ...box });
}

// A sticker's picture without its ring and its shadow, which are not on it.
function loadSticker(button) {
	const drawing = sized(button.querySelector('svg'));
	drawing.querySelector('[data-mark]')?.remove();
	drawing.querySelector('[data-shadow]').remove();
	return loadStickers(STICKER, drawing.outerHTML, 2);
}

// A copy of a sticker's drawing that fills its room.
function sized(drawing) {
	const copy = drawing.cloneNode(true);
	for (const [name, value] of Object.entries({ width: STICKER.width, height: STICKER.height, overflow: 'visible' })) {
		copy.setAttribute(name, value);
	}
	return copy;
}

// The page's sticker drawings as one picture the size of `box`, with the pencil set they share.
function loadStickers(box, drawings, sharper = 1) {
	const set = document.getElementById('pencil-set').innerHTML;
	const picture =
		`<svg xmlns="http://www.w3.org/2000/svg" width="${box.width * PX * sharper}" height="${box.height * PX * sharper}" ` +
		`viewBox="0 0 ${box.width} ${box.height}">${set}${drawings}</svg>`;
	return new Promise(function (resolve) {
		const image = new Image();
		image.onload = () => resolve(image);
		image.onerror = () => resolve(null);
		image.src = `data:image/svg+xml,${encodeURIComponent(picture)}`;
	});
}

// ---- Paper and ink, drawn on 2D canvases that become the pages' textures ----

// Paper grain: fine dark and light speckles, and a few short fibres.
const grain = (function () {
	const tile = document.createElement('canvas');
	tile.width = tile.height = 256;
	const context = tile.getContext('2d');
	const pixels = context.createImageData(256, 256);
	for (let i = 0; i < pixels.data.length; i += 4) {
		pixels.data.set(Math.random() < 0.5 ? [60, 60, 60] : [255, 255, 255], i);
		pixels.data[i + 3] = Math.random() * 48;
	}
	context.putImageData(pixels, 0, 0);
	context.strokeStyle = 'rgba(90,80,110,.1)';
	context.lineWidth = 1;
	for (let fibre = 0; fibre < 26; fibre++) {
		const x = Math.random() * 256;
		const y = Math.random() * 256;
		const angle = Math.random() * 7;
		context.beginPath();
		context.moveTo(x, y);
		context.lineTo(x + Math.cos(angle) * 9, y + Math.sin(angle) * 9);
		context.stroke();
	}
	return tile;
})();

function drawPaper(context) {
	context.fillStyle = COLOUR.paper;
	context.fillRect(0, 0, TEXTURE_WIDTH, TEXTURE_HEIGHT);
	context.fillStyle = context.createPattern(grain, 'repeat');
	context.fillRect(0, 0, TEXTURE_WIDTH, TEXTURE_HEIGHT);
	// Light from the top left: bright there, cooler at the far corner.
	const light = context.createLinearGradient(0, 0, TEXTURE_WIDTH, TEXTURE_HEIGHT);
	light.addColorStop(0, 'rgba(255,255,255,.3)');
	light.addColorStop(0.5, 'rgba(255,255,255,0)');
	light.addColorStop(1, 'rgba(84,74,120,.07)');
	context.fillStyle = light;
	context.fillRect(0, 0, TEXTURE_WIDTH, TEXTURE_HEIGHT);
	// The page dips a little toward the wire.
	const dip = context.createLinearGradient(0, 0, 0, 34 * PX);
	dip.addColorStop(0, 'rgba(58,54,71,.08)');
	dip.addColorStop(1, 'rgba(58,54,71,0)');
	context.fillStyle = dip;
	context.fillRect(0, 0, TEXTURE_WIDTH, 34 * PX);
	// And its edges are a little worn and darker.
	const worn = 28 * PX;
	for (const [x0, y0, x1, y1] of [
		[0, 0, worn, 0],
		[TEXTURE_WIDTH, 0, TEXTURE_WIDTH - worn, 0],
		[0, TEXTURE_HEIGHT, 0, TEXTURE_HEIGHT - worn],
	]) {
		const edge = context.createLinearGradient(x0, y0, x1, y1);
		edge.addColorStop(0, 'rgba(120,100,60,.07)');
		edge.addColorStop(1, 'rgba(120,100,60,0)');
		context.fillStyle = edge;
		context.fillRect(0, 0, TEXTURE_WIDTH, TEXTURE_HEIGHT);
	}
	// Dotted paper.
	context.fillStyle = 'rgba(58,54,71,.2)';
	for (let y = DOT_STEP; y < TEXTURE_HEIGHT; y += DOT_STEP) {
		for (let x = DOT_STEP; x < TEXTURE_WIDTH; x += DOT_STEP) {
			context.beginPath();
			context.arc(x, y, 0.8 * PX, 0, Math.PI * 2);
			context.fill();
		}
	}
}

// The holes the wire goes through, cut out of the page along its top.
function punchHoles(context) {
	const y = 14 * PX;
	for (let ring = 0; ring < RING_COUNT; ring++) {
		const x = (RING_FIRST + ring * RING_STEP) * 100 * PX;
		// Round, with the paper pressed in a little around each.
		context.globalCompositeOperation = 'source-over';
		context.fillStyle = 'rgba(58,54,71,.16)';
		context.beginPath();
		context.arc(x, y, 6.6 * PX, 0, Math.PI * 2);
		context.fill();
		context.globalCompositeOperation = 'destination-out';
		context.fillStyle = '#000';
		context.beginPath();
		context.arc(x, y, 5 * PX, 0, Math.PI * 2);
		context.fill();
	}
	context.globalCompositeOperation = 'source-over';
}

// The bare paper, drawn once: every sheet starts as a copy of it.
let bareSheet = null;
function paper() {
	if (!bareSheet) {
		bareSheet = document.createElement('canvas');
		bareSheet.width = TEXTURE_WIDTH;
		bareSheet.height = TEXTURE_HEIGHT;
		drawPaper(bareSheet.getContext('2d'));
	}
	return bareSheet;
}

function sheetCanvas() {
	const sheet = document.createElement('canvas');
	sheet.width = TEXTURE_WIDTH;
	sheet.height = TEXTURE_HEIGHT;
	const context = sheet.getContext('2d');
	context.beginPath();
	context.roundRect(0, 0, TEXTURE_WIDTH, TEXTURE_HEIGHT, 3 * PX);
	context.clip();
	context.drawImage(paper(), 0, 0);
	return { sheet, context };
}

// Sets the type for what is written next. `spacing` is the letter spacing, in ems.
function setType(context, weight, size, family, spacing = 0) {
	context.font = `${weight} ${size}px ${family}`;
	// Not every browser spaces letters on a canvas: where it cannot, the text is just tighter.
	context.letterSpacing = `${size * spacing}px`;
}

// Writes the text on as many lines as it needs and returns the baseline of the line after.
function writeLines(context, text, x, y, width, lineHeight) {
	let line = '';
	for (const word of text.split(' ')) {
		if (line && context.measureText(line + word).width > width) {
			context.fillText(line.trimEnd(), x, y);
			line = '';
			y += lineHeight;
		}
		line += `${word} `;
	}
	context.fillText(line.trimEnd(), x, y);
	return y + lineHeight;
}

function drawRule(context, y, colour = COLOUR.rule) {
	context.fillStyle = colour;
	context.fillRect(MARGIN, y, TEXTURE_WIDTH - 2 * MARGIN, PX);
	context.fillStyle = COLOUR.ink;
}

function drawFigure(context, picture, x, y) {
	context.fillStyle = COLOUR.blueprintPaper;
	context.fillRect(x, y, FIGURE_WIDTH, FIGURE_HEIGHT);
	// Squared paper.
	context.strokeStyle = 'rgba(39,71,166,.14)';
	context.lineWidth = 1;
	context.beginPath();
	for (let column = x; column < x + FIGURE_WIDTH; column += 6 * PX) {
		context.moveTo(column, y);
		context.lineTo(column, y + FIGURE_HEIGHT);
	}
	for (let row = y; row < y + FIGURE_HEIGHT; row += 6 * PX) {
		context.moveTo(x, row);
		context.lineTo(x + FIGURE_WIDTH, row);
	}
	context.stroke();
	if (picture) {
		// As large as fits, in the middle, and never stretched: a drawing taller than the frame
		// keeps its shape, as it does in the page's own notebook.
		const room = { width: FIGURE_WIDTH - 2 * PX, height: FIGURE_HEIGHT - 2 * PX };
		const fit = Math.min(room.width / picture.width, room.height / picture.height);
		const width = picture.width * fit;
		const height = picture.height * fit;
		context.drawImage(picture, x + PX + (room.width - width) / 2, y + PX + (room.height - height) / 2, width, height);
	}
	context.strokeStyle = COLOUR.blueprint;
	context.lineWidth = 1.5 * PX;
	context.strokeRect(x, y, FIGURE_WIDTH, FIGURE_HEIGHT);
}

// Draws one section on a sheet with its text at the given scale. Returns the sheet, where its
// figures are, and how far down the text reaches.
function drawPage(page, pictures, scale, mark) {
	const { sheet, context } = sheetCanvas();
	const right = TEXTURE_WIDTH - MARGIN;
	const textWidth = right - MARGIN;
	const size = (pixels) => pixels * PX * scale;
	const figures = [];
	context.textBaseline = 'alphabetic';
	context.fillStyle = COLOUR.ink;
	setType(context, 300, 19 * PX, DISPLAY, 0.2);
	context.fillText(page.heading, MARGIN, 84 * PX);
	drawRule(context, 94 * PX, COLOUR.ink);
	if (mark) {
		context.drawImage(mark.picture, mark.x * PX, mark.y * PX, mark.width * PX, mark.height * PX);
	}

	let y = 116 * PX;
	let bottom = y;
	for (const lead of page.lead) {
		setType(context, 400, size(13), DISPLAY, 0.02);
		bottom = writeLines(context, lead, MARGIN, y, textWidth, size(17)) - size(17);
		y = bottom + size(22);
	}
	for (const paragraph of page.paragraphs) {
		setType(context, 400, size(10), TYPED);
		bottom = writeLines(context, paragraph, MARGIN, y, textWidth, size(16)) - size(16);
		y = bottom + size(24);
	}
	page.entries.forEach(function (entry, index) {
		if (index > 0 || page.paragraphs.length > 0) {
			drawRule(context, y - size(12));
		}
		setType(context, 400, size(11), DISPLAY, 0.2);
		if (entry.drawing) {
			// A blueprint with its text beside it, on alternating sides down the page.
			const onRight = index % 2 === 1;
			const figureX = onRight ? right - FIGURE_WIDTH : MARGIN;
			const textX = onRight ? MARGIN : MARGIN + FIGURE_WIDTH + 16 * PX;
			const beside = textWidth - FIGURE_WIDTH - 16 * PX;
			figures.push({ x: figureX, y });
			drawFigure(context, pictures[figures.length - 1], figureX, y);
			context.fillStyle = COLOUR.ink;
			context.fillText(entry.title, textX, y + size(12));
			setType(context, 400, size(10), TYPED);
			const textEnd = writeLines(context, entry.text, textX, y + size(30), beside, size(15.5));
			bottom = Math.max(y + FIGURE_HEIGHT, textEnd - size(15.5));
			y = bottom + size(24);
		} else {
			context.fillText(entry.title, MARGIN, y + size(8));
			setType(context, 400, size(10), TYPED);
			bottom = writeLines(context, entry.text, MARGIN, y + size(27), textWidth, size(15.5)) - size(15.5);
			y = bottom + size(26);
		}
	});
	punchHoles(context);
	return { sheet, context, figures, bottom };
}

// The section drawn at the largest text size that fits its page.
function fitPage(page, pictures, mark) {
	let drawn = null;
	for (const scale of TEXT_SCALES) {
		drawn = drawPage(page, pictures, scale, mark);
		if (drawn.bottom <= TEXT_BOTTOM) {
			return drawn;
		}
	}
	console.warn(`The manual's section "${page.heading}" is too long for its notebook page: shorten it.`);
	return drawn;
}

function drawBlankSide() {
	const { sheet, context } = sheetCanvas();
	punchHoles(context);
	return sheet;
}

// An index tab: coloured paper with the section's name written up its length by hand.
function drawTab(context, label, colour) {
	const width = (TAB_SHOWN + TAB_HIDDEN) * 100 * PX;
	const height = TAB_HEIGHT * 100 * PX;
	context.clearRect(0, 0, width, height);
	context.fillStyle = colour;
	context.beginPath();
	context.roundRect(0, 0, width + 20, height, 3 * PX);
	context.fill();
	context.save();
	context.translate((TAB_SHOWN * 100 * PX) / 2 + 6 * PX, height / 2);
	context.rotate(-Math.PI / 2);
	context.fillStyle = COLOUR.ink;
	context.textAlign = 'center';
	setType(context, 400, 18 * PX, HAND);
	context.fillText(label, 0, 0);
	context.restore();
}

// ---- The author's card: painted from its element in the page ----

const CARD_PX = 4; // texture pixels to a design pixel

function cardCanvas() {
	const face = document.createElement('canvas');
	face.width = CARD_WIDTH * 100 * CARD_PX;
	face.height = CARD_HEIGHT * 100 * CARD_PX;
	const context = face.getContext('2d');
	context.scale(CARD_PX, CARD_PX);
	context.fillStyle = COLOUR.card;
	context.fillRect(0, 0, 343, 217);
	// The grain keeps its own size: one speck to a texture pixel.
	const specks = context.createPattern(grain, 'repeat');
	specks.setTransform(new DOMMatrix().scale(1 / CARD_PX));
	context.fillStyle = specks;
	context.fillRect(0, 0, 343, 217);
	return { face, context };
}

// Fills (or strokes) the shapes of one of the page's drawings at a place and size on the canvas.
function drawShapes(context, drawing, x, y, width) {
	const [left, top, boxWidth] = drawing.getAttribute('viewBox').split(' ').map(Number);
	const scale = width / boxWidth;
	context.save();
	context.translate(x, y);
	context.scale(scale, scale);
	context.translate(-left, -top);
	for (const shape of drawing.querySelectorAll('path, rect')) {
		const path = new Path2D();
		if (shape.tagName === 'rect') {
			const [rx, ry, w, h, r] = ['x', 'y', 'width', 'height', 'rx'].map((name) => Number(shape.getAttribute(name)));
			path.roundRect(rx, ry, w, h, r);
		} else {
			path.addPath(new Path2D(shape.getAttribute('d')));
		}
		const style = getComputedStyle(shape);
		if (style.fill !== 'none') {
			context.fill(path);
		} else {
			context.lineWidth = parseFloat(style.strokeWidth);
			context.lineJoin = context.lineCap = 'round';
			context.setLineDash(style.strokeDasharray === 'none' ? [] : style.strokeDasharray.split(',').map(parseFloat));
			context.stroke(path);
		}
	}
	context.restore();
}

// The game's name as the page's title writes it: a golf ball for its O and a flag for its F.
// `x` is its left end, or its middle when `centred`.
function drawTitle(context, x, y, size, spacing, centred = false) {
	setType(context, 400, size, DISPLAY, spacing);
	context.textAlign = 'left';
	const gap = size * spacing;
	const ball = size * 0.78;
	const flag = size * 0.46;
	const parts = ['A MINIG', 'L', ' GAME'].map((text) => ({ text, width: context.measureText(text).width }));
	let at = centred ? x - (parts.reduce((sum, part) => sum + part.width, 0) + ball + flag + gap * 2) / 2 : x;
	const ink = context.fillStyle;
	context.fillText(parts[0].text, at, y);
	at += parts[0].width;
	// The ball, with the dimples of the title's own.
	const scale = ball / 24;
	context.save();
	context.translate(at, y + size * 0.04 - ball);
	context.scale(scale, scale);
	context.beginPath();
	context.arc(12, 12, 11.5, 0, Math.PI * 2);
	context.fillStyle = COLOUR.ball;
	context.fill();
	context.clip();
	context.fillStyle = COLOUR.dimple;
	for (const dimple of document.querySelectorAll('#ball-glyph ellipse')) {
		const [cx, cy, rx, ry] = ['cx', 'cy', 'rx', 'ry'].map((name) => Number(dimple.getAttribute(name)));
		const turn = (parseFloat(dimple.getAttribute('transform').slice(7)) * Math.PI) / 180;
		context.beginPath();
		context.ellipse(cx, cy, rx, ry, turn, 0, Math.PI * 2);
		context.fill();
	}
	context.restore();
	at += ball + gap;
	context.fillStyle = ink;
	context.fillText(parts[1].text, at, y);
	at += parts[1].width;
	// The flag: a pole of the text's colour and a pennant.
	const unit = (size * 0.74) / 24;
	context.save();
	context.translate(at, y + size * 0.02 - size * 0.74);
	context.scale(unit, unit);
	context.fillRect(0.55, 0, 1.9, 24);
	context.fillStyle = COLOUR.flag;
	context.fill(new Path2D('M3.2 1L14.5 6.2L3.2 11.4Z'));
	context.restore();
	at += flag + gap;
	context.fillStyle = ink;
	context.fillText(parts[2].text, at, y);
}

// The card's face, laid out as shell.html lays out #card (in design pixels).
function drawCardFace(card) {
	const { face, context } = cardCanvas();
	const say = (key) => textOf(card.querySelector(`[data-i18n="${key}"]`)).toUpperCase();
	const level = card.querySelector('svg');
	const icons = card.querySelectorAll('ul svg');
	// The hole's outline, faint, behind the card's text.
	context.globalAlpha = 0.22;
	context.strokeStyle = COLOUR.cardSoft;
	drawShapes(context, level, 179, -4, 164);
	context.globalAlpha = 1;
	context.textBaseline = 'alphabetic';
	context.fillStyle = COLOUR.ink;
	drawTitle(context, 14, 25, 11, 0.2);
	context.fillStyle = COLOUR.cardSoft;
	setType(context, 400, 7.5, TYPED, 0.08);
	context.textAlign = 'right';
	context.fillText(say('card.club'), 329, 24);
	// The author's picture goes here: until there is one, his initials.
	context.fillStyle = COLOUR.avatar;
	context.beginPath();
	context.roundRect(14, 38, 81, 106, [40.5, 40.5, 0, 0]);
	context.fill();
	context.fillStyle = COLOUR.cardSoft;
	context.textAlign = 'center';
	setType(context, 300, 24, DISPLAY, 0.2);
	context.fillText('AH', 57, 100);
	context.textAlign = 'left';
	setType(context, 400, 7.5, TYPED, 0.08);
	context.fillText(say('card.member'), 111, 46);
	context.fillText(say('card.position'), 111, 82);
	context.fillText(say('card.contact'), 111, 116);
	context.fillStyle = context.strokeStyle = COLOUR.ink;
	setType(context, 400, 15, DISPLAY, 0.12);
	context.fillText(textOf(card.querySelector('#card-name')).toUpperCase(), 111, 66);
	setType(context, 400, 11, DISPLAY, 0.2);
	context.fillText(say('card.role'), 111, 98);
	// Mail first: its drawing is a little larger than the other two.
	icons.forEach((icon, index) => drawShapes(context, icon, 113 + index * 44, 130, index === 0 ? 18 : 16));
	// The foot, the part that peeks out: the game's copyright.
	context.fillStyle = COLOUR.rule;
	context.fillRect(0, 178, 343, 1);
	context.fillStyle = COLOUR.ink;
	setType(context, 400, 9.5, TYPED, 0.12);
	context.fillText(textOf(card.querySelector('#card-foot')).toUpperCase(), 14, 201);
	return face;
}

// Its back: the same card, with the game's name.
function drawCardBack() {
	const { face, context } = cardCanvas();
	context.fillStyle = COLOUR.cardSoft;
	drawTitle(context, 171.5, 114, 15, 0.4, true);
	return face;
}

// The card's shape: a slab with rounded corners, lying flat, its face up. Its three groups take
// the face, the back and the edge, in that order.
function cardGeometry() {
	const w = CARD_WIDTH / 2;
	const h = CARD_HEIGHT / 2;
	const r = CARD_CORNER;
	const outline = new Shape();
	outline.moveTo(-w + r, -h);
	outline.lineTo(w - r, -h);
	outline.quadraticCurveTo(w, -h, w, -h + r);
	outline.lineTo(w, h - r);
	outline.quadraticCurveTo(w, h, w - r, h);
	outline.lineTo(-w + r, h);
	outline.quadraticCurveTo(-w, h, -w, h - r);
	outline.lineTo(-w, -h + r);
	outline.quadraticCurveTo(-w, -h, -w + r, -h);
	const geometry = new ExtrudeGeometry(outline, { depth: CARD_THICK, bevelEnabled: false, curveSegments: 6 });
	// The picture spans the outline; the back's is upside down, so it reads right once the card
	// has turned over its long side.
	const { position, uv } = geometry.attributes;
	for (let index = 0; index < position.count; index++) {
		const v = position.getY(index) / CARD_HEIGHT + 0.5;
		uv.setXY(index, position.getX(index) / CARD_WIDTH + 0.5, position.getZ(index) > 0 ? v : 1 - v);
	}
	// three.js puts both flat sides in one group, the back's triangles first.
	const [flat, edge] = geometry.groups;
	geometry.clearGroups();
	geometry.addGroup(flat.start, flat.count / 2, 1);
	geometry.addGroup(flat.start + flat.count / 2, flat.count / 2, 0);
	geometry.addGroup(edge.start, edge.count, 2);
	geometry.rotateX(-Math.PI / 2);
	return geometry;
}

// A slanted band of light on black, to be added over the card's face.
function drawSheen() {
	const band = document.createElement('canvas');
	band.width = 512;
	band.height = 256;
	const context = band.getContext('2d');
	context.fillStyle = '#000';
	context.fillRect(0, 0, 512, 256);
	context.transform(1, 0, -0.5, 1, 64, 0); // slanted
	// A wide, soft band of the card's own colour, lighter: it reads as a gradient, not a glint.
	const light = context.createLinearGradient(-40, 0, 490, 0);
	[0, 0.012, 0.04, 0.075, 0.09, 0.075, 0.04, 0.012, 0].forEach((alpha, index, all) =>
		light.addColorStop(index / (all.length - 1), `rgba(238,246,170,${alpha})`)
	);
	context.fillStyle = light;
	context.fillRect(-200, 0, 900, 256);
	return band;
}

// A sheet's shadow: dark, fading out over its last few millimetres.
function drawSheetShadow() {
	const patch = document.createElement('canvas');
	patch.width = 412;
	patch.height = 564;
	const context = patch.getContext('2d');
	context.filter = 'blur(7px)';
	context.fillStyle = 'rgba(38,35,46,.24)';
	context.fillRect(18, 18, 376, 528);
	return patch;
}

// ---- The scene ----

async function start(renderer, canvas) {
	const desk = document.getElementById('desk');
	const manual = document.getElementById('manual');
	const stack = document.getElementById('pages');
	const tabLabels = Array.from(manual.querySelectorAll('[data-nav]'));

	const scene = new Scene();
	const camera = new PerspectiveCamera(16, 1, 0.1, 200);
	const pageCentre = HINGE + PAGE_HEIGHT / 2;
	// The camera looks down at this point on the open page, leaning back a little (TILT) so the
	// notebook's thickness shows: the point that falls on the middle of the desk, so the page lands
	// where shell.html puts the manual.
	const lookAt = new Vector3(-OFFSET_X, LIFT + STACK, pageCentre - OFFSET_Z);
	const home = new Vector3();
	const eye = new Vector3();
	const eyeTarget = new Vector3();
	let reach = 1; // from the eye's home to the point it looks at
	const counter = new Euler();
	const counterTurn = new Quaternion();
	// The whole notebook hangs from a pivot at its own centre, so it can slide and turn about itself.
	const pivot = new Group();
	const book = new Group();
	pivot.position.set(0, 0, pageCentre);
	book.position.set(0, 0, -pageCentre);
	pivot.add(book);
	scene.add(pivot);

	renderer.setPixelRatio(Math.min(2, window.devicePixelRatio || 1));
	renderer.shadowMap.enabled = true;
	renderer.shadowMap.type = PCFSoftShadowMap;
	// Painted light, as in the game (GDD ART-01): a strong flat tone everywhere, and a sun that only
	// casts shadows, down and to the left on screen.
	scene.add(new AmbientLight('#ffffff', 2.1));
	const sun = new DirectionalLight('#ffffff', 1.5);
	sun.position.set(3.4, 8, pageCentre - 3.4);
	sun.target.position.set(0, 0, pageCentre);
	scene.add(sun.target);
	sun.castShadow = true;
	sun.shadow.mapSize.set(2048, 2048);
	Object.assign(sun.shadow.camera, { left: -7, right: 7, top: 7, bottom: -7, near: 1, far: 30 });
	sun.shadow.radius = 3;
	sun.shadow.bias = -0.0006;
	sun.shadow.normalBias = 0.012;
	sun.shadow.intensity = 0.62; // every shadow stays light: on the desk, the pages and under the pencil
	scene.add(sun);
	const ground = new Mesh(new PlaneGeometry(60, 60), new ShadowMaterial({ opacity: SHADOW, depthWrite: false }));
	ground.rotation.x = -Math.PI / 2;
	ground.position.y = -0.31; // just under the covers
	ground.receiveShadow = true;
	scene.add(ground);

	buildBlock(book);
	buildWire(book);
	const pencil = buildPencil(book);

	// The card: a thin slab with its face up, its back down and edges of its own colour.
	const cardElement = document.getElementById('card');
	const cardEdge = new MeshLambertMaterial({ color: COLOUR.cardEdge });
	const cardFace = textureOf(cardCanvas().face, renderer.capabilities.getMaxAnisotropy());
	const cardBack = textureOf(drawCardBack(), renderer.capabilities.getMaxAnisotropy());
	const card = new Mesh(cardGeometry(), [
		new MeshLambertMaterial({ map: cardFace }),
		new MeshLambertMaterial({ map: cardBack }),
		cardEdge,
	]);
	// It casts a shadow but takes none: the notebook's, falling across it, looked wrong as it moved.
	card.castShadow = true;
	scene.add(card);
	// A faint sheen on its face, as on a laminated card: a band of light that slides across as the
	// view leans and as the card turns.
	const sheenTexture = textureOf(drawSheen(), 1);
	sheenTexture.wrapS = RepeatWrapping;
	const hidden = new MeshBasicMaterial({ visible: false });
	const sheen = new Mesh(cardGeometry(), [
		new MeshBasicMaterial({ map: sheenTexture, transparent: true, blending: AdditiveBlending, depthWrite: false }),
		hidden,
		hidden,
	]);
	sheen.position.y = 0.002;
	card.add(sheen);
	// The fonts must be in before any text is drawn on a canvas.
	const fonts = [`300 30px ${DISPLAY}`, `400 30px ${DISPLAY}`, `400 30px ${TYPED}`, `400 30px ${HAND}`];
	await Promise.all(fonts.map((font) => document.fonts.load(font)));

	const anisotropy = renderer.capabilities.getMaxAnisotropy();
	const blankSide = textureOf(drawBlankSide(), anisotropy);
	const pageCount = manual.querySelectorAll('[data-page]').length;
	const sheetShadow = textureOf(drawSheetShadow(), 1);
	const sheets = [];
	// The stickers: a picture and a peel each, shared by the pieces every page has of its own.
	const shadowOfSticker = textureOf(drawStickerShadow(), 1);
	const closeButton = document.getElementById('close-manual');
	const languageButtons = Array.from(document.querySelectorAll('#languages [data-language]'));
	const isChosen = (button) => button.getAttribute('aria-pressed') === 'true';
	const places = [
		...languageButtons.map((button, index) => ({ button, x: LANGUAGES.x + index * STICKER.width, y: LANGUAGES.y })),
		{ button: closeButton, x: CLOSE.x, y: CLOSE.y },
	];
	const stickerPictures = await Promise.all(places.map(({ button }) => loadSticker(button)));
	const stickers = [];
	for (const [index, { button, x, y }] of places.entries()) {
		const picture = stickerPictures[index];
		if (picture) {
			const [across, down] = button.querySelector('g[transform]').getAttribute('transform').match(/translate\((\S+) (\S+)\)/).slice(1).map(Number);
			const isClose = button === closeButton;
			stickers.push({
				x,
				y,
				// The middle of its disc: its drawing is 38 by 48 around (0, 2). Its slight turn is left out.
				middle: { x: x + STICKER.width / 2 + across / 1.2, y: y + STICKER.height / 2 + (down - 2) / 1.2 },
				isClose,
				isDull: () => !isClose && !isChosen(button),
				peel: peelOf(button, () => !isClose && isChosen(button)),
				material: new MeshLambertMaterial({ map: textureOf(picture, anisotropy), vertexColors: true, transparent: true, depthWrite: false }),
				shadow: new MeshBasicMaterial({ map: shadowOfSticker, transparent: true, depthWrite: false }),
			});
		}
	}
	for (let index = 0; index < pageCount; index++) {
		// Blank until paint() has drawn them.
		const pageTexture = textureOf(sheetCanvas().sheet, anisotropy);
		const tabTexture = textureOf(document.createElement('canvas'), anisotropy);
		const tabTop = HINGE + TAB_FIRST + index * TAB_STEP;
		const left = -PAGE_WIDTH / 2;
		const pageStrip = stripGeometry(left, -left, HINGE, HINGE + PAGE_HEIGHT);
		const tabStrip = patchGeometry(left - TAB_SHOWN, left + TAB_HIDDEN, tabTop, tabTop + TAB_HEIGHT, 16, 24, tabPeelAt, TAB_PEEL.height);
		const pageSides = twoSided(pageStrip, pageTexture, blankSide);
		pageStrip.userData.askew = tabStrip.userData.askew = ASKEW[index % ASKEW.length];
		const tab = new Mesh(tabStrip, new MeshLambertMaterial({ map: tabTexture, vertexColors: true, side: DoubleSide, shadowSide: DoubleSide, transparent: true, alphaTest: 0.5 }));
		tab.castShadow = tab.receiveShadow = true;
		book.add(pageSides, tab);
		const stuck = stickers.map((sticker) => stickOn(sticker, book, tabStrip.userData.askew));
		// The sun's shadow map cannot tell sheets this close apart, so each sheet carries its own:
		// a soft dark patch just under it, a little down and to the left, that shows on the sheet
		// below wherever this one does not cover it.
		const shade = new Group();
		const patch = new Mesh(
			new PlaneGeometry(PAGE_WIDTH + 0.36, PAGE_HEIGHT + 0.36),
			new MeshBasicMaterial({ map: sheetShadow, transparent: true, depthWrite: false })
		);
		patch.rotation.x = -Math.PI / 2;
		shade.add(patch);
		book.add(shade);
		const above = pageCount - index;
		sheets.push({
			pageStrip,
			tabStrip,
			tab,
			tabPeel: peelOf(tabLabels[index], () => index === current),
			tabShown: -1, // the peel its tab was last drawn with
			stuck,
			face: pageSides.children[0].material,
			materials: [...pageSides.children.map((mesh) => mesh.material), tab.material],
			turned: 0, // 0 = lying on the notebook, 1 = folded all the way over the wire and under it
			target: 0,
			wait: 0,
			placedAt: -1,
			restY: STACK + above * SHEET,
			swing: 0,
			shade,
			patch,
			// Enough to bring the tab out by about 9 design pixels, and never more than 2 degrees.
			swingOut: -Math.min(0.035, 0.09 / (tabTop + TAB_HEIGHT / 2 - HINGE)),
			foldedY: -0.105 - above * 0.006,
		});
	}

	// ---- The text: painted from the page, and again whenever its language changes ----

	let live = null; // the page whose blueprints keep moving: one page only, the last that has any
	let painting = 0;
	let waiting = null; // textures of a paint that was replaced before it showed
	let turnAfterPaint = false; // a change of language asked for the notebook's turn
	const nextFrame = () => new Promise((resolve) => requestAnimationFrame(resolve));
	// The new pages are drawn, and sent to the graphics card a page to a frame, before anything
	// shows or turns: swapping them in later is then free, so the turn runs without a stutter.
	async function paint() {
		const round = ++painting;
		const pages = readManual(manual);
		const mark = await loadMark();
		let moving = null;
		const ready = [];
		const fresh = [];
		const send = function (canvas) {
			const texture = textureOf(canvas, anisotropy);
			fresh.push(texture);
			return texture;
		};
		for (const [index, page] of pages.entries()) {
			const sheet = sheets[index];
			const blueprints = page.entries.filter((entry) => entry.drawing).map((entry) => readBlueprint(entry.drawing));
			// The page opens on each blueprint a little way into its loop, so none starts out empty.
			const pictures = await Promise.all(blueprints.map((blueprint) => loadBlueprint(blueprint, blueprint.seconds * 0.4)));
			const drawn = round === painting ? fitPage(page, pictures, mark) : null;
			if (drawn) {
				const pageTexture = send(drawn.sheet);
				const tabCanvas = document.createElement('canvas');
				tabCanvas.width = (TAB_SHOWN + TAB_HIDDEN) * 100 * PX;
				tabCanvas.height = TAB_HEIGHT * 100 * PX;
				drawTab(tabCanvas.getContext('2d'), textOf(tabLabels[index]), COLOUR.tabs[index % COLOUR.tabs.length]);
				const tabTexture = send(tabCanvas);
				if (blueprints.length > 0 && !reducedMotion.matches) {
					// Redrawn many times a second: skip the smaller copies a still texture would get.
					pageTexture.generateMipmaps = false;
					pageTexture.minFilter = LinearFilter;
					moving = { index, blueprints, drawn, texture: pageTexture, busy: false };
				}
				renderer.initTexture(pageTexture);
				renderer.initTexture(tabTexture);
				ready.push(function () {
					sheet.face.map.dispose();
					sheet.face.map = pageTexture;
					sheet.tab.material.map.dispose();
					sheet.tab.material.map = tabTexture;
				});
				await nextFrame();
			}
			if (round !== painting) {
				fresh.forEach((texture) => texture.dispose());
				return; // the language changed again meanwhile: that round paints
			}
		}
		const faceTexture = send(drawCardFace(cardElement));
		renderer.initTexture(faceTexture);
		await nextFrame();
		if (round !== painting) {
			fresh.forEach((texture) => texture.dispose());
			return;
		}
		// Shown by frame(): at once, or, while the notebook turns, when its back is to the reader.
		waiting?.forEach((texture) => texture.dispose());
		waiting = fresh;
		repaint = function () {
			waiting = null;
			ready.forEach((show) => show());
			card.material[0].map.dispose();
			card.material[0].map = faceTexture;
			live = moving;
		};
		if (turnAfterPaint) {
			turnAfterPaint = false;
			spin = 0;
		}
		changed = true;
	}

	// ---- Peeling: a sticker or a tab under the pointer, pressed, or chosen ----

	// Follows the element in the page that a sticker or a tab stands for. `isChosen` says whether it
	// is the one in use, which always lies flat.
	function peelOf(element, isChosen) {
		const peel = { isChosen, isHovered: false, isHeld: false, isSticking: false, value: 1, velocity: 0 };
		const set = function (changes) {
			Object.assign(peel, changes);
			changed = true;
		};
		element.addEventListener('pointerenter', (event) => set({ isHovered: event.pointerType === 'mouse' }));
		// Slid off it, the press is over and the corner peels at once. After a tap it still goes down.
		element.addEventListener('pointerleave', () => set({ isHovered: false, isHeld: false, isSticking: peel.isSticking && !peel.isHeld }));
		element.addEventListener('pointerdown', function (event) {
			if (event.button !== 0) {
				return;
			}
			// A finger is held by what it touched first, and would never leave it.
			if (element.hasPointerCapture(event.pointerId)) {
				element.releasePointerCapture(event.pointerId);
			}
			set({ isHeld: true, isSticking: true });
		});
		element.addEventListener('pointerup', () => set({ isHeld: false }));
		element.addEventListener('pointercancel', () => set({ isHeld: false, isSticking: false }));
		// The keyboard presses it too.
		element.addEventListener('click', () => set({ isSticking: true }));
		return peel;
	}

	// Moves a peel on, like a weight on a spring. However short the press, the corner goes all the
	// way down before it comes up again. Returns whether it moved.
	function stepPeel(peel, seconds) {
		peel.isSticking = peel.isSticking && peel.value > PEEL_STUCK && !reducedMotion.matches;
		const target = peel.isChosen() || peel.isHeld || peel.isSticking ? 0 : peel.isHovered ? PEEL_HOVERED : 1;
		if (peel.value === target && peel.velocity === 0) {
			return false;
		}
		const offset = peel.value - target;
		if (reducedMotion.matches || (Math.abs(offset) < 1e-3 && Math.abs(peel.velocity) < 1e-2)) {
			peel.value = target;
			peel.velocity = 0;
			return true;
		}
		const pull = PEEL_DAMPING * PEEL_RATE;
		const swing = PEEL_RATE * Math.sqrt(1 - PEEL_DAMPING * PEEL_DAMPING);
		const decay = Math.exp(-pull * seconds);
		const cosine = Math.cos(swing * seconds);
		const sine = Math.sin(swing * seconds) / swing;
		const velocity = peel.velocity;
		peel.value = target + decay * (offset * cosine + (velocity + pull * offset) * sine);
		peel.velocity = decay * (velocity * cosine - (pull * velocity + PEEL_RATE * PEEL_RATE * offset) * sine);
		return true;
	}

	// ---- Turning pages: manual.js says which page is open, and where a held page is ----

	let current = 0;
	function open(index) {
		current = Math.max(0, Math.min(sheets.length - 1, index));
		// Pages leave or come back one after the other, not as one slab.
		const leaving = sheets.filter((sheet, at) => at < current && sheet.target !== 1);
		const returning = sheets.filter((sheet, at) => at >= current && sheet.target !== 0).reverse();
		leaving.forEach(function (sheet, order) {
			sheet.target = 1;
			sheet.wait = order * TURN_STAGGER;
		});
		returning.forEach(function (sheet, order) {
			sheet.target = 0;
			sheet.wait = order * TURN_STAGGER;
		});
	}
	stack.addEventListener('manual:open', (event) => open(event.detail.index));
	// A tab under the pointer swings its page out a little, to show more of itself; turning to a
	// page puts every page straight again.
	let hoveredTab = -1;
	tabLabels.forEach(function (label, index) {
		label.addEventListener('pointerenter', function () {
			hoveredTab = index;
			changed = true;
		});
		label.addEventListener('pointerleave', function () {
			hoveredTab = hoveredTab === index ? -1 : hoveredTab;
			changed = true;
		});
		label.addEventListener('click', () => (hoveredTab = -1));
	});
	// A page held by a swipe or the wheel follows the hand: no easing until it is let go.
	stack.addEventListener('manual:pull', function (event) {
		const sheet = sheets[event.detail.page];
		sheet.turned = sheet.target = event.detail.turned;
		sheet.wait = 0;
		changed = true;
	});
	// Starts and lands gently.
	const ease = (t) => t * t * t * (t * (t * 6 - 15) + 10);

	function turnPages(seconds) {
		let moving = false;
		for (const { peel, material, isDull } of stickers) {
			moving = stepPeel(peel, seconds) || moving;
			material.opacity = isDull() ? 0.85 : 1;
		}
		sheets.forEach(function (sheet, index) {
			if (sheet.wait > 0 && !reducedMotion.matches) {
				sheet.wait -= seconds;
				moving = true;
			} else if (sheet.turned !== sheet.target) {
				// Whoever asked for less motion gets the page at once, with no flip.
				const step = reducedMotion.matches ? 1 : seconds / TURN_SECONDS;
				sheet.turned = sheet.target > sheet.turned ? Math.min(sheet.target, sheet.turned + step) : Math.max(sheet.target, sheet.turned - step);
				moving = true;
			}
			// The open page's tab sticks out a little more than the others.
			const lifted = index === hoveredTab && !reducedMotion.matches;
			const out = (index === current ? -TAB_OUT : 0) - (lifted ? 0.04 : 0);
			const swing = lifted && sheet.turned === 0 ? sheet.swingOut : 0;
			if (Math.abs(sheet.swing - swing) > 1e-5) {
				sheet.swing += (swing - sheet.swing) * (1 - Math.exp(-10 * seconds));
				sheet.pageStrip.userData.swing = sheet.tabStrip.userData.swing = sheet.swing;
				sheet.placedAt = -1;
				moving = true;
			}
			if (Math.abs(sheet.tab.position.x - out) > 1e-4) {
				sheet.tab.position.x += (out - sheet.tab.position.x) * (reducedMotion.matches ? 1 : 1 - Math.exp(-12 * seconds));
				moving = true;
			}
			moving = stepPeel(sheet.tabPeel, seconds) || moving;
			const isPlaced = sheet.placedAt === sheet.turned;
			// Slow off the page, quick over the wire: most of the time goes to the half that shows.
			const turned = Math.pow(sheet.turned * sheet.turned * (3 - 2 * sheet.turned), 1.3);
			if (!isPlaced || sheet.tabShown !== sheet.tabPeel.value) {
				sheet.tabShown = sheet.tabPeel.value;
				bendPatch(sheet.tabStrip, turned, sheet.restY - 0.004, sheet.foldedY - 0.004, sheet.tabShown);
			}
			// Under another page a sticker has no room to peel: its corner comes up as that one lifts.
			const room = index === 0 ? 1 : ease(Math.min(1, Math.max(0, (sheets[index - 1].turned - 0.1) / 0.2)));
			const isSeen = sheet.turned < 1 && (index === 0 || sheets[index - 1].turned > 0);
			for (const piece of sheet.stuck) {
				piece.group.visible = isSeen && !(piece.sticker.isClose && wideLayout.matches);
				if (!piece.group.visible) {
					piece.shown = -1; // bent again when it shows
					continue;
				}
				const shown = piece.sticker.peel.value * room;
				if (!isPlaced || piece.shown !== shown) {
					piece.shown = shown;
					piece.face.userData.swing = piece.shade.userData.swing = sheet.swing;
					bendPatch(piece.shade, turned, sheet.restY, sheet.foldedY, shown);
					bendPatch(piece.face, turned, sheet.restY, sheet.foldedY, shown);
				}
			}
			if (isPlaced) {
				return;
			}
			sheet.placedAt = sheet.turned;
			bendStrip(sheet.pageStrip, turned, sheet.restY, sheet.foldedY);
			// Its shadow lies with it, and goes as soon as it lifts.
			const askew = sheet.pageStrip.userData.askew + sheet.swing;
			sheet.shade.rotation.y = askew;
			sheet.shade.position.set(sheet.swing * (PAGE_HEIGHT / 2) - 0.015, sheet.restY - 0.007, pageCentre + 0.02);
			sheet.patch.material.opacity = Math.max(0, 1 - sheet.turned * 8);
			sheet.shade.visible = sheet.turned < 0.125;
			// The tabs of the pages that are not open are a little duller.
			sheet.tab.material.color.setScalar(index === current ? 1 : 0.88);
		});
		return moving;
	}

	// ---- The entrance ----
	// Like a notebook pushed across a desk: it slides up from under the screen, askew and still
	// turning, and glides to a stop; then it straightens about its own centre, swinging a little
	// past straight before it settles. Last, it lifts a little off the desk and its shadow comes in
	// under it. The author's card waits for all that: --animate-card-slip's delay in theme.css.
	const ENTRANCE_DELAY = 4.3; // after the sky and its stars, once the game's side of the page has risen into place
	const ENTRANCE_END = 3.6;
	const SLIDE_FROM = 11;
	const SLIDE_RATE = 6.5; // a critically damped spring: in place after about a second
	const TURN_FROM = 0.2; // how far askew it comes to rest
	const TURN_SLIDING = 0.12; // and how much further it is turned as it sets off
	const TURN_AFTER = 1.05; // when the turn back begins, once the slide has stopped
	const TURN_RATE = 9;
	const TURN_DAMPING = 0.33; // loose enough to swing about 4 degrees past straight
	const LIFT_AFTER = 1.9;
	const LIFT_SECONDS = 1;
	// Seconds since the notebook appeared.
	// A phone's notebook comes when it is asked for, with no wait.
	let entrance = reducedMotion.matches ? ENTRANCE_END : wideLayout.matches ? -ENTRANCE_DELAY : 0;
	let slideBy = 0; // how far below its place the notebook still is
	let restLift = LIFT; // how high it floats; the entrance starts it lower
	pivot.rotation.y = REST_TURN;

	function enter(seconds) {
		if (entrance >= ENTRANCE_END) {
			return false;
		}
		entrance = Math.min(ENTRANCE_END, entrance + seconds);
		pivot.visible = entrance >= 0;
		const shown = Math.max(0, entrance);
		const since = Math.max(0, shown - TURN_AFTER);
		const damping = TURN_DAMPING * TURN_RATE;
		const swing = TURN_RATE * Math.sqrt(1 - TURN_DAMPING * TURN_DAMPING);
		const slide = (1 + SLIDE_RATE * shown) * Math.exp(-SLIDE_RATE * shown);
		const turn = TURN_FROM * Math.exp(-damping * since) * (Math.cos(swing * since) + (damping / swing) * Math.sin(swing * since));
		const lifted = ease(Math.min(1, Math.max(0, (shown - LIFT_AFTER) / LIFT_SECONDS)));
		const done = entrance >= ENTRANCE_END;
		slideBy = done ? 0 : slide * SLIDE_FROM;
		pivot.rotation.y = REST_TURN + (done ? 0 : turn + TURN_SLIDING * slide);
		restLift = LIFT * lifted;
		ground.material.opacity = SHADOW * lifted;
		return true;
	}

	// ---- A change of language: the notebook turns once around itself (language.js) ----

	// It does not stop flat: it arrives with a little speed left, swings past the full turn and
	// settles back.
	const SPIN_SECONDS = 1.05;
	const SPIN_OVERSHOOT = 0.2; // how far past the full turn it swings, in radians
	const SPIN_SETTLE_SECONDS = 1.1; // the swing back, after the turn
	const SPIN_SWINGS = 3; // half swings in the settle: past the turn, short of it, a touch past again
	const SPIN_END = SPIN_SECONDS + SPIN_SETTLE_SECONDS;
	// The settle is a damped swing that starts at the full turn with the speed the turn ends at,
	// and is back on it, all but still, when its time is up.
	const settleRate = (SPIN_SWINGS * Math.PI) / SPIN_SETTLE_SECONDS;
	const settleDamping = 4 / SPIN_SETTLE_SECONDS;
	const settleSwing = (since) => (Math.exp(-settleDamping * since) * Math.sin(settleRate * since)) / settleRate;
	// The speed, in radians a second, that makes the swing's furthest point SPIN_OVERSHOOT.
	const arriveSpeed = SPIN_OVERSHOOT / settleSwing(Math.atan2(settleRate, settleDamping) / settleRate);
	let spin = SPIN_END;
	let spinTurn = 0; // the turn so far, in radians
	let spinLift = 0; // it rises off the desk to turn, and lands again
	let repaint = null; // new text, waiting for the notebook to show its back
	new MutationObserver(function () {
		// The turn begins once the new pages are ready (paint): nothing heavy is left to do in it.
		if ('flipping' in body.dataset && spin >= SPIN_END && !reducedMotion.matches) {
			turnAfterPaint = true;
		}
	}).observe(body, { attributes: true, attributeFilter: ['data-flipping'] });
	onLanguageChange(() => paint().catch(console.error));
	// Only a phone's pages carry the sticker that puts the notebook away.
	wideLayout.addEventListener('change', () => (changed = true));
	// On a phone the notebook is away until "?" brings it up (manual.js): it comes as it first
	// came, sliding up from under the screen, and the card slips out after it.
	function arrive() {
		if ('manual' in body.dataset && !wideLayout.matches) {
			entrance = reducedMotion.matches ? ENTRANCE_END : 0;
			cardSlip = reducedMotion.matches ? 1 : 0;
			changed = true;
		}
	}
	new MutationObserver(arrive).observe(body, { attributes: true, attributeFilter: ['data-manual'] });

	function turnAround(seconds) {
		if (spin >= SPIN_END) {
			return false;
		}
		spin = Math.min(SPIN_END, spin + seconds);
		const done = spin >= SPIN_END;
		const along = Math.min(1, spin / SPIN_SECONDS);
		// The eased turn, bent to end as the settle begins and not at rest: at arriveSpeed, and
		// slowing as fast as the swing does, so the one runs into the other with no hitch.
		const speed = (arriveSpeed * SPIN_SECONDS) / (Math.PI * 2);
		const slowing = -2 * settleDamping * SPIN_SECONDS * speed;
		const arriving = along ** 3 * (speed * (-4 + 7 * along - 3 * along ** 2) + (slowing / 2) * (1 - along) ** 2);
		const settling = arriveSpeed * settleSwing(Math.max(0, spin - SPIN_SECONDS));
		spinTurn = done ? 0 : (ease(along) + arriving) * Math.PI * 2 + settling;
		spinLift = done ? 0 : Math.sin(along * Math.PI) ** 2 * 0.7;
		pivot.rotation.z = spinTurn;
		if (done) {
			delete body.dataset.flipping; // language.js takes the next choice from here on
		}
		return true;
	}

	// ---- The card: it slips out once the notebook is in, peeks under the pointer, and flips to
	// the front when its element in the page is opened (card.js) ----

	const CARD_AFTER = 2.2; // seconds into the entrance
	let cardPeek = 0; // 0..1: how far the pointer has drawn it out
	let cardOut = 0; // 0 = put away, 1 = out in front
	let cardSlip = reducedMotion.matches ? 1 : 0; // 0 = still hidden under the notebook, 1 = in its place
	let overCard = false;
	cardElement.addEventListener('pointerenter', () => (overCard = true));
	cardElement.addEventListener('pointerleave', () => (overCard = false));

	function moveCard(seconds) {
		const still = reducedMotion.matches;
		const open = 'card' in body.dataset;
		const before = cardPeek + cardOut + cardSlip;
		const wantPeek = overCard && !open ? 1 : 0;
		cardPeek = still ? wantPeek : cardPeek + (wantPeek - cardPeek) * (1 - Math.exp(-9 * seconds));
		if (Math.abs(wantPeek - cardPeek) < 1e-3) {
			cardPeek = wantPeek;
		}
		const step = still ? 1 : seconds / CARD_SECONDS;
		cardOut = open ? Math.min(1, cardOut + step) : Math.max(0, cardOut - step);
		if (entrance >= CARD_AFTER) {
			cardSlip = Math.min(1, cardSlip + seconds / 0.7);
		}
		// It slides out to its place and stops there, turning as it comes.
		const slip = 1 - (1 - cardSlip) ** 3;
		// Out in one unbroken move, all of it paced by one eased clock so nothing starts or stops
		// by itself: the card dips down clear of the notebook (which moves up to let it go) as it
		// begins to rise, turns over at the top of its arc, and comes to lie on top.
		const smooth = (t) => t * t * (3 - 2 * t);
		const pace = ease(cardOut);
		const out = pace * pace; // how far it has travelled to its place on top
		const apart = 6.75 * pace * (1 - pace) ** 2; // 0, up to 1 a third of the way, back to 0
		const flip = smooth(Math.min(1, Math.max(0, (pace - 0.05) / 0.75)));
		const rise = Math.max(0, (pace - 0.1) / 0.9);
		const awayZ = CARD_AWAY.z - (1 - slip) * 0.7 + CARD_PEEK * cardPeek;
		const awayTurn = CARD_AWAY.turn + (1 - slip) * 0.07;
		card.visible = cardSlip > 0;
		card.position.set(
			lookAt.x + CARD_AWAY.x + (CARD_OUT.x - CARD_AWAY.x) * out,
			// Under the notebook when put away; in an arc high over it on the way to the front.
			-0.3 + out * 0.87 + Math.sin(rise * Math.PI) ** 2 * 1.9 + spinLift,
			lookAt.z + awayZ + (CARD_OUT.z - awayZ) * out + CARD_CLEAR * apart
		);
		// It turns over away from the notebook: the edge that was under it dips first, so the card
		// never passes through the notebook on its way round.
		card.rotation.set(-flip * Math.PI * 2, awayTurn + (CARD_OUT.turn - awayTurn) * out, spinTurn, 'YXZ');
		sheenTexture.offset.x = (eye.x - home.x) * 0.16 + (eye.z - home.z) * 0.08 + cardOut * 1.5;
		// The notebook draws back from a card that peeks, and lies back down under one that is out.
		pivot.position.z -= BOOK_PEEK * cardPeek * (1 - out) + BOOK_CLEAR * apart;
		// The view leans toward the pointer, and all it shows leans with it. A card that is out leans
		// the other way, against the notebook under it, and rises by as much as its corners dip so
		// the two never meet. Put away, it lies still under the notebook.
		const leanX = (COUNTER * (eye.z - home.z)) / reach;
		const leanZ = (-COUNTER * (eye.x - home.x)) / reach;
		counter.set(leanX * out, 0, leanZ * out);
		card.quaternion.premultiply(counterTurn.setFromEuler(counter));
		card.position.y += ((Math.abs(Math.sin(leanZ)) * CARD_WIDTH + Math.abs(Math.sin(leanX)) * CARD_HEIGHT) / 2) * out;
		// The pencil is loose in the wire: as the view leans one end dips, and it rolls a little.
		pencil.rotation.y = (PENCIL_DIP * (eye.x - home.x)) / reach;
		pencil.rotation.x = PENCIL_FACE + (PENCIL_ROLL * (eye.z - home.z)) / reach;
		return before !== cardPeek + cardOut + cardSlip || spin < SPIN_END;
	}

	// ---- The moving blueprints ----

	let hovered = false;
	function blueprintsInView() {
		if (!live || live.busy || sheets.some((sheet) => sheet.turned !== sheet.target)) {
			return false;
		}
		// Each redraw sends a whole page to the graphics card: not while the notebook or the card
		// turns, which would stutter.
		if (spin < SPIN_END || (cardOut > 0 && cardOut < 1)) {
			return false;
		}
		// Once the game runs it gets the frames: the blueprints only move under the pointer.
		if ('started' in body.dataset && !hovered) {
			return false;
		}
		return current === live.index;
	}

	async function redrawBlueprints() {
		const page = live;
		page.busy = true;
		const now = performance.now() / 1000;
		try {
			const pictures = await Promise.all(page.blueprints.map((blueprint) => loadBlueprint(blueprint, now % blueprint.seconds)));
			pictures.forEach(function (picture, index) {
				if (picture) {
					const { x, y } = page.drawn.figures[index];
					drawFigure(page.drawn.context, picture, x, y);
				}
			});
			page.texture.needsUpdate = true;
			changed = true;
		} finally {
			page.busy = false; // a picture that failed must not freeze the others for good
		}
	}

	// ---- Frames ----
	// Drawn only when something moved, so a resting notebook costs the game nothing.

	const pointer = new Vector2();
	let changed = true;
	let last = performance.now();

	function frame(time) {
		const seconds = Math.min(0.05, (time - last) / 1000);
		last = time;
		// A phone's notebook is in view only while the manual is up.
		if (document.hidden || !(wideLayout.matches || 'manual' in body.dataset)) {
			changed = true; // draw as soon as it is back
			return;
		}
		let moving = changed;
		changed = false;
		moving = enter(seconds) || moving;
		moving = turnAround(seconds) || moving;
		moving = turnPages(seconds) || moving;
		if (repaint && spin / SPIN_SECONDS > 0.47) {
			repaint();
			repaint = null;
			moving = true;
		}
		pivot.position.z = pageCentre + slideBy;
		pivot.position.y = restLift + spinLift;
		// The view leans toward a pointer on the notebook or the card, for depth (not for whoever
		// asked for less motion).
		const lean = reducedMotion.matches ? 0 : 1;
		eyeTarget.set(home.x + pointer.x * 3.4 * lean, home.y, home.z + pointer.y * 3 * lean);
		if (eye.distanceToSquared(eyeTarget) > 1e-7) {
			eye.lerp(eyeTarget, 1 - Math.exp(-3.7 * seconds));
			moving = true;
		}
		moving = moveCard(seconds) || moving;
		// As often as the pictures load: each redraw starts the next.
		if (blueprintsInView()) {
			redrawBlueprints().catch(console.error);
		}
		if (!moving) {
			return;
		}
		camera.position.copy(eye);
		camera.up.set(0, 0, -1); // looking down: this keeps the top of the page up on screen
		camera.lookAt(lookAt);
		renderer.render(scene, camera);
	}

	// The canvas covers the desk (the screen, on a phone). The camera stands just far enough for a
	// scene unit to be 100 design pixels on screen, so the drawn page covers the page's own
	// notebook exactly.
	function resize() {
		const width = canvas.clientWidth;
		const height = canvas.clientHeight;
		const unit = manual.offsetWidth / PAGE_WIDTH; // screen pixels to a scene unit
		if (width === 0 || height === 0 || unit === 0) {
			return;
		}
		renderer.setSize(width, height, false);
		camera.aspect = width / height;
		const distance = height / unit / (2 * Math.tan((camera.fov * Math.PI) / 360));
		reach = distance;
		home.set(lookAt.x, lookAt.y + distance * Math.cos(TILT), lookAt.z + distance * Math.sin(TILT));
		eye.copy(home);
		camera.updateProjectionMatrix();
		changed = true;
	}

	// ---- The pointer: only where it is. Clicks, swipes and keys go to the page's own notebook ----

	desk.addEventListener('pointermove', function (event) {
		const box = canvas.getBoundingClientRect();
		hovered = true;
		// The view leans only while the pointer is on the notebook or the card: off them, it rests.
		if (event.target.closest('#manual, #card')) {
			pointer.set(((event.clientX - box.left) / box.width) * 2 - 1, ((event.clientY - box.top) / box.height) * 2 - 1);
		} else {
			pointer.set(0, 0);
		}
	});
	function rest() {
		hovered = false;
		pointer.set(0, 0);
	}
	desk.addEventListener('pointerleave', rest);
	// A finger has nowhere to rest: the view leans to it while it is down, and straightens after.
	function lift(event) {
		if (event.pointerType !== 'mouse') {
			rest();
		}
	}
	desk.addEventListener('pointerup', lift);
	desk.addEventListener('pointercancel', lift);

	// Sent when the drawing context comes back: everything must be drawn again.
	canvas.addEventListener('redraw', () => (changed = true));
	new ResizeObserver(resize).observe(canvas);
	resize();
	await paint();
	arrive(); // "?" may have been pressed while the pages were still being drawn
	open(Array.from(manual.querySelectorAll('[data-page]')).findIndex((page) => page.dataset.page === 'current'));
	// What is chosen lies flat from the first.
	for (const peel of [...stickers.map((sticker) => sticker.peel), ...sheets.map((sheet) => sheet.tabPeel)]) {
		peel.value = peel.isChosen() ? 0 : 1;
	}
	renderer.setAnimationLoop(frame);
}

// The block of pages under the loose ones, its sides lined with the sheets' edges, on the two
// red hard covers: the back one, and the front one folded back under it.
function buildBlock(book) {
	const centre = HINGE + PAGE_HEIGHT / 2;
	const lines = document.createElement('canvas');
	lines.width = 1;
	lines.height = 64;
	const context = lines.getContext('2d');
	for (let row = 0; row < 64; row++) {
		context.fillStyle = row % 4 === 0 ? '#b9b19c' : row % 2 ? '#efeadb' : '#dfd8c6';
		context.fillRect(0, row, 1, 1);
	}
	const edges = new MeshLambertMaterial({ map: textureOf(lines, 1) });
	const top = new MeshLambertMaterial({ color: COLOUR.paperUnder });
	const parts = [
		[PAGE_WIDTH + 0.26, 0.1, PAGE_HEIGHT + 0.28, new MeshLambertMaterial({ color: COLOUR.cover }), -0.05],
		[PAGE_WIDTH + 0.26, 0.1, PAGE_HEIGHT + 0.28, new MeshLambertMaterial({ color: COLOUR.coverBack }), -0.19],
		[PAGE_WIDTH, STACK, PAGE_HEIGHT, [edges, edges, top, top, edges, edges], STACK / 2],
	];
	for (const [width, height, depth, material, y] of parts) {
		const mesh = new Mesh(new BoxGeometry(width, height, depth), material);
		mesh.position.set(0, y, centre);
		mesh.castShadow = mesh.receiveShadow = true;
		book.add(mesh);
	}
	// Under the row of holes it is dark: what shows through them.
	const dark = new Mesh(new PlaneGeometry(PAGE_WIDTH - 0.3, 0.16), new MeshBasicMaterial({ color: COLOUR.punch }));
	dark.rotation.x = -Math.PI / 2;
	dark.position.set(0, STACK + 0.002, HINGE + 0.14);
	book.add(dark);
}

// The binding: pairs of wire loops along the top.
function buildWire(book) {
	const geometry = new TorusGeometry(0.2, 0.014, 6, 24);
	const material = new MeshLambertMaterial({ color: COLOUR.wire, flatShading: true });
	for (let index = 0; index < RING_COUNT; index++) {
		for (const side of [-0.035, 0.035]) {
			const ring = new Mesh(geometry, material);
			ring.position.set(-PAGE_WIDTH / 2 + RING_FIRST + index * RING_STEP + side, 0.1, 0);
			ring.rotation.y = Math.PI / 2;
			ring.castShadow = true;
			book.add(ring);
		}
	}
}

// A pencil slid through the wire: six-sided, yellow and black, with a metal band and an eraser.
function buildPencil(book) {
	const pencil = new Group();
	const radius = 0.062;
	const bands = document.createElement('canvas');
	bands.width = 6;
	bands.height = 1;
	const context = bands.getContext('2d');
	for (let side = 0; side < 6; side++) {
		context.fillStyle = side % 2 ? '#26232e' : '#f1c232';
		context.fillRect(side, 0, 1, 1);
	}
	const bandTexture = new CanvasTexture(bands);
	bandTexture.colorSpace = SRGBColorSpace;
	bandTexture.magFilter = bandTexture.minFilter = NearestFilter;
	bandTexture.generateMipmaps = false;
	const parts = [
		// The body, the metal band, the eraser, the sharpened wood and the lead.
		[new CylinderGeometry(radius, radius, 2.1, 6, 1, true), new MeshLambertMaterial({ map: bandTexture, flatShading: true }), 0],
		[new CylinderGeometry(radius * 1.02, radius * 1.02, 0.13, 24), new MeshLambertMaterial({ color: COLOUR.wire }), -1.115],
		[new CylinderGeometry(radius * 0.94, radius * 0.94, 0.09, 24), new MeshLambertMaterial({ color: '#e58f86' }), -1.225],
		[new ConeGeometry(radius * 0.96, 0.24, 24, 1, true), new MeshBasicMaterial({ color: '#e3c9a0' }), 1.17],
		[new ConeGeometry(radius * 0.37, 0.09, 24, 1, true), new MeshBasicMaterial({ color: COLOUR.sky }), 1.246],
	];
	for (const [geometry, material, along] of parts) {
		const mesh = new Mesh(geometry, material);
		mesh.position.y = along;
		mesh.castShadow = true;
		pencil.add(mesh);
	}
	pencil.rotation.z = -Math.PI / 2; // lying along the wire, the eraser to the left
	pencil.rotation.x = PENCIL_FACE;
	pencil.position.set(-0.01, 0.2, -0.01); // centred on the wire, end to end
	book.add(pencil);
	return pencil;
}

function textureOf(source, anisotropy) {
	const texture = new CanvasTexture(source);
	texture.colorSpace = SRGBColorSpace;
	texture.anisotropy = anisotropy;
	return texture;
}

// A strip of quads lying from `left` to `right` across the page and from `near` to `far` down it
// (distances from the wire). bendStrip() moves its points as the page turns.
function stripGeometry(left, right, near, far) {
	const geometry = new BufferGeometry();
	const position = new Float32Array((COLUMNS + 1) * 2 * 3);
	const uv = new Float32Array((COLUMNS + 1) * 2 * 2);
	const index = [];
	for (let column = 0; column <= COLUMNS; column++) {
		const v = 1 - column / COLUMNS;
		uv.set([0, v, 1, v], column * 4);
		if (column < COLUMNS) {
			const a = column * 2;
			index.push(a, a + 2, a + 1, a + 1, a + 2, a + 3);
		}
	}
	geometry.setAttribute('position', new BufferAttribute(position, 3));
	geometry.setAttribute('uv', new BufferAttribute(uv, 2));
	geometry.setIndex(index);
	geometry.userData = { left, right, near, far };
	return geometry;
}

// turned: 0 = lying on the notebook, 1 = folded all the way over the wire and under it. The page
// is soft: its free end lifts first, curling up off the notebook, then trails behind as the
// page swings over the wire.
function bendStrip(geometry, turned, restY, foldedY) {
	const { left, right, near, far, askew, swing = 0 } = geometry.userData;
	const position = geometry.attributes.position;
	const middle = HINGE + PAGE_HEIGHT / 2;
	const walk = walkPage(turned, restY, foldedY);
	for (let column = 0; column <= COLUMNS; column++) {
		const distance = near + ((far - near) * column) / COLUMNS;
		const { y, z } = walk(distance);
		// Askew: the sheet is turned a touch about the page's middle.
		// And swung out about the wire while its tab is under the pointer.
		const shift = askew * (distance - middle) + swing * (distance - HINGE);
		position.setXYZ(column * 2, left + shift, y, z - (askew + swing) * left);
		position.setXYZ(column * 2 + 1, right + shift, y, z - (askew + swing) * right);
	}
	position.needsUpdate = true;
	geometry.computeVertexNormals();
	geometry.computeBoundingSphere();
}

// Walks down a page from the wire as it is bent `turned` of the way: says where it is at a
// distance, and its slope there. Each distance must be further than the one before.
function walkPage(turned, restY, foldedY) {
	const angle = turned * Math.PI * 2;
	const curl = turned < 0.5 ? 0.85 * Math.sin(turned * Math.PI * 4) : -0.6 * Math.sin((turned - 0.5) * Math.PI * 2);
	const step = PAGE_HEIGHT / 120;
	const slopeAt = (distance) => angle + curl * Math.pow((distance - HINGE) / PAGE_HEIGHT, 1.6);
	let z = Math.cos(angle) * HINGE;
	let y = restY + (foldedY - restY) * turned + Math.sin(angle) * HINGE;
	let walked = HINGE;
	// A short step at a time.
	return function (distance) {
		while (walked < distance - 1e-6) {
			const next = Math.min(distance, walked + step);
			const slope = slopeAt(walked);
			z += Math.cos(slope) * (next - walked);
			y += Math.sin(slope) * (next - walked);
			walked = next;
		}
		return { y, z, slope: slopeAt(distance) };
	};
}

// A grid of quads lying like a strip, with a corner that stands `high` off what it lies on.
// `peelAt` says how far a point is into the peel: below 0 it is stuck, at 1 it is the corner.
// `fall` is how far a point moves with its height, as a shadow does. bendPatch() moves its points.
function patchGeometry(left, right, near, far, columns, rows, peelAt, high, { lift = 0, fall = 0 } = {}) {
	const geometry = new BufferGeometry();
	const uv = [];
	const index = [];
	const heights = [];
	const hollows = []; // where the bend is dark
	for (let row = 0; row <= rows; row++) {
		for (let column = 0; column <= columns; column++) {
			uv.push(column / columns, 1 - row / rows);
			const across = (right - left) * (column / columns);
			const down = (far - near) * (row / rows);
			const along = peelAt(across, down, far - near);
			heights.push(high * Math.max(0, along) ** 2);
			hollows.push(smoothstep(-0.45, 0.15, along) * (1 - smoothstep(0.15, 0.8, along)) * PEEL_CREASE);
			if (row < rows && column < columns) {
				const a = row * (columns + 1) + column;
				const b = a + columns + 1;
				index.push(a, b, a + 1, a + 1, b, b + 1);
			}
		}
	}
	geometry.setAttribute('position', new BufferAttribute(new Float32Array(heights.length * 3), 3));
	geometry.setAttribute('uv', new BufferAttribute(new Float32Array(uv), 2));
	geometry.setAttribute('color', new BufferAttribute(new Float32Array(heights.length * 3).fill(1), 3));
	geometry.setIndex(index);
	geometry.userData = { left, right, near, far, columns, rows, heights, hollows, lift, fall };
	return geometry;
}

// Lays a patch on its page wherever the page is in its turn, with its corner peeled by `peel`, a
// share of its height.
function bendPatch(geometry, turned, restY, foldedY, peel) {
	const { left, right, near, far, columns, rows, heights, hollows, lift, fall, askew, swing = 0 } = geometry.userData;
	const { position, color } = geometry.attributes;
	const middle = HINGE + PAGE_HEIGHT / 2;
	const walk = walkPage(turned, restY, foldedY);
	const share = Math.max(0, peel);
	for (let row = 0; row <= rows; row++) {
		const distance = near + ((far - near) * row) / rows;
		const { y, z, slope } = walk(distance);
		const shift = askew * (distance - middle) + swing * (distance - HINGE);
		for (let column = 0; column <= columns; column++) {
			const point = row * (columns + 1) + column;
			const across = left + ((right - left) * column) / columns;
			const height = heights[point] * share;
			const off = lift + (fall ? 0 : height);
			const shade = 1 - hollows[point] * share;
			color.setXYZ(point, shade, shade, shade);
			position.setXYZ(
				point,
				across + shift - fall * height,
				y + Math.cos(slope) * off,
				z - (askew + swing) * across - Math.sin(slope) * off + fall * height
			);
		}
	}
	position.needsUpdate = color.needsUpdate = true;
	if (!fall) {
		geometry.computeVertexNormals(); // a shadow is not lit
	}
	geometry.computeBoundingSphere();
}

function smoothstep(from, to, at) {
	const t = Math.min(1, Math.max(0, (at - from) / (to - from)));
	return t * t * (3 - 2 * t);
}

// A tab's lower outer corner peels.
function tabPeelAt(across, down, height) {
	return 1 - across / TAB_PEEL.across - (height - down) / TAB_PEEL.down;
}

// A page's own piece of a sticker, with its shadow. Its lower left edge peels, away from the sun.
function stickOn(sticker, book, askew) {
	const left = -PAGE_WIDTH / 2 + sticker.x / 100;
	const near = HINGE + sticker.y / 100;
	const middle = { x: (sticker.middle.x - sticker.x) / 100, y: (sticker.middle.y - sticker.y) / 100 };
	const radius = STICKER.radius / 100;
	const peelAt = function (across, down) {
		const towards = (middle.x - across + down - middle.y) / Math.SQRT2;
		return (towards - radius) / STICKER_PEEL.reach + 1;
	};
	const patch = (options) => patchGeometry(left, left + STICKER.width / 100, near, near + STICKER.height / 100, 14, 16, peelAt, STICKER_PEEL.height, options);
	const face = patch({ lift: 0.006 });
	const shade = patch({ lift: 0.003, fall: SUN_SLANT });
	face.userData.askew = shade.userData.askew = askew;
	// The shadow's picture has its disc in the middle: the sticker's lies a little off it.
	const { uv } = shade.attributes;
	for (let point = 0; point < uv.count; point++) {
		uv.setXY(
			point,
			uv.getX(point) + 0.5 - (middle.x * 100 - SHADOW_OFF.left) / STICKER.width,
			uv.getY(point) - 0.5 + (middle.y * 100 + SHADOW_OFF.down) / STICKER.height
		);
	}
	const group = new Group();
	const shadow = new Mesh(shade, sticker.shadow);
	const paper = new Mesh(face, sticker.material);
	// Over the pages, which are see-through at their holes and drawn first.
	shadow.renderOrder = 1;
	paper.renderOrder = 2;
	paper.receiveShadow = true;
	group.add(shadow, paper);
	book.add(group);
	return { sticker, group, face, shade, shown: -1 };
}

// A sticker's shadow: a dark disc in the middle of its room, just soft at the edge.
function drawStickerShadow() {
	const room = document.createElement('canvas');
	room.width = STICKER.width * PX * 2;
	room.height = STICKER.height * PX * 2;
	const context = room.getContext('2d');
	const radius = STICKER.radius * PX * 2;
	const disc = context.createRadialGradient(room.width / 2, room.height / 2, radius * 0.9, room.width / 2, room.height / 2, radius * 1.08);
	disc.addColorStop(0, 'rgba(38,35,46,.34)');
	disc.addColorStop(1, 'rgba(38,35,46,0)');
	context.fillStyle = disc;
	context.fillRect(0, 0, room.width, room.height);
	return room;
}

// A sheet with a different picture on each face.
function twoSided(geometry, front, back) {
	const sides = new Group();
	for (const [map, side] of [
		[front, FrontSide],
		[back, BackSide],
	]) {
		const mesh = new Mesh(geometry, new MeshLambertMaterial({ map, side, shadowSide: DoubleSide, transparent: true, alphaTest: 0.5 }));
		mesh.castShadow = mesh.receiveShadow = true;
		sides.add(mesh);
	}
	return sides;
}
