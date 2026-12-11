// node render.js in.svg out.png [width]
const fs = require('fs'); const path = require('path');
const { Resvg } = require('@resvg/resvg-js');
const [,, inp, out, w] = process.argv;
const fontDir = path.join(__dirname, 'fonts');
const fontFiles = fs.readdirSync(fontDir).filter(f => f.endsWith('.ttf')).map(f => path.join(fontDir, f));
const r = new Resvg(fs.readFileSync(inp, 'utf8'), {
  font: { fontFiles, loadSystemFonts: false, defaultFontFamily: 'Anton' },
  fitTo: w ? { mode: 'width', value: parseInt(w) } : { mode: 'original' },
  shapeRendering: 2, textRendering: 1, imageRendering: 0,
});
fs.writeFileSync(out, r.render().asPng());
