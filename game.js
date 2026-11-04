import { TYPES, ITEMS, newGame, collect, sortItem, plant } from './model.js';
const canvas = document.querySelector('#game');
const ctx = canvas.getContext('2d');
const $ = selector => document.querySelector(selector);
const background = new Image(); background.src = './assets/praca-tutorial.png';
const character = new Image(); character.src = './assets/jardineiro.png';
const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
let state = newGame(), running = false, target = null, keys = new Set(), last = 0, toastUntil = 0, sound = false, audio;
const player = { x: 520, y: 455 };
const lia = { x: 450, y: 260 };
const bins = Object.keys(TYPES).map((type, i) => ({ type, x: 825 + i * 95, y: 255 }));
const planting = { x: 330, y: 530 };
const missions = [
  ['SEU PRIMEIRO PASSO', 'Conheça sua vizinha', 'Aproxime-se da Lia e pressione E para conversar.'],
  ['PASSO 02 · COLETAR', 'Um olhar mais atento', 'Recolha os 3 resíduos espalhados pela praça. Aproxime-se e use E.'],
  ['PASSO 03 · SEPARAR', 'Cada resíduo no seu lugar', 'Leve papel à lixeira azul, plástico à vermelha e metal à amarela.'],
  ['PASSO 04 · PLANTAR', 'Deixe sua marca verde', 'Vá até o canteiro indicado e pressione E para plantar um ipê.'],
  ['TUTORIAL CONCLUÍDO', 'O bairro agradece!', 'Você aprendeu a explorar, coletar, reciclar e plantar.']
];
function updateUI() {
  const m = missions[state.step];
  $('#step-label').textContent = m[0]; $('#mission-title').textContent = m[1]; $('#mission-description').textContent = m[2];
  $('#progress').textContent = `${state.step} / 4 passos`;
  document.querySelectorAll('.steps span').forEach((el, i) => { el.className = i < state.step ? 'done' : i === state.step ? 'active' : ''; el.textContent = i < state.step ? '✓' : `0${i + 1}`; });
}
function toast(text) { $('#toast').textContent = text; $('#toast').classList.add('visible'); toastUntil = performance.now() + 5500; }
function chime() { if (!sound) return; audio ??= new (window.AudioContext || window.webkitAudioContext)(); audio.resume(); const o = audio.createOscillator(), g = audio.createGain(); o.connect(g); g.connect(audio.destination); o.type = 'sine'; o.frequency.setValueAtTime(523, audio.currentTime); o.frequency.exponentialRampToValueAtTime(784, audio.currentTime + .15); g.gain.setValueAtTime(.07, audio.currentTime); g.gain.exponentialRampToValueAtTime(.001, audio.currentTime + .4); o.start(); o.stop(audio.currentTime + .4); }
function distance(a, b) { return Math.hypot(a.x - b.x, a.y - b.y); }
function nearest() {
  const objects = [{ ...lia, kind: 'lia' }, ...ITEMS.filter(i => !state.collected.includes(i.id)).map(i => ({ ...i, kind: 'item' })), ...bins.map(b => ({ ...b, kind: 'bin' })), { ...planting, kind: 'plant' }];
  return objects.filter(o => distance(player, o) < 83).sort((a, b) => distance(player, a) - distance(player, b))[0];
}
function interact() {
  if (!running) return;
  const o = nearest();
  if (!o) return toast('Chegue mais perto de uma pessoa ou objeto para interagir.');
  if (o.kind === 'lia') {
    if (state.step === 0) { state.step = 1; chime(); toast('Lia: Vamos começar? Recolha os três resíduos no chão com E.'); }
    else toast(['', 'Lia: Recolha os três resíduos. Eles estão marcados com um brilho!', 'Lia: Azul para papel, vermelho para plástico e amarelo para metal.', 'Lia: A muda está pronta. Vamos plantar no canteiro!', 'Lia: Você fez a diferença por aqui!'][state.step]);
  } else if (o.kind === 'item') {
    if (state.step === 0) return toast('Converse com a Lia primeiro. Ela está perto do centro da praça.');
    if (collect(state, o.id)) { chime(); toast(state.step === 2 ? 'Tudo recolhido! Agora leve cada resíduo à lixeira da mesma cor.' : `${TYPES[o.type].name} recolhido! ${state.collected.length}/3 na mochila.`); }
  } else if (o.kind === 'bin') {
    if (state.step < 2) return toast('Recolha os três resíduos antes de começar a separar.');
    if (sortItem(state, o.type)) { chime(); toast(state.step === 3 ? 'Reciclagem concluída! Agora plante a muda no canteiro indicado.' : `${TYPES[o.type].name} na lixeira ${TYPES[o.type].bin}. Boa!`); }
    else toast('Esta lixeira já recebeu o resíduo certo.');
  } else if (o.kind === 'plant') {
    if (plant(state)) { chime(); running = false; target = null; keys.clear(); $('#complete').hidden = false; }
    else toast('Primeiro, converse com a Lia, recolha e separe os resíduos.');
  }
  updateUI();
}
function reset() { state = newGame(); player.x = 520; player.y = 455; target = null; keys.clear(); $('#complete').hidden = true; $('#welcome').hidden = false; $('#toast').classList.remove('visible'); running = false; updateUI(); }
$('#play').onclick = () => { $('#welcome').hidden = true; running = true; canvas.focus({ preventScroll: true }); toast('Use WASD, as setas ou toque no chão. Encontre a Lia!'); };
$('#restart').onclick = reset; $('#again').onclick = reset; $('#interact').onclick = interact;
$('#sound').onclick = () => { sound = !sound; $('#sound').textContent = `Som: ${sound ? 'ligado' : 'desligado'}`; if (sound) chime(); };
window.addEventListener('keydown', e => { if (!running || /INPUT|TEXTAREA/.test(e.target.tagName)) return; const k = e.key.toLowerCase(); if (['arrowup', 'arrowdown', 'arrowleft', 'arrowright', 'w', 'a', 's', 'd', 'e', ' '].includes(k)) e.preventDefault(); keys.add(k); if (k === 'e' && !e.repeat) interact(); });
window.addEventListener('keyup', e => keys.delete(e.key.toLowerCase()));
window.addEventListener('blur', () => { keys.clear(); last = 0; });
canvas.addEventListener('pointerdown', e => { if (!running) return; const r = canvas.getBoundingClientRect(); target = { x: Math.max(155, Math.min(1060, (e.clientX - r.left) / r.width * 1200)), y: Math.max(200, Math.min(655, (e.clientY - r.top) / r.height * 760)) }; canvas.focus({ preventScroll: true }); });
function ellipse(x, y, rx, ry, color) { ctx.fillStyle = color; ctx.beginPath(); ctx.ellipse(x, y, rx, ry, 0, 0, Math.PI * 2); ctx.fill(); }
function label(text, x, y, color = '#284535') {
  ctx.font = '600 14px sans-serif'; const width = ctx.measureText(text).width + 24;
  ctx.fillStyle = '#fffff2ef'; ctx.beginPath(); ctx.roundRect(x - width / 2, y - 19, width, 28, 9); ctx.fill(); ctx.fillStyle = color; ctx.textAlign = 'center'; ctx.fillText(text, x, y);
}
function person(x, y, isLia, time) {
  const bob = reducedMotion ? 0 : !isLia && running && (target || keys.size) ? Math.sin(time / 90) * 2 : Math.sin(time / 600) * .6;
  ellipse(x, y + 13, 19, 7, '#344a4030');
  if (!isLia && character.complete && character.naturalWidth) { ctx.drawImage(character, x - 28, y - 68 + bob, 56, 84); return; }
  ctx.fillStyle = '#354b4a'; ctx.fillRect(x - 10, y - 1 + bob, 8, 16); ctx.fillRect(x + 3, y - 1 - bob, 8, 16);
  ctx.fillStyle = isLia ? '#ca794f' : '#427e70'; ctx.beginPath(); ctx.roundRect(x - 16, y - 34 + bob, 32, 36, 10); ctx.fill();
  ellipse(x, y - 47 + bob, 15, 17, isLia ? '#b8774d' : '#e5b78d');
  ellipse(x, y - 59 + bob, 17, 9, isLia ? '#47352a' : '#3e3b2c');
  if (isLia) { ellipse(x - 14, y - 48 + bob, 6, 15, '#47352a'); } else { ctx.fillStyle = '#cbb761'; ctx.beginPath(); ctx.roundRect(x + 10, y - 28 + bob, 10, 22, 4); ctx.fill(); }
  ellipse(x - 5, y - 46 + bob, 1.5, 2, '#342f28'); ellipse(x + 5, y - 46 + bob, 1.5, 2, '#342f28');
}
function marker(x, y, t) { ellipse(x, y, 24 + Math.sin(t / 250) * 3, 12, '#fff3ad77'); ctx.fillStyle = '#f9f6d4'; ctx.beginPath(); ctx.moveTo(x - 8, y - 76); ctx.lineTo(x + 8, y - 76); ctx.lineTo(x, y - 65 + Math.sin(t / 250) * 4); ctx.fill(); }
function draw(t) {
  ctx.clearRect(0, 0, 1200, 760);
  if (background.complete && background.naturalWidth) ctx.drawImage(background, 0, 0, 1200, 760);
  else { ctx.fillStyle = '#becf8e'; ctx.fillRect(0, 0, 1200, 760); ctx.fillStyle = '#e4d9b3'; ctx.beginPath(); ctx.roundRect(140, 170, 960, 510, 100); ctx.fill(); }
  // Gentle tint connects the generated park to the illustrated interactive objects.
  ctx.fillStyle = '#f8e8ac0c'; ctx.fillRect(0, 0, 1200, 760);
  bins.forEach(b => { ellipse(b.x, b.y + 15, 29, 10, '#37483630'); ctx.fillStyle = TYPES[b.type].color; ctx.beginPath(); ctx.roundRect(b.x - 22, b.y - 40, 44, 56, 7); ctx.fill(); ctx.fillStyle = '#ffffff35'; ctx.fillRect(b.x - 18, b.y - 35, 6, 40); ctx.fillStyle = '#35483f'; ctx.beginPath(); ctx.roundRect(b.x - 26, b.y - 48, 52, 10, 4); ctx.fill(); ctx.fillStyle = '#fff9e6'; ctx.font = '25px sans-serif'; ctx.textAlign = 'center'; ctx.fillText(state.sorted.includes(b.type) ? '✓' : '♻', b.x, b.y - 6); label(TYPES[b.type].name, b.x, b.y + 43); if (state.step === 2 && !state.sorted.includes(b.type)) marker(b.x, b.y + 20, t); });
  ellipse(planting.x, planting.y + 5, 44, 24, '#8b7050'); ellipse(planting.x, planting.y + 2, 35, 18, '#67543c');
  if (state.completed) { ctx.fillStyle = '#775234'; ctx.fillRect(planting.x - 7, planting.y - 82, 14, 86); [[-23,-96,35], [20,-101,40], [0,-133,39], [-35,-123,30], [33,-139,27]].forEach(([x,y,r]) => ellipse(planting.x+x, planting.y+y,r,r*.85,'#84964e')); [[-23,-108], [12,-136], [30,-100], [-40,-120], [0,-97], [4,-155]].forEach(([x,y])=>ellipse(planting.x+x,planting.y+y,12,10,'#eac45b')); }
  else { ctx.strokeStyle = '#608846'; ctx.lineWidth = 5; ctx.beginPath(); ctx.moveTo(planting.x, planting.y); ctx.lineTo(planting.x, planting.y - 25); ctx.stroke(); ellipse(planting.x - 9, planting.y - 24, 13, 7, '#739c4b'); ellipse(planting.x + 10, planting.y - 33, 13, 7, '#89ae55'); if (state.step === 3) { marker(planting.x, planting.y, t); label('Plantar um ipê', planting.x, planting.y + 50); } }
  ITEMS.filter(i => !state.collected.includes(i.id)).forEach(i => { if (state.step === 1) marker(i.x, i.y + 6, t); ellipse(i.x, i.y + 10, 15, 5, '#47534025'); ctx.save(); ctx.translate(i.x, i.y); ctx.rotate(i.id === 1 ? .4 : -.2); ctx.fillStyle = i.type === 'paper' ? '#f8f5da' : TYPES[i.type].color; ctx.beginPath(); ctx.roundRect(-10,-14,20,28,i.type === 'plastic' ? 6 : 2); ctx.fill(); ctx.strokeStyle = '#43594a'; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(-5,-5); ctx.lineTo(6,-5); ctx.moveTo(-5,2); ctx.lineTo(6,2); ctx.stroke(); ctx.restore(); });
  if (state.step === 0) marker(lia.x, lia.y + 15, t);
  [{...lia, lia:true}, {...player, lia:false}].sort((a,b)=>a.y-b.y).forEach(p=>person(p.x,p.y,p.lia,t));
  label('Lia', lia.x, lia.y + 43);
  if (target && running) { ctx.strokeStyle = '#fff7ddbb'; ctx.lineWidth = 2; ctx.beginPath(); ctx.ellipse(target.x, target.y, 12, 6, 0, 0, Math.PI * 2); ctx.stroke(); }
  const near = nearest(); if (near && running) label('E · Interagir', player.x, player.y - 90);
  if (state.step > 0 && !state.completed) { const inventory = state.collected.map(id=>ITEMS.find(i=>i.id===id)).filter(i=>!state.sorted.includes(i.type)); label(`Mochila · ${inventory.length} ${inventory.length === 1 ? 'resíduo' : 'resíduos'}`, 1050, 710); }
}
function frame(t) {
  const dt = last ? Math.min((t - last) / 1000, .04) : 0; last = t;
  if (running) {
    let dx = Number(keys.has('d') || keys.has('arrowright')) - Number(keys.has('a') || keys.has('arrowleft'));
    let dy = Number(keys.has('s') || keys.has('arrowdown')) - Number(keys.has('w') || keys.has('arrowup'));
    if (dx || dy) target = null;
    else if (target) { dx = target.x - player.x; dy = target.y - player.y; if (Math.hypot(dx,dy) < 5) { target = null; dx = dy = 0; } }
    const length = Math.hypot(dx,dy); if (length) { const move = Math.min(185 * dt, target ? length : Infinity); player.x = Math.max(155,Math.min(1060,player.x+dx/length*move)); player.y = Math.max(200,Math.min(655,player.y+dy/length*move)); }
  }
  if (t > toastUntil) $('#toast').classList.remove('visible'); draw(t); requestAnimationFrame(frame);
}
updateUI(); requestAnimationFrame(frame);
