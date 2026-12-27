.pragma library

// Lee una parte («dots» o «shell») de un paquete de idioma en el XML de Qt Linguist (.ts)
function parse(xml, context) {
    const out = {};
    const part = xml.split(`<name>${context}</name>`)[1];
    if (!part)
        return out;
    const plain = s => s.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&amp;/g, "&");
    const re = /<source>([^<]*)<\/source>\s*(?:<comment>([^<]*)<\/comment>\s*)?<translation>([\s\S]*?)<\/translation>/g;
    const body = part.split("</context>")[0];
    let m;
    while ((m = re.exec(body))) {
        const forms = m[3].match(/<numerusform>[^<]*/g);
        out[plain(m[1]) + (m[2] ? `|${plain(m[2])}` : "")] = forms ? forms.map(f => plain(f.slice(13))) : plain(m[3]);
    }
    return out;
}
