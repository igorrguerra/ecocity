export const TYPES = { paper: { name: 'Papel', color: '#4385c7', bin: 'azul', symbol: '▤' }, plastic: { name: 'Plástico', color: '#d65b49', bin: 'vermelha', symbol: '♜' }, metal: { name: 'Metal', color: '#d6ac36', bin: 'amarela', symbol: '▥' } };
export const ITEMS = [{ id: 0, type: 'paper', x: 365, y: 355 }, { id: 1, type: 'plastic', x: 725, y: 410 }, { id: 2, type: 'metal', x: 595, y: 560 }];
export function newGame() { return { step: 0, collected: [], sorted: [], completed: false }; }
export function collect(state, id) {
  if (state.step !== 1 || state.collected.includes(id) || !ITEMS.some(item => item.id === id)) return false;
  state.collected.push(id);
  if (state.collected.length === ITEMS.length) state.step = 2;
  return true;
}
export function sortItem(state, type) {
  if (state.step !== 2 || state.sorted.includes(type) || !state.collected.some(id => ITEMS.find(i => i.id === id)?.type === type)) return false;
  state.sorted.push(type);
  if (state.sorted.length === Object.keys(TYPES).length) state.step = 3;
  return true;
}
export function plant(state) {
  if (state.step !== 3) return false;
  state.step = 4;
  state.completed = true;
  return true;
}
