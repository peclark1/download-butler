import test from 'node:test';
import assert from 'node:assert/strict';
import {ownsDownload, interceptOrdinaryDownload} from '../extension/download-policy.js';

const id = 'butler';
const ordinary = {url:'https://example.test/archive.zip'};
const batch = {...ordinary, byExtensionId:id};

test('existing settings do not opt into ordinary downloads', () => {
  assert.equal(interceptOrdinaryDownload(ordinary, {enabled:true}, id), false);
  assert.equal(interceptOrdinaryDownload(ordinary, {enabled:true,manageSingleDownloads:false}, id), false);
});

test('single-file handling requires explicit opt-in and master enable', () => {
  assert.equal(interceptOrdinaryDownload(ordinary, {enabled:true,manageSingleDownloads:true}, id), true);
  assert.equal(interceptOrdinaryDownload(ordinary, {enabled:false,manageSingleDownloads:true}, id), false);
});

test('same URL cannot make an ordinary download a Butler batch download', () => {
  assert.equal(ownsDownload(ordinary,id), false);
  assert.equal(ownsDownload(batch,id), true);
  assert.equal(ownsDownload({...ordinary,byExtensionId:'other'},id), false);
});

test('extension-initiated downloads never use the ordinary Save As path', () => {
  const settings = {enabled:true,manageSingleDownloads:true};
  assert.equal(interceptOrdinaryDownload(batch,settings,id), false);
  assert.equal(interceptOrdinaryDownload({...ordinary,byExtensionId:'other'},settings,id), false);
});
