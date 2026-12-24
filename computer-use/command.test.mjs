import {test} from 'node:test'
import assert from 'node:assert/strict'
import {parse, locate} from './command.mjs'

test('dictation and stdout accept one explicit verb', () => {
  assert.deepEqual(parse(' >>> Click   Settings. '), {verb:'click',label:'settings'})
  assert.deepEqual(parse('Look!'), {verb:'look'})
  assert.throws(() => parse('maybe click Settings'))
  assert.throws(() => parse('Click.'))
})

const mute = {string:'Mute',bbox:[100,200,300,400],score:0.98}
const viewport = {width:1000,height:600}
test('use exact labels and scale each axis independently', () => {
  const records = [{...mute,string:'Unmute'}, mute]
  assert.deepEqual(locate(records,'mute',viewport), {x:200,y:180})
})
test('abstain on missing, duplicate, uncertain or invalid targets', () => {
  for (const records of [[], [mute,{...mute,score:0.1}], [{...mute,score:0.89}],
    [{...mute,bbox:[100,200,1001,400]}], [{...mute,bbox:[300,400,100,200]}]])
    assert.throws(() => locate(records,'mute',viewport))
})
