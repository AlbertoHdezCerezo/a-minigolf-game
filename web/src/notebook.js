// The manual as a notebook (ticket #52): a spiral notebook drawn with three.js beside the game.
// Each section of the manual (#manual in shell.html) is one page, with a sticky note as its tab.
// The text and the blueprints are read from the page, so the manual stays the one place to edit
// them; it also stays in the page for screen readers, and shows as it is where WebGL is missing
// and on phones, where a whole page of the notebook would be too small to read.
// tools/build-web-shell.sh bundles this file with three.js and inlines it into web/shell.html.
import {
	AmbientLight,
	BackSide,
	BoxGeometry,
	BufferAttribute,
	BufferGeometry,
	CanvasTexture,
	ConeGeometry,
	CylinderGeometry,
	DirectionalLight,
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
	Raycaster,
	RepeatWrapping,
	Scene,
	ShadowMaterial,
	SRGBColorSpace,
	TorusGeometry,
	Vector2,
	Vector3,
	WebGLRenderer,
} from 'three';

// ---- Sizes, in the scene's units. The binding runs along x = 0; the pages lie to its left. ----
const PAGE_WIDTH = 3;
const PAGE_HEIGHT = 4.1;
const HINGE = 0.07; // from the binding's axis to the edge of a page
const STACK = 0.1; // the block of pages
const SHEET = 0.012; // from one loose page to the next
const RINGS = 13;
const RING_INSET = 0.28; // from the top and bottom of a page to the first and last ring
const COLUMNS = 48; // quads across a page: enough for a smooth bend
const CENTRE = -(HINGE + PAGE_WIDTH / 2 - 0.12);
const TURN_SECONDS = 1.25;
const TURN_STAGGER = 0.14; // between two pages that turn together
const SHADOW = 0.28; // the ground's share of the notebook's shadow: with the sun's, a faint one
const LIFT = 0.1; // how far the notebook floats above the ground once it has come to rest

// ---- Page art, in pixels of a page's texture ----
const TEXTURE_WIDTH = 1100;
const TEXTURE_HEIGHT = Math.round((TEXTURE_WIDTH * PAGE_HEIGHT) / PAGE_WIDTH);
const MARGIN_LEFT = 110;
const MARGIN_RIGHT = 80;
const TEXT_BOTTOM = TEXTURE_HEIGHT - 90; // the page number sits under it
const FIGURE_WIDTH = 430;
const FIGURE_HEIGHT = 268;
const FIGURE_GAP = 22; // between two figures: four of them just fill a page
// Text sizes to try, largest first, until a section fits its page.
const TEXT_SCALES = [1, 0.94, 0.88, 0.82, 0.76];

// GDD ART-01's dusk palette, and the notebook's own paper, ink and blueprint colours.
const COLOUR = {
	sky: '#3A3647',
	flag: '#F2542D',
	ink: 'rgba(46,42,60,.84)',
	inkSoft: 'rgba(96,92,118,.84)',
	paper: '#FBFAF6',
	blueprint: '#2747A6',
	blueprintPaper: '#EDF2FB',
	cover: '#C8475C',
	coverBack: '#B23D51',
	pageBlock: '#EDEAE0',
	ring: '#F4F2EC',
};
// One sticky note per page: its colour and how far it is tilted, in radians.
const NOTES = [
	['#F6E58D', -0.05],
	['#BFE6C8', 0.04],
	['#F9B7A5', -0.03],
	['#CFC8F2', 0.06],
];
// Filled in by hand on the first page: decoration, not part of the manual's text.
const SCORECARD = { hole: '01', name: 'Tower Stair', strokes: '5', best: '3' };
const HAND_NOTE = 'read the hole first, then shoot';

const host = document.getElementById('notebook');
const canvas = document.getElementById('pages');
const manual = document.getElementById('manual');
const body = document.body;
const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
const wideLayout = window.matchMedia('(min-width: 64rem)');

