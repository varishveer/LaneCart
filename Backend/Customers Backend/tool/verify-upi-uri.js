function buildUpiPayUri({ merchantVpa, amountInr, note }) {
  const amountStr = Number(amountInr).toFixed(2);
  const payee = 'Lane Cart';
  const txnNote = String(note || 'Lane Cart order').trim().slice(0, 80);
  const params = [
    `pa=${encodeURIComponent(String(merchantVpa).trim().toLowerCase())}`,
    `pn=${encodeURIComponent(payee)}`,
    `am=${amountStr}`,
    `mam=${amountStr}`,
    'cu=INR',
    `tn=${encodeURIComponent(txnNote)}`,
  ];
  return `upi://pay?${params.join('&')}`;
}

function appSpecificUris(baseUpiUri) {
  return [baseUpiUri];
}

const uri = buildUpiPayUri({
  merchantVpa: 'testmerchant@okicici',
  amountInr: 499,
  note: 'Lane Cart order LCABC123',
});
const launches = appSpecificUris(uri);

const checks = {
  hasEncodedPa: uri.includes('pa=testmerchant%40okicici'),
  hasMam: uri.includes('mam=499.00'),
  hasAm: uri.includes('am=499.00'),
  hasTn: uri.includes('tn=Lane%20Cart%20order%20LCABC123'),
  payeeIsLaneCart: uri.includes('pn=Lane%20Cart'),
  noTrParam: !uri.includes('tr='),
  onlyUpiLaunch: launches.length === 1 && launches[0].startsWith('upi://pay?'),
  noTezScheme: !launches.some((u) => u.startsWith('tez://')),
};

console.log(JSON.stringify({ sampleUri: uri, launchUris: launches, checks }, null, 2));
const allPass = Object.values(checks).every(Boolean);
console.log('ALL_CHECKS_PASS:', allPass);
process.exit(allPass ? 0 : 1);
