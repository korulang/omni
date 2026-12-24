const normalize = text => text.trim().toLowerCase().replace(/\s+/g, ' ')

export function parse(line) {
  const text = normalize(line.replace(/^\s*>>>\s*/, '').replace(/[.!?]+\s*$/, ''))
  if (['look', 'quit'].includes(text)) return {verb: text}
  const match = /^click (.+)$/.exec(text)
  if (!match) throw Error('Use look, click <label>, or quit')
  return {verb: 'click', label: match[1]}
}

export function locate(records, label, {width, height}) {
  const matches = records.filter(r => normalize(r.string) === label)
  if (matches.length !== 1) throw Error(`Found ${matches.length} matches for "${label}"`)
  const {bbox: [l,t,r,b], score} = matches[0]
  if (!(score >= 0.9 && 0 <= l && l < r && r <= 1000 && 0 <= t && t < b && b <= 1000))
    throw Error('Uncertain label or invalid box')
  return {x: Math.floor((l+r)*width/2000), y: Math.floor((t+b)*height/2000)}
}
