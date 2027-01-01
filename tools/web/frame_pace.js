// The game's frames a second (its Display page sets window.gameFps): frames are left out evenly, in step with the screen.
(function () {
	const real = window.requestAnimationFrame.bind(window);
	let last = -1e9, before = 0, gap = 1000 / 60;
	window.gameFps = 60;
	window.gameFpsKept = true;
	window.requestAnimationFrame = function (f) {
		return real(function step(t) {
			const d = t - before;
			if (d > 0) {
				if (d < 40) { gap += (d - gap) * 0.05; }
				before = t;
			}
			const want = 1000 / window.gameFps;
			if (want > gap * 1.2) {
				if (t - last < want - gap * 0.5) { real(step); return; }
				last = Math.abs(t - last - want) < gap ? last + want : t;
			} else {
				last = t;
			}
			f(t);
		});
	};
}());
// The strong graphics card, please, where a PC has two.
(function () {
	const real = HTMLCanvasElement.prototype.getContext;
	HTMLCanvasElement.prototype.getContext = function (kind, how) {
		return real.call(this, kind, String(kind).indexOf('webgl') === 0 ? Object.assign({}, how, { powerPreference: 'high-performance' }) : how);
	};
}());
// The engine asks the graphics card after every picture what it had set, and waits for the answer: it is remembered here instead.
(function () {
	const real = HTMLCanvasElement.prototype.getContext;
	HTMLCanvasElement.prototype.getContext = function (kind, how) {
		const gl = real.call(this, kind, how);
		if (!gl || kind !== 'webgl2' || gl.remembers) { return gl; }
		gl.remembers = true;
		const SCISSOR = 3089, FRAME = 36006, BOTH = 36160, DRAW = 36009;
		let cut = false, frame = null;
		const enable = gl.enable, disable = gl.disable, bind = gl.bindFramebuffer, ask = gl.getParameter, drop = gl.deleteFramebuffer;
		gl.enable = function (x) { if (x === SCISSOR) { cut = true; } enable.call(gl, x); };
		gl.disable = function (x) { if (x === SCISSOR) { cut = false; } disable.call(gl, x); };
		gl.bindFramebuffer = function (to, f) { if (to === BOTH || to === DRAW) { frame = f; } bind.call(gl, to, f); };
		gl.deleteFramebuffer = function (f) { if (f && f === frame) { frame = null; } drop.call(gl, f); };
		gl.getParameter = function (x) { return x === SCISSOR ? cut : x === FRAME ? frame : ask.call(gl, x); };
		return gl;
	};
}());
