.pragma library

// Ranking for Halogen. score() is 0 for no match, higher is better:
// exact 100 > prefix 80 > word start 65 > substring 45 > word initials 30.

function score(text, q, fuzzy) {
    if (!text || !q) return 0
    const t = String(text).toLowerCase()
    if (t === q) return 100
    if (t.startsWith(q)) return 80
    const i = t.indexOf(q)
    if (i > 0) return /[\s\-_.\/:]/.test(t[i - 1]) ? 65 : 45
    if (!fuzzy || q.length < 2) return 0
    // Word initials: "fnaf" → "Five Nights at Frickbears", "lw" → "LibreOffice Writer"
    const initials = t.split(/[\s\-_.:]+/).filter(w => w).map(w => w[0]).join("")
    return initials.startsWith(q) ? 30 : 0
}

// fields: [[text, weight, fuzzy], …]. Every term must match some field; the
// result is the sum over terms of each term's best weighted field score.
function rank(fields, terms) {
    let total = 0
    for (const term of terms) {
        let best = 0
        for (const f of fields) best = Math.max(best, score(f[0], term, f[2]) * f[1])
        if (best === 0) return 0
        total += best
    }
    return total
}

function terms(query) {
    return query.trim().toLowerCase().split(/\s+/).filter(t => t.length > 0)
}
