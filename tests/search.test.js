'use strict';
// Runs with `node --test tests/`: takes the search functions out of the page script.
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');

const source = fs.readFileSync(path.join(__dirname, '..', 'static', 'js', 'index.js'), 'utf8');
const take = (name) => source.match(new RegExp(`^function ${name}\\([\\s\\S]*?^}`, 'm'))[0];
const { searchKey, initialOf } = new Function(
  `${['searchKey', 'sortTitle', 'initialOf'].map(take).join('\n')}\nreturn { searchKey, initialOf };`
)();

test('search ignores case, accents and punctuation', () => {
  assert.equal(searchKey('Noël (Remix)!'), 'noel remix');
  assert.equal(searchKey('Süßer die Glocken'), 'susser die glocken');
});

test('search keeps letters of other scripts', () => {
  assert.equal(searchKey('В лесу родилась ёлочка'), 'в лесу родилась елочка');
  assert.ok(searchKey('きよしこの夜').includes(searchKey('この夜')));
  assert.notEqual(searchKey('고요한 밤'), '');
});

test('letters of the list', () => {
  assert.equal(initialOf('The Little Drummer Boy'), 'L');
  assert.equal(initialOf('12 Days'), '#');
  assert.equal(initialOf('Ёлочка'), 'Е');
});
