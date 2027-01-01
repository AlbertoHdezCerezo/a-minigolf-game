// The author's card: it waits half hidden, comes to the front on a click, and goes back on a
// click outside it, on its own (screen reader) button, or on Escape.
export function startCard() {
	const body = document.body;
	const details = document.getElementById('card-details');
	const openButton = document.getElementById('card-open');
	const closeButton = document.getElementById('card-close');
	const backdrop = document.getElementById('card-backdrop');

	function show(open) {
		body.toggleAttribute('data-card', open);
		// Put away, the card's links are out of reach: only its foot shows.
		details.inert = !open;
		openButton.setAttribute('aria-expanded', String(open));
		if (open) {
			(details.querySelector('a[href]') ?? closeButton).focus();
		} else {
			openButton.focus();
		}
	}

	openButton.addEventListener('click', () => show(true));
	closeButton.addEventListener('click', () => show(false));
	backdrop.addEventListener('click', () => show(false));
	document.addEventListener('keydown', function (event) {
		if (event.key === 'Escape' && 'card' in body.dataset) {
			show(false);
		}
	});
}