// The notebook belongs to the wide layout: it starts with it, or when the window first grows into it.
let begun = false;
function begin() {
	if (begun || !wideLayout.matches) {
		return;
	}
	begun = true;
	let renderer = null;
	try {
		renderer = new WebGLRenderer({ canvas, antialias: true, alpha: true });
	} catch (error) {
		// No WebGL: the manual stays as the page shows it.
		console.warn('The notebook needs WebGL; showing the manual as text.', error);
		return;
	}
	body.dataset.notebook = '';
	hideManualFromKeyboard();
	// Anything that stops the notebook from drawing brings the text manual back.
	function giveUp(error) {
		console.error(error);
		renderer.setAnimationLoop(null);
		renderer.dispose();
		delete body.dataset.notebook;
		hideManualFromKeyboard();
	}
	start(renderer).catch(giveUp);
	// The browser can take the drawing context away (the game has its own on the same page). If it
	// does not hand it back shortly, the manual returns as text.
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
wideLayout.addEventListener('change', function () {
	begin();
	hideManualFromKeyboard();
});
begin();

// While the notebook is in the manual's place (the notebook variant in shell.css, wide layout
// only), the manual's text stays for screen readers, with every answer open; only the keyboard
// skips its links, which are off screen.
function hideManualFromKeyboard() {
	const hidden = 'notebook' in body.dataset && wideLayout.matches;
	for (const control of manual.querySelectorAll('a, summary')) {
		if (hidden) {
			control.tabIndex = -1;
		} else {
			control.removeAttribute('tabindex');
		}
	}
	if (hidden) {
		for (const answer of manual.querySelectorAll('details')) {
			answer.open = true;
		}
	}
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
function readManual() {
	return Array.from(manual.querySelectorAll('section'), function (section) {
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
			note: section.dataset.note || title.toLowerCase(),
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

function readBlueprint(drawing) {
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
		} catch (error) {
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

// ---- Paper and ink, drawn on 2D canvases that become the pages' textures ----

function noiseTile(alphaOf, colourOf) {
	const tile = document.createElement('canvas');
	tile.width = tile.height = 256;
	const context = tile.getContext('2d');
	const pixels = context.createImageData(256, 256);
	for (let i = 0; i < pixels.data.length; i += 4) {
		pixels.data.set(colourOf(), i);
		pixels.data[i + 3] = alphaOf();
	}
	context.putImageData(pixels, 0, 0);
	return { tile, context };
}

// Paper grain: fine dark and light speckles, and a few short fibres.
const grain = (function () {
	const { tile, context } = noiseTile(
		() => Math.random() * 26,
		() => (Math.random() < 0.5 ? [60, 60, 60] : [255, 255, 255])
	);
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

// Worn print: specks of bare paper, laid over the ink where it did not take.
const wear = noiseTile(
	() => (Math.random() < 0.3 ? Math.random() * 215 : 0),
	() => [251, 250, 246]
).tile;

function wearPrint(context, x, y, width, height) {
	context.shadowBlur = 0;
	context.shadowColor = 'transparent';
	context.fillStyle = context.createPattern(wear, 'repeat');
	context.fillRect(x, y, width, height);
	// Larger, softer patches where the ink went on thin.
	const patches = context.createPattern(wear, 'repeat');
	patches.setTransform(new DOMMatrix().scale(7));
	context.globalAlpha = 0.3;
	context.fillStyle = patches;
	context.fillRect(x, y, width, height);
	context.globalAlpha = 1;
}

function drawPaper(context) {
	const width = TEXTURE_WIDTH;
	const height = TEXTURE_HEIGHT;
	context.fillStyle = COLOUR.paper;
	context.fillRect(0, 0, width, height);
	context.fillStyle = context.createPattern(grain, 'repeat');
	context.fillRect(0, 0, width, height);
	// Light from the top left, away from the rings: bright there, cooler at the far corner.
	const light = context.createLinearGradient(0, 0, width, height);
	light.addColorStop(0, 'rgba(255,255,255,.55)');
	light.addColorStop(0.45, 'rgba(255,255,255,0)');
	light.addColorStop(1, 'rgba(84,74,120,.16)');
	context.fillStyle = light;
	context.fillRect(0, 0, width, height);
	// The page dips a little toward the rings.
	const dip = context.createLinearGradient(width, 0, width - 90, 0);
	dip.addColorStop(0, 'rgba(58,54,71,.14)');
	dip.addColorStop(1, 'rgba(58,54,71,0)');
	context.fillStyle = dip;
	context.fillRect(0, 0, width, height);
	// Dotted paper.
	context.fillStyle = 'rgba(58,54,71,.2)';
	for (let y = 30; y < height; y += 34) {
		for (let x = 30; x < width; x += 34) {
			context.beginPath();
			context.arc(x, y, 1.6, 0, Math.PI * 2);
			context.fill();
		}
	}
}

// The holes the rings go through, cut out of the page.
function punchHoles(context) {
	const x = TEXTURE_WIDTH - 22;
	for (let ring = 0; ring < RINGS; ring++) {
		const along = RING_INSET + (ring * (PAGE_HEIGHT - 2 * RING_INSET)) / (RINGS - 1);
		const y = (along / PAGE_HEIGHT) * TEXTURE_HEIGHT;
		context.globalCompositeOperation = 'source-over';
		context.fillStyle = 'rgba(58,54,71,.12)';
		context.beginPath();
		context.arc(x, y, 15, 0, Math.PI * 2);
		context.fill();
		context.globalCompositeOperation = 'destination-out';
		context.fillStyle = '#000';
		context.beginPath();
		context.arc(x, y, 11, 0, Math.PI * 2);
		context.fill();
	}
	context.globalCompositeOperation = 'source-over';
}

function sheetCanvas() {
	const sheet = document.createElement('canvas');
	sheet.width = TEXTURE_WIDTH;
	sheet.height = TEXTURE_HEIGHT;
	const context = sheet.getContext('2d');
	context.beginPath();
	context.roundRect(0, 0, TEXTURE_WIDTH, TEXTURE_HEIGHT, 46);
	context.clip();
	drawPaper(context);
	return { sheet, context };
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

// A short arrow, as drawn with a pen.
function drawHandArrow(context, x, y, length) {
	context.beginPath();
	context.moveTo(x, y);
	context.quadraticCurveTo(x + length / 2, y - 5, x + length, y);
	context.moveTo(x + length - 13, y - 10);
	context.lineTo(x + length, y);
	context.lineTo(x + length - 14, y + 9);
	context.stroke();
}

// The score line at the top of the first page, filled in by hand.
function drawScorecard(context, y) {
	const right = TEXTURE_WIDTH - MARGIN_RIGHT;
	const cells = [
		[MARGIN_LEFT, 'HOLE', SCORECARD.hole],
		[MARGIN_LEFT + 130, 'NAME', SCORECARD.name],
		[right - 300, 'STROKES', ''],
		[right - 130, 'BEST', ''],
	];
	context.strokeStyle = COLOUR.ink;
	context.lineWidth = 3;
	context.strokeRect(MARGIN_LEFT, y, right - MARGIN_LEFT, 96);
	cells.forEach(function ([x, label, value], cell) {
		if (cell > 0) {
			context.beginPath();
			context.moveTo(x, y);
			context.lineTo(x, y + 96);
			context.stroke();
		}
		context.fillStyle = COLOUR.inkSoft;
		context.font = '700 17px Archivo';
		context.fillText(label, x + 22, y + 32);
		context.fillStyle = COLOUR.ink;
		context.font = '800 34px Archivo';
		context.fillText(value, x + 22, y + 76);
	});
	context.fillStyle = COLOUR.flag;
	context.font = '700 54px Caveat';
	context.fillText(SCORECARD.strokes, right - 270, y + 82);
	context.fillText(SCORECARD.best, right - 92, y + 82);
	context.strokeStyle = COLOUR.flag;
	context.lineWidth = 3.5;
	context.beginPath();
	context.ellipse(right - 80, y + 64, 30, 24, -0.15, 0, Math.PI * 2);
	context.stroke();
}

function drawFigure(context, picture, x, y) {
	context.fillStyle = COLOUR.blueprintPaper;
	context.fillRect(x, y, FIGURE_WIDTH, FIGURE_HEIGHT);
	// Squared paper.
	context.strokeStyle = 'rgba(39,71,166,.14)';
	context.lineWidth = 1;
	context.beginPath();
	for (let column = x; column < x + FIGURE_WIDTH; column += 18) {
		context.moveTo(column, y);
		context.lineTo(column, y + FIGURE_HEIGHT);
	}
	for (let row = y; row < y + FIGURE_HEIGHT; row += 18) {
		context.moveTo(x, row);
		context.lineTo(x + FIGURE_WIDTH, row);
	}
	context.stroke();
	if (picture) {
		context.drawImage(picture, x + 10, y + 6, FIGURE_WIDTH - 20, FIGURE_HEIGHT - 12);
	}
	context.strokeStyle = COLOUR.blueprint;
	context.lineWidth = 3;
	context.strokeRect(x, y, FIGURE_WIDTH, FIGURE_HEIGHT);
}

// Draws one section on a sheet with its text at the given scale. Returns the sheet, where its
// figures are, and how far down the text reaches.
function drawPage(page, pictures, pageNumber, pageCount, scale) {
	const { sheet, context } = sheetCanvas();
	const right = TEXTURE_WIDTH - MARGIN_RIGHT;
	const textWidth = right - MARGIN_LEFT - 10;
	const bodyFont = `400 ${30 * scale}px Archivo`;
	const figures = [];
	// Ink soaks into paper: a faint spread around every stroke.
	context.shadowColor = 'rgba(46,42,60,.45)';
	context.shadowBlur = 2.2;
	context.textBaseline = 'alphabetic';
	context.fillStyle = COLOUR.ink;
	context.font = '800 62px Archivo';
	context.fillText(page.heading, MARGIN_LEFT, 170);
	context.fillRect(MARGIN_LEFT, 196, right - MARGIN_LEFT, 3);

	let y = 270;
	let bottom = y;
	if (pageNumber === 1) {
		drawScorecard(context, y);
		y += 180;
	}
	context.fillStyle = COLOUR.ink;
	for (const lead of page.lead) {
		context.font = `700 ${42 * scale}px Archivo`;
		bottom = writeLines(context, lead, MARGIN_LEFT, y, textWidth, 52 * scale) - 52 * scale;
		y = bottom + 70 * scale;
	}
	for (const paragraph of page.paragraphs) {
		context.font = bodyFont;
		bottom = writeLines(context, paragraph, MARGIN_LEFT, y, textWidth, 46 * scale) - 46 * scale;
		y = bottom + 66 * scale;
	}
	if (pageNumber === 1) {
		context.save();
		context.translate(MARGIN_LEFT, y + 30);
		context.rotate(-0.035);
		context.fillStyle = context.strokeStyle = COLOUR.flag;
		context.font = '700 50px Caveat';
		context.fillText(HAND_NOTE, 0, 0);
		context.lineWidth = 4;
		context.lineCap = context.lineJoin = 'round';
		drawHandArrow(context, context.measureText(HAND_NOTE).width + 22, -14, 58);
		context.restore();
		bottom = y + 40;
		y += 120;
	}
	page.entries.forEach(function (entry, index) {
		context.fillStyle = COLOUR.ink;
		context.font = `800 ${30 * scale}px Archivo`;
		if (entry.drawing) {
			// A blueprint with its text beside it, on alternating sides down the page.
			const onRight = index % 2 === 1;
			const figureX = onRight ? right - FIGURE_WIDTH : MARGIN_LEFT;
			const textX = onRight ? MARGIN_LEFT : MARGIN_LEFT + FIGURE_WIDTH + 36;
			const beside = right - MARGIN_LEFT - FIGURE_WIDTH - 36;
			figures.push({ x: figureX, y });
			drawFigure(context, pictures[figures.length - 1], figureX, y);
			context.fillStyle = COLOUR.ink;
			context.fillText(entry.title, textX, y + 78 * scale);
			context.fillRect(textX, y + 78 * scale + 12, context.measureText(entry.title).width, 2.5);
			context.font = `400 ${27 * scale}px Archivo`;
			const textEnd = writeLines(context, entry.text, textX, y + 138 * scale, beside, 40 * scale);
			bottom = Math.max(y + FIGURE_HEIGHT, textEnd - 40 * scale + 8);
			y = bottom + FIGURE_GAP;
		} else {
			context.fillText(entry.title, MARGIN_LEFT, y);
			context.fillRect(MARGIN_LEFT, y + 12, context.measureText(entry.title).width, 2.5);
			context.font = bodyFont;
			bottom = writeLines(context, entry.text, MARGIN_LEFT, y + 58 * scale, textWidth, 44 * scale) - 44 * scale;
			y = bottom + 84 * scale;
		}
	});
	context.fillStyle = COLOUR.inkSoft;
	context.font = '700 18px Archivo';
	context.fillText(`${pageNumber} / ${pageCount}`, MARGIN_LEFT, TEXTURE_HEIGHT - 56);
	wearPrint(context, 0, 0, TEXTURE_WIDTH, TEXTURE_HEIGHT);
	punchHoles(context);
	return { sheet, context, figures, bottom };
}

// The section drawn at the largest text size that fits its page.
function fitPage(page, pictures, pageNumber, pageCount) {
	let drawn = null;
	for (const scale of TEXT_SCALES) {
		drawn = drawPage(page, pictures, pageNumber, pageCount, scale);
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

// A sticky note with the section's name written by hand.
function drawNote(label, [colour, tilt]) {
	const note = document.createElement('canvas');
	note.width = 320;
	note.height = 340;
	const context = note.getContext('2d');
	context.translate(160, 170);
	context.rotate(tilt);
	context.fillStyle = colour;
	context.fillRect(-138, -150, 276, 300);
	// Lighter at its free end, a touch darker where it is glued down.
	const shade = context.createLinearGradient(0, -150, 0, 150);
	shade.addColorStop(0, 'rgba(255,255,255,.28)');
	shade.addColorStop(0.55, 'rgba(255,255,255,0)');
	shade.addColorStop(1, 'rgba(58,54,71,.1)');
	context.fillStyle = shade;
	context.fillRect(-138, -150, 276, 300);
	context.fillStyle = COLOUR.sky;
	context.textAlign = 'center';
	// Only the top of the note shows above the page: one line, or two short ones.
	const words = label.split(' ');
	const twoLines = words.length > 2;
	context.font = `700 ${twoLines ? 70 : 84}px Caveat`;
	if (twoLines) {
		context.fillText(words.slice(0, 2).join(' '), 0, -58);
		context.fillText(words.slice(2).join(' '), 6, 8);
	} else {
		context.fillText(label, 0, -30);
	}
	const underline = twoLines ? 30 : -6;
	context.strokeStyle = COLOUR.flag;
	context.lineWidth = 5;
	context.lineCap = 'round';
	context.beginPath();
	context.moveTo(-70, underline);
	context.quadraticCurveTo(0, underline - 9, 74, underline + 3);
	context.stroke();
	return note;
}

// ---- The scene ----

async function start(renderer) {
	const scene = new Scene();
	const camera = new PerspectiveCamera(16, 1, 0.1, 200);
	// The camera looks almost straight down at this point, from its home above it.
	const lookAt = new Vector3(CENTRE, 0, -0.16);
	const home = new Vector3();
	const eye = new Vector3();
	const eyeTarget = new Vector3();
	// The whole notebook hangs from a pivot at its own centre, so it can slide and turn about itself.
	const pivot = new Group();
	const book = new Group();
	pivot.position.set(CENTRE, 0, 0);
	book.position.set(-CENTRE, 0, 0);
	pivot.add(book);
	scene.add(pivot);

	renderer.setPixelRatio(Math.min(2, window.devicePixelRatio || 1));
	renderer.shadowMap.enabled = true;
	renderer.shadowMap.type = PCFSoftShadowMap;
	// Painted light, as in the game (GDD ART-01): a strong flat tone everywhere, and a sun that only
	// casts shadows. It stands to the right and toward the top of the page, so a shadow falls at 45
	// degrees on screen, down and to the left. It stands higher than the game's sun (about 59
	// degrees up, not 45): a shadow is 0.6 times as long as the thing is high, a slim edge under the notebook.
	scene.add(new AmbientLight('#ffffff', 2.1));
	const sun = new DirectionalLight('#ffffff', 1.5);
	sun.position.set(CENTRE + 3.4, 8, -3.4);
	sun.target.position.set(CENTRE, 0, 0);
	scene.add(sun.target);
	sun.castShadow = true;
	sun.shadow.mapSize.set(2048, 2048);
	Object.assign(sun.shadow.camera, { left: -6, right: 6, top: 6, bottom: -6, near: 1, far: 30 });
	sun.shadow.radius = 1.5; // a crisp edge, like the game's shadows
	sun.shadow.intensity = 0.5; // every shadow stays light: on the ground, the covers and under the pencil
	scene.add(sun);
	const ground = new Mesh(new PlaneGeometry(40, 40), new ShadowMaterial({ opacity: SHADOW }));
	ground.rotation.x = -Math.PI / 2;
	ground.position.y = -0.085; // just under the back cover
	ground.receiveShadow = true;
	scene.add(ground);

	buildCovers(book);
	buildRings(book);
	buildPencil(book);

	// The fonts must be in before any text is drawn on a canvas.
	const fonts = ['400 30px Archivo', '700 30px Archivo', '800 30px Archivo', '700 30px Caveat'];
	await Promise.all(fonts.map((font) => document.fonts.load(font)));

	const pages = readManual();
	const anisotropy = renderer.capabilities.getMaxAnisotropy();
	const blankSide = drawBlankSide();
	const sheets = [];
	const noteMeshes = [];
	let live = null; // the page whose blueprints keep moving: one page only, the last that has any
	for (const [index, page] of pages.entries()) {
		const blueprints = page.entries.filter((entry) => entry.drawing).map((entry) => readBlueprint(entry.drawing));
		// The page opens on each blueprint a little way into its loop, so none starts out empty.
		const pictures = await Promise.all(blueprints.map((blueprint) => loadBlueprint(blueprint, blueprint.seconds * 0.4)));
		const drawn = fitPage(page, pictures, index + 1, pages.length);
		const pageTexture = textureOf(drawn.sheet, anisotropy);
		if (blueprints.length > 0 && !reducedMotion.matches) {
			live = { index, blueprints, drawn, texture: pageTexture, busy: false };
			// Redrawn many times a second: skip the smaller copies a still texture would get.
			pageTexture.generateMipmaps = false;
			pageTexture.minFilter = LinearFilter;
		}
		// The notes sit side by side along the top, the first page's nearest the free edge.
		const noteStart = HINGE + 0.34 + (pages.length - 1 - index) * 0.67;
		const note = drawNote(page.note, NOTES[index % NOTES.length]);
		const pageStrip = stripGeometry(HINGE, HINGE + PAGE_WIDTH, -PAGE_HEIGHT / 2, PAGE_HEIGHT / 2);
		const noteStrip = stripGeometry(noteStart, noteStart + 0.62, -PAGE_HEIGHT / 2 - 0.4, -PAGE_HEIGHT / 2 + 0.26);
		const pageSides = twoSided(pageStrip, pageTexture, textureOf(blankSide, anisotropy, true));
		const noteSides = twoSided(noteStrip, textureOf(note, anisotropy), textureOf(note, anisotropy, true));
		for (const mesh of noteSides.children) {
			mesh.castShadow = false; // a note is too light a thing for a shadow of its own
			mesh.userData.page = index;
			noteMeshes.push(mesh);
		}
		book.add(pageSides, noteSides);
		const above = pages.length - index;
		sheets.push({
			pageStrip,
			noteStrip,
			materials: [...pageSides.children, ...noteSides.children].map((mesh) => mesh.material),
			turned: 0, // 0 = lying on the notebook, 1 = folded all the way under it
			target: 0,
			wait: 0,
			placedAt: -1,
			restY: STACK + above * SHEET,
			foldedY: -0.033 - above * 0.004,
		});
	}

	// ---- Turning pages ----

	let current = 0;
	function open(index) {
		current = Math.max(0, Math.min(sheets.length - 1, index));
		// Pages leave or come back one after the other, not as one slab.
		const leaving = sheets.filter((sheet, at) => at < current && sheet.target === 0);
		const returning = sheets.filter((sheet, at) => at >= current && sheet.target === 1).reverse();
		leaving.forEach(function (sheet, order) {
			sheet.target = 1;
			sheet.wait = order * TURN_STAGGER;
		});
		returning.forEach(function (sheet, order) {
			sheet.target = 0;
			sheet.wait = order * TURN_STAGGER;
		});
	}
	// Starts and lands gently.
	const ease = (t) => t * t * t * (t * (t * 6 - 15) + 10);

	function turnPages(seconds) {
		let moving = false;
		for (const sheet of sheets) {
			if (sheet.wait > 0 && !reducedMotion.matches) {
				sheet.wait -= seconds;
				moving = true;
			} else if (sheet.turned !== sheet.target) {
				// Whoever asked for less motion gets the page at once, with no flip.
				const step = reducedMotion.matches ? 1 : seconds / TURN_SECONDS;
				sheet.turned = sheet.target > sheet.turned ? Math.min(1, sheet.turned + step) : Math.max(0, sheet.turned - step);
				moving = true;
			}
			if (sheet.placedAt === sheet.turned) {
				continue;
			}
			sheet.placedAt = sheet.turned;
			const turned = ease(sheet.turned);
			bendStrip(sheet.pageStrip, turned, sheet.restY, sheet.foldedY);
			bendStrip(sheet.noteStrip, turned, sheet.restY + 0.006, sheet.foldedY + 0.006);
			// Painted light: a page standing up turns its face from the sun and darkens a little.
			const tone = 1 - 0.22 * Math.sin(turned * Math.PI);
			for (const material of sheet.materials) {
				material.color.setScalar(tone);
			}
		}
		return moving;
	}

	// ---- The entrance ----
	// Like a notebook pushed across a table: it slides in from the right along one line, turned
	// about 12 degrees, and glides to a stop; a moment later it straightens about its own centre,
	// swinging a little past straight before it settles. Last, it lifts a little off the table and
	// its shadow comes in under it. It waits, out of sight, for the game's
	// half to fade in: the delay goes with the "rise" delays in shell.html.
	const ENTRANCE_DELAY = 1.9;
	const ENTRANCE_END = 4;
	const SLIDE_FROM = 5.2;
	const SLIDE_RATE = 8; // a critically damped spring: in place after about 0.85 s
	const TURN_FROM = 0.21;
	const TURN_AFTER = 0.98; // when the turn begins, once the slide has stopped
	const TURN_RATE = 10;
	const TURN_DAMPING = 0.4; // loose enough to swing about 3 degrees past straight
	const LIFT_AFTER = 2.15; // when the lift begins: a short rest after the turn has settled
	const LIFT_SECONDS = 1.1;
	// Seconds since the notebook appeared.
	let entrance = reducedMotion.matches ? ENTRANCE_END : -ENTRANCE_DELAY;
	pivot.position.y = LIFT; // where it rests; the entrance starts it lower

	function enter(seconds) {
		if (entrance >= ENTRANCE_END) {
			return false;
		}
		entrance = Math.min(ENTRANCE_END, entrance + seconds);
		pivot.visible = entrance >= 0; // a very wide window would show it waiting at the edge
		const shown = Math.max(0, entrance);
		const since = Math.max(0, shown - TURN_AFTER);
		const damping = TURN_DAMPING * TURN_RATE;
		const swing = TURN_RATE * Math.sqrt(1 - TURN_DAMPING * TURN_DAMPING);
		const slide = (1 + SLIDE_RATE * shown) * Math.exp(-SLIDE_RATE * shown) * SLIDE_FROM;
		const turn = TURN_FROM * Math.exp(-damping * since) * (Math.cos(swing * since) + (damping / swing) * Math.sin(swing * since));
		const lifted = ease(Math.min(1, Math.max(0, (shown - LIFT_AFTER) / LIFT_SECONDS)));
		const done = entrance >= ENTRANCE_END;
		pivot.position.x = CENTRE + (done ? 0 : slide);
		pivot.rotation.y = done ? 0 : turn;
		pivot.position.y = LIFT * lifted;
		ground.material.opacity = SHADOW * lifted;
		return true;
	}

	// ---- The moving blueprints ----

	let hovered = false;
	function blueprintsInView() {
		if (!live || live.busy || sheets.some((sheet) => sheet.turned !== sheet.target)) {
			return false;
		}
		// Once the game runs it gets the frames: the blueprints only move under the pointer.
		if ('started' in body.dataset && !hovered) {
			return false;
		}
		return current === live.index;
	}

	async function redrawBlueprints() {
		live.busy = true;
		const now = performance.now() / 1000;
		const pictures = await Promise.all(live.blueprints.map((blueprint) => loadBlueprint(blueprint, now % blueprint.seconds)));
		const { context, figures } = live.drawn;
		pictures.forEach(function (picture, index) {
			if (picture) {
				const { x, y } = figures[index];
				drawFigure(context, picture, x, y);
				wearPrint(context, x - 2, y - 2, FIGURE_WIDTH + 4, FIGURE_HEIGHT + 4);
			}
		});
		live.texture.needsUpdate = true;
		live.busy = false;
		changed = true;
	}

	// ---- Frames ----
	// Drawn only when something moved, so a resting notebook costs the game nothing.

	const pointer = new Vector2();
	let changed = true;
	let last = performance.now();

	function inView() {
		return !document.hidden && wideLayout.matches;
	}

	function frame(time) {
		const seconds = Math.min(0.05, (time - last) / 1000);
		last = time;
		if (!inView()) {
			changed = true; // draw as soon as it is back
			return;
		}
		let moving = changed;
		changed = false;
		moving = enter(seconds) || moving;
		moving = turnPages(seconds) || moving;
		// The view leans a little toward the pointer, for depth (not for whoever asked for less motion).
		const lean = reducedMotion.matches ? 0 : 1;
		eyeTarget.set(home.x + pointer.x * 2.4 * lean, home.y, home.z + pointer.y * 2 * lean);
		if (eye.distanceToSquared(eyeTarget) > 1e-7) {
			eye.lerp(eyeTarget, 1 - Math.exp(-3.7 * seconds));
			moving = true;
		}
		// As often as the pictures load: each redraw starts the next.
		if (blueprintsInView()) {
			redrawBlueprints();
		}
		if (!moving) {
			return;
		}
		camera.position.copy(eye);
		camera.up.set(0, 0, -1); // looking down: this keeps the top of the page up on screen
		camera.lookAt(lookAt);
		renderer.render(scene, camera);
	}

	function resize() {
		const width = host.clientWidth;
		const height = host.clientHeight;
		if (width === 0 || height === 0) {
			return;
		}
		renderer.setSize(width, height, false);
		camera.aspect = width / height;
		// Pull back until the notebook, its rings and its notes fit, in a wide space or a tall one.
		const span = Math.max(5.3, 4.3 / camera.aspect);
		const distance = span / (2 * Math.tan((camera.fov * Math.PI) / 360));
		home.set(CENTRE, distance * 0.994, distance * 0.11);
		eye.copy(home);
		camera.updateProjectionMatrix();
		changed = true;
	}

	// ---- Input: a click on a note opens its page; with the keyboard, the arrow keys turn pages ----

	const raycaster = new Raycaster();
	function noteUnder(event) {
		const box = canvas.getBoundingClientRect();
		const point = new Vector2(((event.clientX - box.left) / box.width) * 2 - 1, 1 - ((event.clientY - box.top) / box.height) * 2);
		raycaster.setFromCamera(point, camera);
		const hit = raycaster.intersectObjects(noteMeshes)[0];
		return hit ? hit.object.userData.page : null;
	}
	canvas.addEventListener('pointermove', function (event) {
		if (event.pointerType !== 'mouse') {
			return;
		}
		const box = canvas.getBoundingClientRect();
		hovered = true;
		pointer.set(((event.clientX - box.left) / box.width) * 2 - 1, ((event.clientY - box.top) / box.height) * 2 - 1);
		canvas.style.cursor = noteUnder(event) === null ? 'default' : 'pointer';
	});
	canvas.addEventListener('pointerleave', function () {
		hovered = false;
		pointer.set(0, 0);
	});
	canvas.addEventListener('click', function (event) {
		const page = noteUnder(event);
		if (page !== null) {
			open(page);
		}
	});
	canvas.addEventListener('keydown', function (event) {
		if (event.key === 'ArrowRight' || event.key === 'ArrowLeft') {
			open(current + (event.key === 'ArrowRight' ? 1 : -1));
			event.preventDefault();
		}
	});

	// Sent when the drawing context comes back: everything must be drawn again.
	canvas.addEventListener('redraw', () => (changed = true));
	new ResizeObserver(resize).observe(host);
	resize();
	renderer.setAnimationLoop(frame);
}

function buildCovers(book) {
	const centre = -(HINGE + PAGE_WIDTH / 2);
	const parts = [
		// The two hard covers, the front one folded back under the notebook, and the block of pages.
		[PAGE_WIDTH + 0.1, 0.03, PAGE_HEIGHT + 0.12, COLOUR.cover, centre, -0.015],
		[PAGE_WIDTH + 0.1, 0.03, PAGE_HEIGHT + 0.12, COLOUR.coverBack, centre, -0.068],
		[PAGE_WIDTH - 0.2, STACK, PAGE_HEIGHT, COLOUR.pageBlock, centre - 0.1, STACK / 2],
	];
	for (const [width, height, depth, colour, x, y] of parts) {
		const mesh = new Mesh(new BoxGeometry(width, height, depth), new MeshLambertMaterial({ color: colour, flatShading: true }));
		mesh.position.set(x, y, 0);
		mesh.castShadow = mesh.receiveShadow = true;
		book.add(mesh);
	}
}

function buildRings(book) {
	const geometry = new TorusGeometry(0.155, 0.018, 6, 16);
	const material = new MeshLambertMaterial({ color: COLOUR.ring, flatShading: true });
	for (let index = 0; index < RINGS; index++) {
		const ring = new Mesh(geometry, material);
		const along = RING_INSET + (index * (PAGE_HEIGHT - 2 * RING_INSET)) / (RINGS - 1);
		ring.position.set(0, 0.06, -PAGE_HEIGHT / 2 + along);
		ring.castShadow = true;
		book.add(ring);
	}
}

// A pencil slid through the rings: six-sided, yellow and black, with a metal band and an eraser.
function buildPencil(book) {
	const pencil = new Group();
	const radius = 0.062;
	const bands = document.createElement('canvas');
	bands.width = 6;
	bands.height = 1;
	const context = bands.getContext('2d');
	for (let side = 0; side < 6; side++) {
		context.fillStyle = side % 2 ? '#2A2735' : '#F2C230';
		context.fillRect(side, 0, 1, 1);
	}
	const bandTexture = new CanvasTexture(bands);
	bandTexture.colorSpace = SRGBColorSpace;
	bandTexture.magFilter = bandTexture.minFilter = NearestFilter;
	bandTexture.generateMipmaps = false;
	const parts = [
		// The body, the metal band, the eraser, the sharpened wood and the lead.
		[new CylinderGeometry(radius, radius, 2.7, 6, 1, true), new MeshLambertMaterial({ map: bandTexture, flatShading: true }), 0],
		[new CylinderGeometry(radius * 1.02, radius * 1.02, 0.13, 24), new MeshLambertMaterial({ color: '#C9CCD3' }), -1.415],
		[new CylinderGeometry(radius * 0.94, radius * 0.94, 0.15, 24), new MeshLambertMaterial({ color: '#E9879A' }), -1.555],
		[new ConeGeometry(radius * 0.96, 0.24, 24, 1, true), new MeshBasicMaterial({ color: '#E6C894' }), 1.47],
		[new ConeGeometry(radius * 0.37, 0.09, 24, 1, true), new MeshBasicMaterial({ color: COLOUR.sky }), 1.546],
	];
	for (const [geometry, material, along] of parts) {
		const mesh = new Mesh(geometry, material);
		mesh.position.y = along;
		mesh.castShadow = true;
		pencil.add(mesh);
	}
	pencil.rotation.x = Math.PI / 2; // lying along the binding, the eraser toward the top of the page
	pencil.rotation.y = 0.5; // a yellow face and a black one toward the reader
	pencil.position.set(0.045, 0.068, 0.06);
	book.add(pencil);
}

function textureOf(source, anisotropy, mirrored = false) {
	const texture = new CanvasTexture(source);
	texture.colorSpace = SRGBColorSpace;
	texture.anisotropy = anisotropy;
	if (mirrored) {
		texture.wrapS = RepeatWrapping;
		texture.repeat.x = -1;
		texture.offset.x = 1;
	}
	return texture;
}

// A strip of quads lying from `near` to `far` (distances from the binding) and from `top` to
// `bottom` along it. bendStrip() moves its points as the page turns.
function stripGeometry(near, far, top, bottom) {
	const geometry = new BufferGeometry();
	const position = new Float32Array((COLUMNS + 1) * 2 * 3);
	const uv = new Float32Array((COLUMNS + 1) * 2 * 2);
	const index = [];
	for (let column = 0; column <= COLUMNS; column++) {
		const u = 1 - column / COLUMNS;
		uv.set([u, 1, u, 0], column * 4);
		if (column < COLUMNS) {
			const a = column * 2;
			index.push(a, a + 1, a + 2, a + 1, a + 3, a + 2);
		}
	}
	geometry.setAttribute('position', new BufferAttribute(position, 3));
	geometry.setAttribute('uv', new BufferAttribute(uv, 2));
	geometry.setIndex(index);
	geometry.userData = { near, far, top, bottom };
	return geometry;
}

// turned: 0 = lying on the notebook, 1 = folded all the way round and under it. The far edge lags
// behind the binding, so the page bends while it turns.
function bendStrip(geometry, turned, restY, foldedY) {
	const { near, far, top, bottom } = geometry.userData;
	const position = geometry.attributes.position;
	const angle = turned * Math.PI * 2;
	const curl = Math.sin(turned * Math.PI) * 0.8;
	const step = PAGE_WIDTH / 120;
	// Walk along the bent page from the binding, a short step at a time.
	let x = Math.cos(angle) * HINGE;
	let y = restY + (foldedY - restY) * turned + Math.sin(angle) * HINGE;
	let walked = HINGE;
	for (let column = 0; column <= COLUMNS; column++) {
		const distance = near + ((far - near) * column) / COLUMNS;
		while (walked < distance - 1e-6) {
			const next = Math.min(distance, walked + step);
			const slope = angle - curl * Math.pow((walked - HINGE) / PAGE_WIDTH, 1.6);
			x += Math.cos(slope) * (next - walked);
			y += Math.sin(slope) * (next - walked);
			walked = next;
		}
		position.setXYZ(column * 2, -x, y, top);
		position.setXYZ(column * 2 + 1, -x, y, bottom);
	}
	position.needsUpdate = true;
	geometry.computeBoundingSphere();
}

// A sheet with a different picture on each face.
function twoSided(geometry, front, back) {
	const sides = new Group();
	for (const [map, side] of [
		[front, BackSide],
		[back, FrontSide],
	]) {
		const mesh = new Mesh(geometry, new MeshBasicMaterial({ map, side, transparent: true, alphaTest: 0.5 }));
		mesh.castShadow = true;
		sides.add(mesh);
	}
	return sides;
}
