// The manual: a notebook, one section to a page, turned by a vertical swipe, the wheel, the
// arrow keys or the tabs. On a wide screen it lies beside the game. On a phone it waits under
// the screen: "?" brings it up, the sticker in its corner and Escape put it away.

// How far a page must be pulled (as a share of a full turn) for the turn to complete on release.
const TURN_AT = 0.35;
// A pointer must travel this far, in pixels, before it takes hold of the page: a click stays a click.
const DRAG_SLOP = 8;
// The wheel lets go of the page this long after its last step.
const WHEEL_REST_MS = 140;
// Longer than the turn's transition (duration-450 in shell.html): the fallback when no
// transitionend comes, as when the page did not move.
const SETTLE_MS = 600;

const wide = window.matchMedia('(min-width: 64rem)');
const still = window.matchMedia('(prefers-reduced-motion: reduce)');

// The phone's side of it: bringing the notebook up and putting it away.
function startSheet(manual) {
	const body = document.body;
	const game = document.getElementById('game');
	const openButton = document.getElementById('open-manual');
	const closeButton = document.getElementById('close-manual');

	// Up, the notebook has the screen: the page under it is out of reach (inert). Away, it is
	// the notebook that is out of reach, unless the screen is wide, where it is always there.
	function show(open, moveFocus = true) {
		game.inert = open;
		manual.inert = !open && !wide.matches;
		openButton.setAttribute('aria-expanded', String(open));
		body.toggleAttribute('data-manual', open);
		if (!moveFocus) {
			return;
		}
		if (open) {
			// Two frames later: the button cannot take the focus until its fade-in has begun.
			requestAnimationFrame(() => requestAnimationFrame(() => closeButton.focus()));
		} else {
			openButton.focus();
		}
	}

	wide.addEventListener('change', () => show(false, false));
	openButton.addEventListener('click', () => show(true));
	closeButton.addEventListener('click', () => show(false));
	document.addEventListener('keydown', function (event) {
		// With the card out over the notebook, Escape is the card's: it goes back first.
		if (event.key === 'Escape' && 'manual' in body.dataset && !('card' in body.dataset)) {
			show(false);
		}
	});
	show(false, false);
}

function markLink(links, current) {
	for (const link of links) {
		if (link === current) {
			link.setAttribute('aria-current', 'true');
		} else {
			link.removeAttribute('aria-current');
		}
	}
}

