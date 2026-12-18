// Runs the web shell: loads the game behind the landing screen, starts it on Play, keeps the
// canvas the size of its frame, and marks the manual's section in view.
// Inlined into web/shell.html after GODOT_CONFIG and GODOT_THREADS_ENABLED (set by Godot).
(function () {
	const body = document.body;
	const canvas = document.getElementById('canvas');
	const playButton = document.getElementById('play');
	const notice = document.getElementById('notice');
	const manual = document.getElementById('manual');

	// The states the styles react to: see the custom variants in shell.css.
	function fail(error) {
		console.error(error);
		const reason = error instanceof Error ? error.message : String(error);
		delete body.dataset.started;
		delete body.dataset.running;
		// Shown first, so the alert is on screen when its text changes.
		body.dataset.failed = '';
		notice.textContent = `The game could not start. ${reason}`;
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

	let loaded = false;

	function showProgress(current, total) {
		// The engine can report once more after everything is in: "Play" must stay.
		if (!loaded && total > 0) {
			// 100% only shows as "Play", once everything is really in.
			const percent = Math.min(99, Math.floor((current / total) * 100));
			playButton.textContent = `Loading ${percent}%`;
		}
	}

	function watchSections() {
		const links = Array.from(document.querySelectorAll('[data-nav]'));
		const nav = links[0].closest('nav');
		const strip = links[0].parentElement;
		function mark() {
			// The current section is the last one whose top has passed under the navigation.
			const line = nav.getBoundingClientRect().bottom + 24;
			let current = links[0];
			for (const link of links) {
				const section = document.getElementById(link.hash.slice(1));
				if (section.getBoundingClientRect().top <= line) {
					current = link;
				}
			}
			// On a tall window the last section never climbs that far: the end of the scroll is it.
			if (manual.scrollTop > 0 && manual.scrollTop + manual.clientHeight >= manual.scrollHeight - 1) {
				current = links[links.length - 1];
			}
			if (current.getAttribute('aria-current') === 'true') {
				return;
			}
			for (const link of links) {
				link.removeAttribute('aria-current');
			}
			current.setAttribute('aria-current', 'true');
			// On a narrow screen the links scroll sideways: keep the current one in sight.
			strip.scrollTo({ left: current.offsetLeft, behavior: 'smooth' });
		}
		// Capture: the manual scrolls in its own box, and scroll does not bubble.
		document.addEventListener('scroll', mark, { capture: true, passive: true });
		window.addEventListener('resize', mark);
		mark();
	}

	// On a phone the manual is a sheet over the game page: "Manual" opens it, "Close" and
	// Escape put it away. While it is open the page under it is out of reach (inert).
	function watchManual() {
		const game = document.getElementById('game');
		const openButton = document.getElementById('open-manual');
		const closeButton = document.getElementById('close-manual');
		function show(open, moveFocus = true) {
			game.inert = open;
			openButton.setAttribute('aria-expanded', String(open));
			if (!moveFocus) {
				delete body.dataset.manual;
			} else if (open) {
				body.dataset.manual = '';
				// Two frames later: the button cannot take the focus until its fade-in has begun.
				requestAnimationFrame(() => requestAnimationFrame(() => closeButton.focus()));
			} else {
				delete body.dataset.manual;
				openButton.focus();
			}
		}
		// The wide layout has no sheet: if the window grows into it, put an open one away.
		window.matchMedia('(min-width: 64rem)').addEventListener('change', function (event) {
			if (event.matches && 'manual' in body.dataset) {
				show(false, false);
			}
		});
		openButton.addEventListener('click', () => show(true));
		closeButton.addEventListener('click', () => show(false));
		document.addEventListener('keydown', function (event) {
			if (event.key === 'Escape' && 'manual' in body.dataset) {
				show(false);
			}
		});
	}

	watchSections();
	watchManual();

	if (typeof Engine === 'undefined') {
		fail(new Error('The game engine did not download. Check the connection and reload the page.'));
		return;
	}

	const missing = Engine.getMissingFeatures({ threads: GODOT_THREADS_ENABLED });
	if (missing.length !== 0) {
		fail(new Error(`This browser is missing: ${missing.join(', ')}.`));
		return;
	}

	const engine = new Engine(
		Object.assign({}, GODOT_CONFIG, {
			canvas: canvas,
			canvasResizePolicy: 0,
			onProgress: showProgress,
		})
	);
	const executable = GODOT_CONFIG.executable;
	const pack = GODOT_CONFIG.mainPack || `${executable}.pck`;

	// Download the engine and the game while the player reads; start only on Play, which is
	// also the gesture browsers want before they allow sound.
	// The engine's own download is in the list because init() never settles when it fails.
	const engineFile = Engine.load(executable, (GODOT_CONFIG.fileSizes || {})[`${executable}.wasm`]);
	Promise.all([
		engineFile,
		engine.init(executable),
		engine.preloadFile(pack, pack),
	]).then(function () {
		loaded = true;
		playButton.textContent = 'Play';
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
		engine
			.start({ args: ['--main-pack', pack].concat(GODOT_CONFIG.args || []) })
			.then(function () {
				// Two frames, so the canvas appears with the game drawn, not its first clear.
				requestAnimationFrame(() => requestAnimationFrame(() => (body.dataset.running = '')));
				canvas.focus();
			}, fail);
	});
})();
