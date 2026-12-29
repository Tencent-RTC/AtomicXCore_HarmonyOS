// Run from any directory with the Node bundled in DevEco Studio.
import { readFileSync, readdirSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import assert from 'node:assert/strict'

const project = join(dirname(fileURLToPath(import.meta.url)), '..')
const entry = join(project, 'entry/src/main')
function readStrings(path) {
  const values = new Map()
  for (const { name, value } of JSON.parse(readFileSync(path, 'utf8')).string) {
    assert.ok(/^[a-z][a-z0-9_]+$/.test(name), 'Invalid resource name ' + name)
    assert.ok(!values.has(name), 'Duplicate string ' + name + ' in ' + path)
    assert.ok(value.trim(), 'Empty string ' + name + ' in ' + path)
    values.set(name, value)
  }
  return values
}

const base = readStrings(join(entry, 'resources/base/element/string.json'))
const chinese = readStrings(join(entry, 'resources/zh_CN/element/string.json'))
const app = readStrings(join(project, 'AppScope/resources/base/element/string.json'))
const icons = new Set(readdirSync(join(entry, 'resources/base/media')).map(file => file.split('.')[0]))
const usedStrings = new Set()
const usedIcons = new Set()
const slots = text => (text.match(/%(?:\d+\$)?[sdf]/g) || []).sort()
assert.deepEqual([...base.keys()].sort(), [...chinese.keys()].sort(), 'String names differ')
for (const [name, value] of base) {
  assert.deepEqual(slots(chinese.get(name)), slots(value), 'Placeholder mismatch in ' + name)
}
function check(path) {
  const text = readFileSync(path, 'utf8')
  if (path.endsWith('.ets')) {
    assert.ok(!/[\u3400-\u9fff]/.test(text), 'Move text to localized resources in ' + path)
    if (dirname(path) === join(entry, 'ets/common/ui')) {
      assert.ok(!text.includes('@tencentcloud/'), 'Keep SDK objects outside UI components in ' + path)
    }
    for (const [, name] of text.matchAll(/app\.media\.(\w+)/g)) {
      assert.ok(icons.has(name), 'Missing icon ' + name + ' in ' + path)
      usedIcons.add(name)
    }
  }
  for (const match of text.matchAll(/(?:app\.string\.|\$string:)([a-zA-Z0-9_]+)/g)) {
    assert.ok(base.has(match[1]) || app.has(match[1]), 'Missing string ' + match[1] + ' in ' + path)
    usedStrings.add(match[1])
  }
}
function walk(path) {
  for (const item of readdirSync(path, { withFileTypes: true })) {
    const next = join(path, item.name)
    if (item.isDirectory() && item.name !== 'debug') walk(next)
    else if (item.name.endsWith('.ets')) check(next)
  }
}
walk(join(entry, 'ets'))
check(join(entry, 'module.json5'))
check(join(project, 'AppScope/app.json5'))
assert.deepEqual([...base.keys()].filter(key => !usedStrings.has(key)), [], 'Unused strings')
assert.deepEqual([...icons].filter(key => !usedIcons.has(key)), [], 'Unused icons')
console.log(base.size + ' matching English and Simplified Chinese resources, ' + icons.size + ' icons.')

const source = join(entry, 'ets')
const catalog = readFileSync(join(source, 'app/examplelist/ExampleCatalog.ets'), 'utf8')
const routes = readFileSync(join(source, 'app/ExamplePage.ets'), 'utf8')
const catalogIDs = [...catalog.matchAll(/id: ExampleID\.(\w+)/g)].map(match => match[1])
const routeIDs = [...routes.matchAll(/this\.visit\.id === ExampleID\.(\w+)/g)].map(match => match[1])
assert.deepEqual(routeIDs.sort(), catalogIDs.sort(), 'Catalog and destinations differ')
for (const [group, count] of [['basic', 5], ['advanced', 11]]) {
  const block = catalog.split('const ' + group + 'Examples:')[1].split('\n]')[0]
  const names = [...block.matchAll(/id: ExampleID\.(\w+)/g)].map(match => match[1])
  assert.equal(new Set(names).size, count, group + ' catalog entries')
  const directory = join(source, group)
  const folders = readdirSync(directory, { withFileTypes: true })
    .filter(item => item.isDirectory()).map(item => item.name)
  assert.deepEqual(folders.sort(), names.map(name => name.toLowerCase()).sort(), group + ' folders')
  for (const name of names) {
    const folder = name.toLowerCase()
    const files = readdirSync(join(directory, folder), { recursive: true })
      .filter(file => /\.(ets|ts|js)$/.test(file))
    assert.equal(files.length, 1, 'Expected one ArkTS file in ' + folder)
    assert.ok(files[0].endsWith('.ets'), 'Expected an ArkTS source in ' + folder)
    assert.equal(dirname(files[0]), '.', 'Keep feature source directly inside ' + folder)
    const file = join(directory, folder, files[0])
    console.log(group + '/' + folder + '/' + files[0], readFileSync(file, 'utf8').trimEnd().split('\n').length)
  }
}
