// Runs the web shell: starts the manual, the languages, the author's card and their 3D drawing, then loads the
// game behind the landing screen, starts it on Play and keeps the canvas the size of its frame.
// Bundled and inlined into web/shell.html after GODOT_CONFIG and GODOT_THREADS_ENABLED, which
// Godot sets, and after the engine's own script, which defines Engine.
/* global Engine, GODOT_CONFIG, GODOT_THREADS_ENABLED */
import { startCard } from './card.js';
import { startFocusRing } from './focus.js';
import { onLanguageChange, startLanguages, translate } from './language.js';
import { startManual } from './manual.js';
import { startNotebook } from './notebook.js';

const body = document.body;
const canvas = document.getElementById('canvas');
const playButton = document.getElementById('play');
const playLabel = document.getElementById('play-label');
const notice = document.getElementById('notice');
const stage = document.getElementById('game');
const frame = document.getElementById('frame');
const pictureWindow = document.getElementById('window');
const picture = document.getElementById('picture');
const curtain = document.getElementById('curtain');
const credit = document.getElementById('credit');
const stillMotion = window.matchMedia('(prefers-reduced-motion: reduce)');

// The hand-over on Play: the picture's window takes the frame's shape, then fades over the game.
const MORPH_DELAY_MS = 250; // the title and Play start leaving first
const MORPH_MS = 1000;
const MORPH_ARCH_UNTIL = 0.6; // the share of the morph in which the top is still a half circle
const MORPH_EASING = 'cubic-bezier(0.65, 0, 0.35, 1)';
const REVEAL_MS = 700;

// What Play and the notice say, kept as keys so both follow a change of language.
let label = { key: 'play.loading', values: {} };
let failure = null;

function write() {
	playLabel.textContent = translate(label.key, label.values);
	if (failure) {
		const reason = failure.key ? translate(failure.key, failure.values) : failure.text;
		notice.textContent = translate('error.start', { reason });
	}
}

function say(key, values = {}) {
	label = { key, values };
	write();
}

// The states the styles react to: see the custom variants in shell.css.
// `reason` is a locale key with its values, or an Error from the engine (shown as it comes).
function fail(reason) {
	console.error(reason);
	failure = reason instanceof Error ? { text: reason.message } : reason;
	delete body.dataset.started;
	delete body.dataset.running;
	lowerCurtain();
	// Shown first, so the alert is on screen when its text changes.
	body.dataset.failed = '';
	write();
}

// Godot reads the canvas's pixel size every frame (resize policy 0), so the shell keeps it
// equal to its own size on screen (the frame's, less its border).
function fitCanvas() {
	const box = canvas.getBoundingClientRect();
	const scale = window.devicePixelRatio || 1;
	const width = Math.max(1, Math.round(box.width * scale));
	const height = Math.max(1, Math.round(box.height * scale));
	if (canvas.width !== width || canvas.height !== height) {
		canvas.width = width;
		canvas.height = height;
	}
}

// An element's corner radii in pixels, as a border-radius value: the arch's are shares of its box.
function radiiOf(element, box) {
	const style = getComputedStyle(element);
	const across = [];
	const down = [];
	for (const corner of ['TopLeft', 'TopRight', 'BottomRight', 'BottomLeft']) {
		const [x, y = x] = style[`border${corner}Radius`].split(' ');
		const pixels = (value, side) => (value.endsWith('%') ? (parseFloat(value) / 100) * side : parseFloat(value));
		across.push(`${pixels(x, box.width)}px`);
		down.push(`${pixels(y, box.height)}px`);
	}
	return `${across.join(' ')} / ${down.join(' ')}`;
}

// Where an element is on the stage, as the curtain's own place and shape.
function shapeOf(element) {
	const box = element.getBoundingClientRect();
	const origin = stage.getBoundingClientRect();
	return {
		left: `${box.left - origin.left}px`,
		top: `${box.top - origin.top}px`,
		width: `${box.width}px`,
		height: `${box.height}px`,
		borderRadius: radiiOf(element, box),
	};
}

