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
		fitCanvas();
		new ResizeObserver(fitCanvas).observe(canvas);
		window.addEventListener('resize', fitCanvas);
		engine.start({ args: ['--main-pack', pack].concat(GODOT_CONFIG.args || []) }).then(function () {
			// Two frames, so the canvas appears with the game drawn, not its first clear.
			requestAnimationFrame(() => requestAnimationFrame(() => (body.dataset.running = '')));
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
