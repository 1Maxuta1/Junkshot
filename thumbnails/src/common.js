// Gradient words: an outlined dark copy behind + the gradient fill on top.
document.querySelectorAll('.title .g, .title .p, .title .b, .title .r').forEach((el) => {
	const wrap = document.createElement('span');
	wrap.className = 'two';
	wrap.setAttribute('style', el.getAttribute('style') || '');
	const back = document.createElement('span');
	back.className = 'back';
	back.textContent = el.textContent;
	const front = el.cloneNode(true);
	front.classList.add('front');
	front.removeAttribute('style');
	wrap.append(back, front);
	el.replaceWith(wrap);
});

// Shared pieces for every JUNKSHOT thumbnail: sharpen filter, logo plate, comic bursts, arrows, snow.
(function () {
	const stage = document.querySelector('.stage');

	// Sharpen the upscaled game frame a little.
	document.body.insertAdjacentHTML('afterbegin',
		'<svg width="0" height="0" style="position:absolute"><filter id="sharpen">' +
		'<feConvolveMatrix order="3" kernelMatrix="0 -0.55 0 -0.55 3.2 -0.55 0 -0.55 0" preserveAlpha="true"/>' +
		'</filter></svg>');

	// Logo plate with four bolts.
	if (!stage.dataset.nologo) {
		const logo = document.createElement('div');
		logo.className = 'logo';
		logo.innerHTML =
			'<div class="bolt" style="left:12px;top:14px"></div><div class="bolt" style="right:12px;top:14px"></div>' +
			'<div class="bolt" style="left:12px;bottom:12px"></div><div class="bolt" style="right:12px;bottom:12px"></div>' +
			'<div class="word">JUNK<span>SHOT</span></div>';
		if (stage.dataset.logo) logo.setAttribute('style', stage.dataset.logo);
		stage.appendChild(logo);
	}

	// Comic bursts: <div class="burst" data-spikes data-fill data-text data-size>.
	document.querySelectorAll('.burst').forEach((el) => {
		const spikes = +(el.dataset.spikes || 14);
		const fill = el.dataset.fill || '#ffd23a';
		const inner = el.dataset.inner || '#ff8a1f';
		const pts = [];
		for (let i = 0; i < spikes * 2; i++) {
			const a = (i / (spikes * 2)) * Math.PI * 2 - Math.PI / 2;
			const r = i % 2 === 0 ? 50 : 32 + ((i * 7) % 5);
			pts.push((50 + Math.cos(a) * r).toFixed(1) + ',' + (50 + Math.sin(a) * r).toFixed(1));
		}
		const inPts = pts.map((p) => {
			const [x, y] = p.split(',').map(Number);
			return (50 + (x - 50) * 0.8).toFixed(1) + ',' + (50 + (y - 50) * 0.8).toFixed(1);
		});
		el.innerHTML =
			'<svg viewBox="0 0 100 100">' +
			'<polygon points="' + pts.join(' ') + '" fill="#14102a" transform="translate(0,2.5)"/>' +
			'<polygon points="' + pts.join(' ') + '" fill="' + fill + '" stroke="#14102a" stroke-width="2.4" stroke-linejoin="round"/>' +
			'<polygon points="' + inPts.join(' ') + '" fill="' + inner + '" opacity="0.55"/>' +
			'</svg><div class="label" style="font-size:' + (el.dataset.size || 120) + 'px">' + (el.dataset.text || '') + '</div>';
	});

	// Chunky curved arrows: <div class="arrow" data-color data-flip>.
	document.querySelectorAll('.arrow').forEach((el) => {
		const c = el.dataset.color || '#ff3b3b';
		el.innerHTML =
			'<svg viewBox="0 0 200 120">' +
			'<path d="M10,95 C60,20 120,10 160,40" fill="none" stroke="#14102a" stroke-width="30" stroke-linecap="round"/>' +
			'<polygon points="150,8 196,52 140,70" fill="#14102a" stroke="#14102a" stroke-width="10" stroke-linejoin="round"/>' +
			'<path d="M10,95 C60,20 120,10 160,40" fill="none" stroke="' + c + '" stroke-width="16" stroke-linecap="round"/>' +
			'<polygon points="152,16 186,50 145,62" fill="' + c + '"/>' +
			'</svg>';
	});

	// A few snowflakes (it is a winter junkyard).
	const flakes = +(stage.dataset.snow || 0);
	let seed = 7;
	const rnd = () => ((seed = (seed * 9301 + 49297) % 233280) / 233280);
	for (let i = 0; i < flakes; i++) {
		const s = document.createElement('div');
		s.className = 'snow';
		s.textContent = '❄';
		s.style.left = (rnd() * 1880) + 'px';
		s.style.top = (rnd() * 1040) + 'px';
		s.style.fontSize = (18 + rnd() * 30) + 'px';
		s.style.opacity = (0.45 + rnd() * 0.5).toFixed(2);
		stage.appendChild(s);
	}
})();
