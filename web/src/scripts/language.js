// The page's languages: fills every text from the chosen locale, and runs the sticky notes that
// choose one. English is also in the markup, so the page reads before this runs.
import de from '../locales/de.json';
import en from '../locales/en.json';
import es from '../locales/es.json';

const LOCALES = { en, es, de };
const FALLBACK = 'en';
const STORAGE_KEY = 'a-minigolf-game.language';
// How far into the notebook's turn (see --animate-flip) the text changes: when it is edge-on.
const SWAP_AFTER_MS = 340;
// Longer than the turn (--animate-flip): the fallback when no animationend comes.
const FLIP_MS = 1200;

const listeners = [];
let current = FALLBACK;

// translate('play.progress', { percent: 62 }) -> 'Loading 62%'
export function translate(key, values = {}) {
	const text = LOCALES[current][key] ?? LOCALES[FALLBACK][key] ?? key;
	return text.replace(/\{(\w+)\}/g, (match, name) => (name in values ? String(values[name]) : match));
}

// Calls back after every change of language: for text that scripts write, such as Play's label.
export function onLanguageChange(listener) {
	listeners.push(listener);
}

// The saved choice, else the browser's first language the page speaks, else English.
function preferredLanguage() {
	let saved = null;
	try {
		saved = window.localStorage.getItem(STORAGE_KEY);
	} catch {
		// Storage can be closed to an embedded page (itch's frame): the choice just isn't kept.
	}
	const wanted = [saved, ...navigator.languages].filter(Boolean).map((tag) => tag.slice(0, 2).toLowerCase());
	return wanted.find((code) => code in LOCALES) ?? FALLBACK;
}

function remember(code) {
	try {
		window.localStorage.setItem(STORAGE_KEY, code);
	} catch {
		// See preferredLanguage.
	}
}

// data-i18n="key" sets an element's text; data-i18n-attr="alt:key; title:key" sets attributes.
function apply(code) {
	current = code;
	document.documentElement.lang = code;
	for (const element of document.querySelectorAll('[data-i18n]')) {
		element.textContent = translate(element.dataset.i18n);
	}
	for (const element of document.querySelectorAll('[data-i18n-attr]')) {
		for (const pair of element.dataset.i18nAttr.split(';')) {
			const [attribute, key] = pair.split(':').map((part) => part.trim());
			element.setAttribute(attribute, translate(key));
		}
	}
	for (const button of document.querySelectorAll('[data-language]')) {
		button.setAttribute('aria-pressed', String(button.dataset.language === code));
	}
	listeners.forEach((listener) => listener(code));
}

export function startLanguages() {
	const body = document.body;
	const picker = document.getElementById('languages');
	const toggle = document.getElementById('language-toggle');
	const notebook = document.getElementById('notebook');
	const still = window.matchMedia('(prefers-reduced-motion: reduce)');

	// The notes are out under the pointer, with the keyboard's focus, or after a tap (data-open):
	// the styles show them, this keeps aria-expanded saying the same.
	function sync() {
		const out = picker.hasAttribute('data-open') || picker.matches(':hover, :focus-within');
		toggle.setAttribute('aria-expanded', String(out));
	}

	function setOpen(open) {
		picker.toggleAttribute('data-open', open);
		// Put away, the notes must not stay out on the focus a tap left behind.
		if (!open && picker.contains(document.activeElement)) {
			document.activeElement.blur();
		}
		sync();
	}

	// The notebook turns once around itself and the text changes mid-turn, when the page is
	// edge-on. With reduced motion, or the notebook put away, the text just changes.
	function choose(code) {
		if (code === current || 'flipping' in body.dataset) {
			return;
		}
		remember(code);
		if (still.matches || notebook.closest('[inert]')) {
			apply(code);
			return;
		}
		body.dataset.flipping = '';
		window.setTimeout(() => apply(code), SWAP_AFTER_MS);
		const done = () => delete body.dataset.flipping;
		notebook.addEventListener('animationend', done, { once: true });
		window.setTimeout(done, FLIP_MS);
	}

	// The pointer and the keyboard's focus open the notes through CSS; a tap needs this.
	toggle.addEventListener('click', () => setOpen(!picker.hasAttribute('data-open')));
	picker.addEventListener('click', function (event) {
		const button = event.target.closest('[data-language]');
		if (button) {
			choose(button.dataset.language);
			setOpen(false);
		}
	});
	document.addEventListener('click', function (event) {
		if (!picker.contains(event.target)) {
			setOpen(false);
		}
	});

	for (const type of ['pointerenter', 'pointerleave', 'focusin', 'focusout']) {
		// The next frame: the focus has landed by then.
		picker.addEventListener(type, () => requestAnimationFrame(sync));
	}

	apply(preferredLanguage());
}
