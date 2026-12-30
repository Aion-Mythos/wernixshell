// Run: node tests/layout.test.mjs  (strips the QML-only ".pragma library" line first)
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
const load = async (f, exp) => {
    const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
    writeFileSync(p, readFileSync(f, "utf8").replace(/^\.pragma.*$/m, "") + `\nexport {${exp}}`);
    return import(p);
};
const ok = (c, m) => { if (!c) throw new Error("FAIL " + m); };
const L = await load("utils/Layout.js", "current, list, startResults, groups, visible, steps, scrolled");
ok(L.current("beginner") === "beginner" && L.current("ricer") === "ricer", "both layouts");
ok([undefined, null, "", "Beginner", 3].every(v => L.current(v) === "ricer"), "anything else is ricer");
ok(L.list.map(x => x.label).join() === "Ricer's Dream,Beginner Friendly", "names");
ok(L.startResults([{ kind: "app" }, { kind: "action" }, { kind: "window" }]).map(r => r.kind).join() === "app,window", "power actions are not one click away");
const files = ["WallpaperStyle","ThemeCenter","Fonts","DashboardPage","LauncherPage","QuickPage","NotificationsPage","TimersPage","Network","Bluetooth","Audio","Display","Power","PbdPage","Region","LockStudio","About","BrandNew"];
const g = L.groups(files);
ok(g.flatMap(x => x.pages).sort().join() === [...files].sort().join(), "every page once, also a new one");
ok(g.at(-1).name === "Advanced settings" && g.at(-1).pages.join() === "DashboardPage,QuickPage,TimersPage,BrandNew", "the rest");
ok(L.groups(["About"]).map(x => x.name).join() === "About", "no empty tiles");
const e = [{id:"a",sub:"pages/BarPage.qml"},{id:"b",sub:"pages/DockPage.qml"},{id:"bar.topButton"},{id:"beginner.centred"},{id:"c"}];
ok(L.visible(e,"beginner").map(x=>x.id).join() === "beginner.centred,c", "rail settings hidden");
ok(L.visible(e,"ricer").map(x=>x.id).join() === "a,b,bar.topButton,c", "taskbar settings hidden");
// one setting, bar.wallpaper, has a row in each layout: the search finds the one that can be reached
const index = [...readFileSync("services/SettingsIndex.qml", "utf8").matchAll(/\{ id: "([^"]+)",\s*page: "([^"]+)",(?: sub: "([^"]+)",)?/g)].map(m => ({ id: m[1], page: m[2], sub: m[3] }));
const button = layout => L.visible(index, layout).filter(x => /^(bar|beginner)\.wallpaper$/.test(x.id));
ok(button("ricer").map(x => x.sub).join() === "pages/BarPage.qml", "the wallpaper button is on the Bar page");
ok(button("beginner").map(x => x.page + (x.sub ?? "")).join() === "WallpaperStyle", "and on Wallpaper & style with a taskbar");
const all = ["StepWelcome","StepLayout","StepBar","StepDone"].map(file => ({ file }));
ok(L.steps(all, "beginner").map(s => s.file).join() === "StepWelcome,StepLayout,StepDone", "no rail step on the taskbar");
ok(L.steps(all, "ricer").length === 4, "all of them for the rail");
// the taskbar's apps under a mouse wheel: one notch down moves one icon along, and never past an end
ok(L.scrolled(0, -120, 500, 200) === 44, "wheel down goes on");
ok(L.scrolled(44, 120, 500, 200) === 0, "wheel up goes back");
ok(L.scrolled(290, -240, 500, 200) === 300 && L.scrolled(0, 120, 500, 200) === 0, "stops at the ends");
ok(L.scrolled(0, -120, 100, 200) === 0, "all of them fit");
console.log("ok layout");