function startNotebook(manual) {
	const stack = document.getElementById('pages');
	const pages = Array.from(stack.querySelectorAll('[data-page]'));
	const links = Array.from(manual.querySelectorAll('[data-nav]'));
	let index = 0;
	// The turn in progress: the page that swings (`leaf`), the page number the turn leads to,
	// and how the leaf's --turn runs: 0 -> 1 when it leaves (forward), 1 -> 0 when it comes back.
	let turn = null;

	// Tells the drawn notebook (notebook.js), which mirrors this one.
	function tell(type, detail) {
		stack.dispatchEvent(new CustomEvent(`manual:${type}`, { detail }));
	}

	// Lays the stack out with one page on top.
	function settle(top) {
		index = top;
		turn = null;
		delete stack.dataset.held;
		pages.forEach(function (page, number) {
			page.dataset.page = number === top ? 'current' : '';
			page.inert = number !== top;
			page.style.removeProperty('--turn');
		});
		markLink(links, links[top]);
	}

	// Starts a turn toward `target`. Forward, the page on top swings away over the next one;
	// backward, the earlier page swings back in over the one being read.
	function begin(target) {
		if (turn || target < 0 || target >= pages.length || target === index) {
			return false;
		}
		const forward = target > index;
		const leaf = pages[forward ? index : target];
		const under = pages[forward ? target : index];
		leaf.style.setProperty('--turn', forward ? '0' : '1');
		leaf.dataset.page = 'current';
		under.dataset.page = 'under';
		turn = { leaf, target, forward };
		return true;
	}

	// Moves the leaf to `progress` of the turn (0 = not begun, 1 = done).
	function pull(progress) {
		const amount = Math.min(Math.max(progress, 0), 1);
		turn.progress = amount;
		turn.leaf.style.setProperty('--turn', String(turn.forward ? amount : 1 - amount));
	}

	// Where the held page is: 0 = lying open, 1 = turned away.
	function tellPull() {
		tell('pull', { page: pages.indexOf(turn.leaf), turned: turn.forward ? turn.progress : 1 - turn.progress });
	}

	// Lets the page go: it completes the turn, or falls back to where it was.
	function release(complete) {
		if (!turn) {
			return;
		}
		const { leaf, target } = turn;
		const top = complete ? target : index;
		delete stack.dataset.held;
		tell('open', { index: top });
		if (still.matches) {
			settle(top);
			return;
		}
		let done = false;
		const finish = function () {
			if (!done) {
				done = true;
				leaf.removeEventListener('transitionend', finish);
				settle(top);
			}
		};
		leaf.addEventListener('transitionend', finish);
		window.setTimeout(finish, SETTLE_MS);
		// The next frame: the leaf's starting --turn must be painted before it can ease away from it.
		// By then the fallback above may have settled the turn (a tab in the background).
		requestAnimationFrame(function () {
			if (turn) {
				pull(complete ? 1 : 0);
			}
		});
	}

	function turnTo(target) {
		if (begin(target)) {
			// Held, the leaf jumps to its starting place without easing; reading the layout takes
			// that place in before release() lets it ease away.
			stack.dataset.held = '';
			void stack.offsetHeight;
			release(true);
		}
	}

	// A vertical swipe: up turns to the next page, down brings the last one back.
	let drag = null;
	stack.addEventListener('pointerdown', function (event) {
		if (!turn && event.isPrimary && event.button === 0) {
			drag = { y: event.clientY, height: stack.getBoundingClientRect().height, held: false };
		}
	});
	stack.addEventListener('pointermove', function (event) {
		if (!drag) {
			return;
		}
		// The button was let go outside the notebook, where no pointerup reaches the stack.
		if (!drag.held && event.buttons === 0) {
			drag = null;
			return;
		}
		const travelled = drag.y - event.clientY;
		if (!drag.held) {
			if (Math.abs(travelled) < DRAG_SLOP || !begin(index + Math.sign(travelled))) {
				return;
			}
			drag.held = true;
			stack.dataset.held = '';
			stack.setPointerCapture(event.pointerId);
		}
		pull((turn.forward ? travelled : -travelled) / drag.height);
		tellPull();
	});
	let swallowClick = false;
	function drop() {
		if (drag?.held) {
			release(turn.progress >= TURN_AT);
			// The click that follows this pointerup, if any, belongs to the swipe.
			swallowClick = true;
			window.setTimeout(() => (swallowClick = false));
		}
		drag = null;
	}
	stack.addEventListener('pointerup', drop);
	stack.addEventListener('pointercancel', drop);
	// A swipe that ends on a link or a question must not also click it.
	stack.addEventListener('click', function (event) {
		if (swallowClick) {
			event.preventDefault();
			event.stopPropagation();
		}
	}, { capture: true });

	// The wheel pulls the page the same way, and lets go when it rests. A page with more text
	// than fits scrolls first, and turns only from its top or its end.
	let wheelRest = 0;
	let wheelled = 0;
	stack.addEventListener('wheel', function (event) {
		if (drag || event.deltaY === 0) {
			return;
		}
		const page = pages[index];
		const down = event.deltaY > 0;
		const canScroll = down ? page.scrollTop + page.clientHeight < page.scrollHeight - 1 : page.scrollTop > 0;
		if (!turn && canScroll) {
			return;
		}
		event.preventDefault();
		if (!turn) {
			if (!begin(index + (down ? 1 : -1))) {
				return;
			}
			wheelled = 0;
			stack.dataset.held = '';
		}
		if (!('held' in stack.dataset)) {
			// The page is already settling from the last pull: let it land.
			return;
		}
		const step = (turn.forward ? event.deltaY : -event.deltaY) / stack.getBoundingClientRect().height;
		wheelled = Math.min(Math.max(wheelled + step, 0), 1);
		pull(wheelled);
		tellPull();
		window.clearTimeout(wheelRest);
		wheelRest = window.setTimeout(() => release(turn.progress >= TURN_AT), WHEEL_REST_MS);
	}, { passive: false });

	const KEYS = { ArrowDown: 1, ArrowRight: 1, PageDown: 1, ArrowUp: -1, ArrowLeft: -1, PageUp: -1 };
	stack.addEventListener('keydown', function (event) {
		if (event.target !== stack) {
			return;
		}
		if (event.key in KEYS) {
			turnTo(index + KEYS[event.key]);
		} else if (event.key === 'Home') {
			turnTo(0);
		} else if (event.key === 'End') {
			turnTo(pages.length - 1);
		} else {
			return;
		}
		event.preventDefault();
	});

	// A tab opens its page.
	links.forEach(function (link, number) {
		link.addEventListener('click', function (event) {
			event.preventDefault();
			turnTo(number);
		});
	});

	stack.tabIndex = 0;
	settle(0);
}

export function startManual() {
	const manual = document.getElementById('manual');
	startSheet(manual);
	startNotebook(manual);
}
