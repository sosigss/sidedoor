const test = require('node:test');
const assert = require('node:assert');
const { redirectFor, cssFor } = require('../Resources/filter.js');

const on = { hideShortVideos: true, hideExplore: true, hideSponsored: true, messagesOnly: false };
const off = { hideShortVideos: false, hideExplore: false, hideSponsored: false, messagesOnly: false };
const ig = 'https://www.instagram.com';
const yt = 'https://m.youtube.com';

test('redirects', () => {
  const cases = [
    [ig + '/reels/', on, ig + '/'],
    [ig + '/reels/ABC123/', on, ig + '/p/ABC123/'],
    [ig + '/reel/ABC123/', on, null],
    [ig + '/explore/', on, ig + '/explore/search/'],
    [ig + '/explore/search/', on, null],
    [ig + '/direct/inbox/', on, null],
    [ig + '/', on, null],
    [ig + '/', { ...on, messagesOnly: true }, ig + '/direct/inbox/'],
    [ig + '/reels/', { ...on, messagesOnly: true }, ig + '/direct/inbox/'],
    [ig + '/accounts/login/', { ...on, messagesOnly: true }, null],
    [yt + '/shorts/xyz', on, yt + '/watch?v=xyz'],
    [yt + '/watch?v=xyz', on, null],
    [ig + '/reels/', off, null],
    [yt + '/shorts/xyz', off, null],
    ['https://notinstagram.com/reels/', on, null],
  ];
  for (const [url, options, expected] of cases) assert.equal(redirectFor(url, options), expected, url);
});

test('a redirect never leads to another redirect', () => {
  for (const messagesOnly of [true, false])
    for (const url of [ig + '/', ig + '/reels/', ig + '/reels/A/', ig + '/explore/', yt + '/shorts/', yt + '/shorts/a']) {
      const target = redirectFor(url, { ...on, messagesOnly });
      if (target) assert.equal(redirectFor(target, { ...on, messagesOnly }), null, url);
    }
});

test('nothing is hidden when every option is off', () => {
  assert.equal(cssFor('www.instagram.com', off), '');
  assert.equal(cssFor('m.youtube.com', off), '');
});
