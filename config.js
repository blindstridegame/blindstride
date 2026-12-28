// Settings for the whole site. The game, the content pages and /ads.txt (api/ads.js) all read this file.
// Everything here is public. While a value is empty, the feature behind it is off and shows nothing.

// Your AdSense publisher ID, such as 'ca-pub-1234567890123456'. It turns on /ads.txt and the AdSense script.
const ADSENSE_PUBLISHER_ID = 'ca-pub-1300878537775193';
// The number of each ad unit (data-ad-slot in the code AdSense gives you). Make two responsive
// display units in AdSense. A place without a number shows no ad.
const ADSENSE_RESULTS_SLOT = '';        // below the score, on the results screen
const ADSENSE_LEADERBOARD_SLOT = '';    // below the leaderboard

// Your Ko-fi page, such as 'https://ko-fi.com/name'. It adds "Support the game" to the footer.
const KOFI_URL = '';

if (typeof module !== 'undefined') module.exports = { ADSENSE_PUBLISHER_ID };
else {
  window.siteConfig = { ADSENSE_PUBLISHER_ID, ADSENSE_RESULTS_SLOT, ADSENSE_LEADERBOARD_SLOT };
  if (KOFI_URL) document.addEventListener('DOMContentLoaded', () => {
    for (const nav of document.querySelectorAll('.links')) {
      const link = document.createElement('a');
      link.className = 'support';
      link.href = KOFI_URL;
      link.target = '_blank';
      link.rel = 'noopener';
      link.textContent = 'Support the game';
      nav.append(link);
    }
  });
}
