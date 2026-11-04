import test from 'node:test';
import assert from 'node:assert/strict';
import { newGame, collect, sortItem, plant } from '../model.js';
test('tutorial exige conversa, coleta completa, separação e plantio nessa ordem', () => {
 const s = newGame(); assert.equal(collect(s,0),false); assert.equal(plant(s),false); assert.equal(sortItem(s,'paper'),false);
 s.step = 1; assert.equal(collect(s,999),false); assert.equal(collect(s,0),true); assert.equal(collect(s,0),false); assert.equal(sortItem(s,'paper'),false);
 collect(s,1); collect(s,2); assert.equal(s.step,2); assert.equal(plant(s),false);
 assert.equal(sortItem(s,'glass'),false); assert.equal(sortItem(s,'paper'),true); assert.equal(sortItem(s,'paper'),false);
 sortItem(s,'plastic'); sortItem(s,'metal'); assert.equal(s.step,3); assert.equal(plant(s),true); assert.equal(s.completed,true); assert.equal(s.step,4); assert.equal(plant(s),false);
});
test('reiniciar produz estado limpo sem compartilhar inventário', () => {
 const a = newGame(); a.step = 1; collect(a,0); const b = newGame(); assert.deepEqual(b,{step:0,collected:[],sorted:[],completed:false});
});
