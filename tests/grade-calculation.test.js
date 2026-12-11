const assert = require('node:assert/strict');

function calculateWeightedResult(components) {
  const totalWeight = components.reduce((sum, x) => sum + x.weight, 0);
  if (!components.length || Math.abs(totalWeight - 100) > 0.001) return null;
  if (components.some(x => x.score === null || x.score === undefined)) return null;
  if (components.some(x => x.max <= 0 || x.score < 0 || x.score > x.max)) {
    throw new Error('Invalid assessment score');
  }
  return Number(components.reduce((sum, x) => sum + (x.score / x.max) * x.weight, 0).toFixed(2));
}

assert.equal(calculateWeightedResult([{score:80,max:100,weight:40},{score:70,max:100,weight:60}]),74);
assert.equal(calculateWeightedResult([{score:0,max:100,weight:100}]),0);
assert.equal(calculateWeightedResult([{score:50,max:100,weight:40}]),null);
assert.equal(calculateWeightedResult([{score:null,max:100,weight:100}]),null);
assert.throws(() => calculateWeightedResult([{score:110,max:100,weight:100}]), /Invalid/);
console.log('ClassPilot academic calculation tests passed.');
