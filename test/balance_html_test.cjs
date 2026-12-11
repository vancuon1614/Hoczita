const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const html = fs.readFileSync('docs/chiecantoanhoc.html', 'utf8');
const logic = html.slice(html.indexOf('  function randomCards'), html.indexOf('  let index='));
assert.ok(logic.length > 0, 'Expected random card generator');
const context = vm.createContext({Math});
vm.runInContext(logic + '\nglobalThis.generate = createRounds;', context);
const counts = new Set();
for(let i=0;i<100;i++){
  const rounds = context.generate();
  assert.equal(rounds.length,10);
  for(const q of rounds){
    for(const cards of [q.left,q.right]){
      assert.ok(cards.length>=1 && cards.length<=4);
      counts.add(cards.length);
      assert.ok(cards.every(n=>Number.isInteger(n)&&n>=1&&n<300));
    }
  }
}
assert.equal(counts.size,4);
console.log('Random card limits passed across 1,000 rounds.');