// Moves the picture from its window into the curtain, and the curtain from the window's shape to
// the frame's. Settles once it covers the frame; at once when motion is reduced.
function raiseCurtain() {
	if (stillMotion.matches) {
		return Promise.resolve();
	}
	const from = shapeOf(pictureWindow);
	const to = shapeOf(frame);
	// Grown to the frame's size with the arch's half circle still on top: the top squares last.
	const halfWidth = `${parseFloat(to.width) / 2}px`;
	const [across, down] = to.borderRadius.split(' / ').map((radii) => radii.split(' '));
	const grown = {
		...to,
		borderRadius: `${halfWidth} ${halfWidth} ${across[2]} ${across[3]} / ${halfWidth} ${halfWidth} ${down[2]} ${down[3]}`,
		offset: MORPH_ARCH_UNTIL,
	};
	curtain.append(picture);
	curtain.hidden = false;
	const morph = curtain.animate([from, grown, to], {
		delay: MORPH_DELAY_MS,
		duration: MORPH_MS,
		easing: MORPH_EASING,
		fill: 'both',
	});
	return morph.finished;
}

// Fades the curtain away over the game, then puts the picture back in its window.
function dropCurtain() {
	if (curtain.hidden) {
		return;
	}
	curtain.animate({ opacity: [1, 0] }, { duration: REVEAL_MS, easing: 'ease-out', fill: 'forwards' }).finished.then(
		lowerCurtain,
		() => {},
	);
}

function lowerCurtain() {
	for (const animation of curtain.getAnimations()) {
		animation.cancel();
	}
	curtain.hidden = true;
	pictureWindow.append(picture);
}

// On a phone the frame ends above the credit, which can take one line or two: --foot is how
// far from the stage's foot that is. The credit's own padding is the gap between them.
function leaveFootRoom() {
	// Measured in the layout, not on screen: the credit may still be rising into place.
	const foot = credit.offsetParent.clientHeight - credit.offsetTop;
	stage.style.setProperty('--foot', `${Math.max(0, foot)}px`);
}

function startGame() {
	if (typeof Engine === 'undefined') {
		fail({ key: 'error.download', values: {} });
		return;
	}
	const missing = Engine.getMissingFeatures({ threads: GODOT_THREADS_ENABLED });
	if (missing.length !== 0) {
		fail({ key: 'error.missing', values: { features: missing.join(', ') } });
		return;
	}

	let loaded = false;
	const engine = new Engine({
		...GODOT_CONFIG,
		canvas,
		canvasResizePolicy: 0,
		onProgress(current, total) {
			// The engine can report once more after everything is in: "Play" must stay.
			// 100% only shows as "Play", once everything is really in.
			if (!loaded && total > 0) {
				say('play.progress', { percent: Math.min(99, Math.floor((current / total) * 100)) });
			}
		},
	});
	const executable = GODOT_CONFIG.executable;
	const pack = GODOT_CONFIG.mainPack || `${executable}.pck`;

	// Download the engine and the game while the player reads; start only on Play, which is
	// also the gesture browsers want before they allow sound.
	// The engine's own download is in the list because init() never settles when it fails.
	const engineFile = Engine.load(executable, (GODOT_CONFIG.fileSizes || {})[`${executable}.wasm`]);
	Promise.all([engineFile, engine.init(executable), engine.preloadFile(pack, pack)]).then(function () {
		loaded = true;
		say('play.play');
		playButton.disabled = false;
	}, fail);

	playButton.addEventListener('click', function () {
		playButton.disabled = true;
		body.dataset.started = '';
		// The canvas takes the keyboard only once it shows the game.
		canvas.tabIndex = 0;
		leaveFootRoom();
		window.addEventListener('resize', leaveFootRoom);
		fitCanvas();
		new ResizeObserver(fitCanvas).observe(canvas);
		window.addEventListener('resize', fitCanvas);
		// The engine starts once the picture has taken the frame's shape: starting it holds the page
		// for a moment, which would freeze the picture mid-way.
		raiseCurtain()
			.then(() => engine.start({ args: ['--main-pack', pack].concat(GODOT_CONFIG.args || []) }))
			.then(function () {
				// Two frames, so the game is drawn, not its first clear, when the picture fades over it.
				requestAnimationFrame(() =>
					requestAnimationFrame(function () {
						body.dataset.running = '';
						dropCurtain();
					}),
				);
				canvas.focus();
			}, fail);
	});
}

onLanguageChange(write);
startLanguages();
startManual();
startCard();
startNotebook();
startFocusRing();
startGame();
