// On a wide screen the notebook and the card are drawn in 3D (notebook.js) over their own,
// invisible elements, whose focus outlines are then invisible too. This draws one outline, over
// the drawing, around whichever of those elements the keyboard has reached.
export function startFocusRing() {
	const body = document.body;
	const ring = document.getElementById('focus-ring');

	function place() {
		const focused = document.activeElement;
		const drawn = 'notebook' in body.dataset && focused?.closest('#manual, #card');
		ring.hidden = !(drawn && focused.matches(':focus-visible'));
		if (!ring.hidden) {
			const box = focused.getBoundingClientRect();
			ring.style.left = `${box.left}px`;
			ring.style.top = `${box.top}px`;
			ring.style.width = `${box.width}px`;
			ring.style.height = `${box.height}px`;
		}
	}

	document.addEventListener('focusin', place);
	document.addEventListener('focusout', place);
	window.addEventListener('resize', place);
	// A page turn or the card's flip moves what is focused: follow it once it has settled.
	document.addEventListener('transitionend', place);
}
