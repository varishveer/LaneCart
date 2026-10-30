const fs = require('fs');
const path = require('path');

const roots = [
  'Customers Backend/src/models',
  'Delivery Backend/src/models',
  'src/models',
];

for (const root of roots) {
  const dir = path.join(__dirname, '..', root);
  if (!fs.existsSync(dir)) continue;
  for (const file of fs.readdirSync(dir).filter((f) => f.endsWith('.js'))) {
    const p = path.join(dir, file);
    let s = fs.readFileSync(p, 'utf8');
    const before = s;

    s = s.replace(
      /module\.exports\s*=\s*mongoose\.model\(\s*['"](\w+)['"]\s*,/g,
      (_m, name) =>
        `module.exports = mongoose.models.${name} || mongoose.model('${name}',`
    );

    s = s.replace(
      /module\.exports\s*=\s*mongoose\.model\(\s*\r?\n\s*['"](\w+)['"]\s*,/g,
      (_m, name) =>
        `module.exports =\n  mongoose.models.${name} ||\n  mongoose.model(\n    '${name}',`
    );

    if (s !== before) {
      fs.writeFileSync(p, s);
      console.log('patched', path.relative(__dirname, p));
    }
  }
}

console.log('done');
