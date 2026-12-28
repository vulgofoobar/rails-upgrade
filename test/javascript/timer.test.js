// Runs the real page and its scripts against a running test server. Only the
// clock, the ticking worker and the sound are fake. script/check runs it.
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM, VirtualConsole } = require("jsdom");

const SERVER = "http://localhost:3000";

const send = (path, fields) =>
  fetchForm(path, new URLSearchParams(fields).toString());

function fetchForm(path, body) {
  return new Promise((resolve, reject) => {
    const headers = { "Content-Type": "application/x-www-form-urlencoded" };
    require("node:http").request(SERVER + path, { method: "POST", headers }, (response) => {
      response.resume().on("end", () => resolve(response.statusCode));
    }).on("error", reject).end(body);
  });
}

async function until(condition, what) {
  for (let i = 0; i < 1000; i++) {
    if (condition()) return;
    await new Promise((resolve) => setTimeout(resolve, 20));
  }
  assert.fail(`timed out waiting for ${what}`);
}

async function openTimer() {
  let now = 1e12;
  const workers = new Set();
  const page = { sent: [], tones: 0, soundAllowed: false, error: null };
  const virtualConsole = new VirtualConsole();
  virtualConsole.on("jsdomError", (error) => { page.error = error; });

  const dom = await JSDOM.fromURL(SERVER + "/", {
    runScripts: "dangerously", resources: "usable", virtualConsole,
    beforeParse(window) {
      window.Date.now = () => now;
      window.URL.createObjectURL = () => "blob:ticker";
      window.Worker = class {
        constructor() { workers.add(this); }
        terminate() { workers.delete(this); }
      };
      const param = { setValueAtTime() {}, exponentialRampToValueAtTime() {} };
      window.AudioContext = class {
        constructor() { this.currentTime = 0; }
        resume() { page.soundAllowed = true; }
        createGain() { return { gain: param, connect() {} }; }
        createOscillator() {
          return { frequency: {}, connect() {}, start() { page.tones++; }, stop() {} };
        }
      };
    }
  });
  const { window } = dom;
  await until(() => window.document.readyState === "complete" && window.jQuery, "the page");
  await new Promise((resolve) => setTimeout(resolve, 50));
  window.jQuery(window.document).ajaxSend((event, xhr, options) => page.sent.push(new URLSearchParams(options.data)));

  const find = (selector) => window.document.querySelector(selector);
  return Object.assign(page, {
    window, find,
    clock: () => find("#clock").textContent,
    title: () => window.document.title,
    click: (selector) => find(selector).click(),
    chooseTag() { find("#pomodoro_session_project_id").selectedIndex = 1; },
    pass(seconds) {
      now += seconds * 1000;
      workers.forEach((worker) => worker.onmessage());
    },
    workers,
    saved: () => until(() => !find("#start").disabled, "the save to finish"),
    assertRunning(running) {
      assert.equal(find("#start").disabled, running, "Start");
      assert.equal(find("#stop").disabled, !running, "Stop");
      window.document.querySelectorAll("#modes input").forEach((input) => assert.equal(input.disabled, running));
      const links = [...window.document.querySelectorAll("nav a")];
      assert.equal(links.length, 5);
      links.forEach((link) => assert.equal(link.hasAttribute("href"), !running, link.textContent));
    }
  });
}

const settings = (work, short, long) => send("/settings", {
  _method: "put", "setting[work_minutes]": work,
  "setting[short_break_minutes]": short, "setting[long_break_minutes]": long
});

test("timer", async (t) => {
  const check = (name, body) => t.test(name, async () => {
    const page = await openTimer();
    try { await body(page); assert.ifError(page.error); } finally { page.window.close(); }
  });

  assert.equal(await send("/tags", { "project[name]": "Writing" }), 302);
  assert.equal(await settings(50, 7, 20), 302);

  await check("only Start works before the timer runs", async (page) => {
    page.assertRunning(false);
    assert.equal(page.clock(), "50:00");
    assert.equal(page.title(), "Pomodoro");
    assert.equal(page.find("nav a").getAttribute("href"), "/");
  });

  await check("work does not start without a tag", async (page) => {
    page.click("#start");
    page.assertRunning(false);
    assert.equal(page.workers.size, 0);
  });

  await check("running locks everything but Stop, and shows in the title", async (page) => {
    page.chooseTag();
    page.click("#start");
    page.assertRunning(true);
    assert.equal(page.title(), "50:00 - Pomodoro");
    assert.ok(page.soundAllowed);
    page.pass(61);
    assert.equal(page.clock(), "48:59");
    assert.equal(page.title(), "48:59 - Pomodoro");
  });

  await check("Stop resets without saving or ringing", async (page) => {
    page.chooseTag();
    page.click("#start");
    page.pass(61);
    page.click("#stop");
    page.assertRunning(false);
    assert.equal(page.clock(), "50:00");
    assert.equal(page.title(), "Pomodoro");
    assert.equal(page.find("nav a").getAttribute("href"), "/");
    assert.equal(page.workers.size, 0);
    assert.equal(page.sent.length, 0);
    assert.equal(page.tones, 0);
  });

  await check("the end rings, saves once, lists the session and unlocks", async (page) => {
    page.chooseTag();
    page.find("#pomodoro_session_description").value = "Draft <b>";
    page.click("#start");
    page.pass(50 * 60);
    page.pass(1);
    assert.equal(page.tones, 12);
    assert.equal(page.title(), "Pomodoro");
    assert.ok(!page.find("nav a").hasAttribute("href"), "links stay off until the save is done");
    await page.saved();
    page.assertRunning(false);
    assert.equal(page.sent.length, 1);
    assert.equal(page.sent[0].get("pomodoro_session[kind]"), "work");
    assert.equal(page.sent[0].get("pomodoro_session[minutes]"), "50");
    assert.match(page.find("#sessions h3").textContent, /^\d\d-\d\d-\d{4}$/);
    assert.match(page.find("#sessions li").textContent.replace(/\s+/g, " "),
                 /^ \d\d:\d\d - 50 min work Writing Draft <b> $/);
    assert.equal(page.find("#pomodoro_session_description").value, "");
    assert.equal(page.clock(), "50:00");

    page.click("#start");
    page.assertRunning(true);
  });

  for (const [mode, minutes] of [["Short break", 7], ["Long break", 20]]) {
    await check(`${mode} uses its own length and needs no tag`, async (page) => {
      page.click(`#modes input[value="${mode}"]`);
      assert.equal(page.find("#work_fields").style.display, "none");
      page.click("#start");
      page.assertRunning(true);
      page.pass(minutes * 60);
      await page.saved();
      assert.equal(page.sent.length, 1);
      assert.equal(page.sent[0].get("pomodoro_session[kind]"), "break");
      assert.equal(page.sent[0].get("pomodoro_session[minutes]"), String(minutes));
      assert.equal(page.sent[0].get("pomodoro_session[project_id]"), null);
      assert.match(page.find("#sessions li").textContent, new RegExp(`${minutes} min break`));
      page.click('#modes input[value="Work"]');
      assert.equal(page.clock(), "50:00");
      assert.equal(page.find("#pomodoro_session_project_id").disabled, false);
    });
  }

  await check("a failed save says so and unlocks", async (page) => {
    page.chooseTag();
    page.click("#start");
    page.find("#pomodoro_session_project_id").selectedIndex = 0;
    page.pass(50 * 60);
    await page.saved();
    assert.equal(page.find("#timer_error").textContent, "The session could not be saved.");
    page.assertRunning(false);
  });
});
