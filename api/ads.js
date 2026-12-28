// Answers /ads.txt (see vercel.json). Without a publisher ID in config.js the file doesn't exist.
const { ADSENSE_PUBLISHER_ID } = require('../config.js');

module.exports = (request, response) => {
  const publisher = ADSENSE_PUBLISHER_ID.trim().replace(/^ca-/, '');
  response.setHeader('Content-Type', 'text/plain; charset=utf-8');
  if (!publisher) {
    response.statusCode = 404;
    return response.end('Not found\n');
  }
  response.end(`google.com, ${publisher}, DIRECT, f08c47fec0942fa0\n`);
};
