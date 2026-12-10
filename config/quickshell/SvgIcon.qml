import QtQuick

Item {
    id: root
    property string name: ""
    property int size: 18
    property color color: "#EEE9D6"

    implicitWidth: size
    implicitHeight: size

    // Clean inline vector shapes rendered directly via Qt QSvgRenderer (software-rasterizer safe, zero shader dependency)
    readonly property var shapes: ({
        "paradox-grid": { fill: false, body: '<circle cx="8.5" cy="8.5" r="2.6"/><circle cx="15.5" cy="8.5" r="2.6"/><circle cx="8.5" cy="15.5" r="2.6"/><circle cx="15.5" cy="15.5" r="2.6"/>' },
        "terminal":     { fill: false, body: '<rect x="3" y="4" width="18" height="16" rx="3"/><polyline points="7.5 9.5 10.5 12 7.5 14.5"/><line x1="12.5" y1="14.5" x2="16.5" y2="14.5"/>' },
        "folder":       { fill: false, body: '<path d="M3 7a2 2 0 0 1 2-2h4.2a2 2 0 0 1 1.5.7l1.1 1.3a1 1 0 0 0 .8.4H19a2 2 0 0 1 2 2v7.6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V7z"/>' },
        "globe":        { fill: false, body: '<circle cx="12" cy="12" r="9"/><ellipse cx="12" cy="12" rx="4" ry="9"/><line x1="3.3" y1="12" x2="20.7" y2="12"/>' },
        "sliders":      { fill: false, body: '<line x1="4" y1="8" x2="20" y2="8"/><circle cx="9" cy="8" r="2.1" fill="COLOR"/><line x1="4" y1="16" x2="20" y2="16"/><circle cx="15" cy="16" r="2.1" fill="COLOR"/>' },
        "wifi":         { fill: false, body: '<path d="M3.5 9.5a12.5 12.5 0 0 1 17 0"/><path d="M6.8 13a8 8 0 0 1 10.4 0"/><path d="M10.1 16.5a3.5 3.5 0 0 1 3.8 0"/><circle cx="12" cy="19.3" r="1.2" fill="COLOR" stroke="none"/>' },
        "ethernet":     { fill: false, body: '<rect x="3" y="4" width="18" height="14" rx="2.5"/><path d="M8 18v3M16 18v3M7 10h2M11 10h2M15 10h2"/>' },
        "wifi-off":     { fill: false, body: '<path d="M3.5 9.5a12.5 12.5 0 0 1 17 0"/><path d="M10.1 16.5a3.5 3.5 0 0 1 3.8 0"/><line x1="4" y1="4" x2="20" y2="20"/>' },
        "volume":       { fill: false, body: '<polygon points="11 5 6 9 3 9 3 15 6 15 11 19 11 5"/><path d="M15.2 8.8a4.8 4.8 0 0 1 0 6.4"/><path d="M18 6.2a8.5 8.5 0 0 1 0 11.6"/>' },
        "mute":         { fill: false, body: '<polygon points="11 5 6 9 3 9 3 15 6 15 11 19 11 5"/><line x1="16" y1="9" x2="21" y2="15"/><line x1="21" y1="9" x2="16" y2="15"/>' },
        "battery":      { fill: false, body: '<rect x="2.5" y="7" width="16.5" height="10" rx="2.2"/><line x1="21" y1="10.2" x2="21" y2="13.8"/><rect x="5" y="9.5" width="9.5" height="5" rx="1" fill="COLOR" stroke="none"/>' },
        "bell":         { fill: false, body: '<path d="M18 9a6 6 0 0 0-12 0c0 5-2 7-2 7h16s-2-2-2-7"/><path d="M10.3 19.5a2 2 0 0 0 3.4 0"/>' },
        "power":        { fill: false, body: '<path d="M12 3.5v7.5"/><path d="M6.3 6.8a7.8 7.8 0 1 0 11.4 0"/>' },
        "bluetooth":    { fill: false, body: '<polyline points="7 7.5 16.5 16.5 12 20.5 12 3.5 16.5 7.5 7 16.5"/>' },
        "brightness":   { fill: false, body: '<circle cx="12" cy="12" r="4"/><line x1="12" y1="2.5" x2="12" y2="4.5"/><line x1="12" y1="19.5" x2="12" y2="21.5"/><line x1="4.9" y1="4.9" x2="6.3" y2="6.3"/><line x1="17.7" y1="17.7" x2="19.1" y2="19.1"/><line x1="2.5" y1="12" x2="4.5" y2="12"/><line x1="19.5" y1="12" x2="21.5" y2="12"/><line x1="4.9" y1="19.1" x2="6.3" y2="17.7"/><line x1="17.7" y1="6.3" x2="19.1" y2="4.9"/>' },
        "moon":         { fill: false, body: '<path d="M20 14.5A8 8 0 1 1 9.5 4 6.5 6.5 0 0 0 20 14.5z"/>' },
        "bolt":         { fill: true,  body: '<polygon points="13.5 2 5 13.5 11.5 13.5 10.5 22 19 10.5 12.5 10.5"/>' },
        "play":         { fill: true,  body: '<polygon points="7 5 19 12 7 19"/>' },
        "pause":        { fill: true,  body: '<rect x="6.5" y="5" width="3.8" height="14" rx="1"/><rect x="13.7" y="5" width="3.8" height="14" rx="1"/>' },
        "prev":         { fill: true,  body: '<rect x="5" y="5.5" width="2.4" height="13" rx="0.8"/><polygon points="18.5 5.5 9 12 18.5 18.5"/>' },
        "next":         { fill: true,  body: '<rect x="16.6" y="5.5" width="2.4" height="13" rx="0.8"/><polygon points="5.5 5.5 15 12 5.5 18.5"/>' },
        "search":       { fill: false, body: '<circle cx="10.8" cy="10.8" r="6.3"/><line x1="15.5" y1="15.5" x2="20.2" y2="20.2"/>' },
        "lock":         { fill: false, body: '<rect x="5" y="10.5" width="14" height="10" rx="2.5"/><path d="M8 10.5V7.5a4 4 0 0 1 8 0v3"/>' },
        "restart":      { fill: false, body: '<path d="M3.5 12a8.5 8.5 0 1 0 2.5-6"/><polyline points="3.5 4.5 3.5 9.5 8.5 9.5"/>' },
        "spaces":       { fill: false, body: '<circle cx="12" cy="12" r="8"/><line x1="12" y1="4" x2="12" y2="20"/><line x1="4" y1="12" x2="20" y2="12"/>' },
        "capture":      { fill: false, body: '<path d="M4 8V5.5A1.5 1.5 0 0 1 5.5 4H8"/><path d="M16 4h2.5A1.5 1.5 0 0 1 20 5.5V8"/><path d="M20 16v2.5a1.5 1.5 0 0 1-1.5 1.5H16"/><path d="M8 20H5.5A1.5 1.5 0 0 1 4 18.5V16"/><circle cx="12" cy="12" r="2.8"/>' },
        "clipboard":    { fill: false, body: '<rect x="5" y="4.5" width="14" height="16.5" rx="2.2"/><rect x="9" y="2.5" width="6" height="3.5" rx="1"/>' },
        "code":         { fill: false, body: '<polyline points="8 8 4 12 8 16"/><polyline points="16 8 20 12 16 16"/><line x1="14" y1="6" x2="10" y2="18"/>' },
        "window":       { fill: false, body: '<rect x="3.5" y="4.5" width="17" height="15" rx="2.5"/><line x1="3.5" y1="9.2" x2="20.5" y2="9.2"/>' },
        "eye":          { fill: false, body: '<path d="M2.5 12s3.8-6 9.5-6 9.5 6 9.5 6-3.8 6-9.5 6-9.5-6-9.5-6z"/><circle cx="12" cy="12" r="2.6"/>' },
        "eye-off":      { fill: false, body: '<path d="M3 12s3.8-6 9-6 9 6 9 6-3.8 6-9 6-9-6-9-6z"/><line x1="4" y1="4" x2="20" y2="20"/>' },
        "picker":       { fill: false, body: '<path d="M19.5 4.5a2.1 2.1 0 0 0-3 0l-2.3 2.3-1.4-1.4-1.4 1.4 1.4 1.4-7.3 7.3V19h3.5l7.3-7.3 1.4 1.4 1.4-1.4-1.4-1.4 2.3-2.3a2.1 2.1 0 0 0 0-3z"/>' },
        "crown":        { fill: false, body: '<circle cx="12" cy="12" r="8"/><circle cx="12" cy="12" r="2.5"/><line x1="12" y1="4" x2="12" y2="6.5"/><line x1="12" y1="17.5" x2="12" y2="20"/><line x1="4" y1="12" x2="6.5" y2="12"/><line x1="17.5" y1="12" x2="20" y2="12"/>' }
    })

    function hexColor(c) {
        const r = Math.round(c.r * 255).toString(16).padStart(2, "0");
        const g = Math.round(c.g * 255).toString(16).padStart(2, "0");
        const b = Math.round(c.b * 255).toString(16).padStart(2, "0");
        return "#" + r + g + b;
    }

    Image {
        anchors.fill: parent
        sourceSize: Qt.size(Math.max(20, root.size * 2), Math.max(20, root.size * 2))
        smooth: true
        mipmap: true
        source: {
            const spec = root.shapes[root.name];
            if (!spec) return "";
            const hex = root.hexColor(root.color);
            const alpha = root.color.a.toFixed(2);
            const body = spec.body.replace(/COLOR/g, hex);
            const hdr = spec.fill
                ? '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="' + hex + '" fill-opacity="' + alpha + '" stroke="none">'
                : '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + hex + '" stroke-opacity="' + alpha + '" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round">';
            return "data:image/svg+xml;utf8," + encodeURIComponent(hdr + body + "</svg>");
        }
    }
}
