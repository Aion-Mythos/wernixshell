// NAME and LOGO from the text of /etc/os-release.
.pragma library

function parse(text) {
    const get = key => {
        const m = new RegExp("^" + key + "=(.*)$", "m").exec(text);
        return m ? m[1].trim().replace(/^(["'])(.*)\1$/, "$2") : "";
    };
    return { name: get("NAME") || "Linux", logo: get("LOGO") };
}
