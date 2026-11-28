// Prints the recorded frames of one phase of the last hover test (scales of icons 0-5 and translations).
(function (phase) {
    let rs = (global.__lgHT ? global.__lgHT.rows : []).filter(r => r.ph === phase);
    return rs.map(r => r.t + 'ms p=' + r.px + ',' + r.py + ' s=' + r.s.slice(0, 6).join('/') + ' tx=' + r.tx.slice(0, 6).join('/')).join(' || ');
})(PHASE);
