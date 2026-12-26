"""Exercise solo starts and multiplayer invites in two fresh Chromium profiles."""
import base64
from contextlib import contextmanager
import io
import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import time
from urllib.request import Request, urlopen

from PIL import Image, ImageStat


def request(url, data=None, method=None):
    raw = None if data is None else json.dumps(data).encode()
    req = Request(url, raw, {"Content-Type": "application/json"}, method=method)
    with urlopen(req, timeout=45) as response:
        return json.load(response)["value"]


def wait(check, timeout=30):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        value = check()
        if value:
            return value
        time.sleep(.05)
    raise AssertionError(f"Timed out waiting for {check}")


class Browser:
    def __init__(self, url):
        self.url = url

    def go(self, url):
        request(self.url + "/url", {"url": url})

    def query(self, expression):
        return request(self.url + "/execute/sync", {"script": "return " + expression, "args": []})

    def click(self, selector):
        handle = self.query(f"document.querySelector({json.dumps(selector)})")
        element = handle["element-6066-11e4-a52e-4f735466cecf"]
        request(self.url + "/element/" + element + "/click", {})

    def cdp(self, cmd, **params):
        return request(self.url + "/goog/cdp/execute", {"cmd": cmd, "params": params})

    def phase(self, target):
        def reached():
            current = self.query("document.body.dataset.phase")
            if current == "failed" and target != "failed":
                raise AssertionError(self.query("document.querySelector('#problem').textContent"))
            return current == target
        wait(reached)

    def capture(self, path):
        data = base64.b64decode(request(self.url + "/screenshot"))
        image = Image.open(io.BytesIO(data)).convert("RGB")
        # Reject a blank canvas under a functioning HTML menu or a lone HUD
        # on top of a black world. Inspect the middle of the scene.
        w, h = image.size
        middle = image.crop((w // 2, h // 4, w * 9 // 10, h * 3 // 4))
        assert max(ImageStat.Stat(middle).stddev) > 18, f"Empty scene in {path}"
        Path("target", path).write_bytes(data)

    def check(self):
        assert self.query("document.querySelector('canvas').getContext('webgl2').getError()") == 0
        logs = request(self.url + "/log", {"type": "browser"})
        errors = [log["message"] for log in logs if log["level"] == "SEVERE"]
        assert not errors, errors


@contextmanager
def browser(width, height):
    binary = os.environ.get("CHROMIUM") or shutil.which("chromium") or shutil.which("google-chrome")
    driver = shutil.which("chromedriver")
    if not driver or not binary:
        raise SystemExit("Install Chromium and its matching chromedriver to run the browser checks.")
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    url = f"http://127.0.0.1:{port}"

    def ready():
        try:
            return request(url + "/status")["ready"]
        except OSError:
            return False

    service = subprocess.Popen([driver, f"--port={port}"], stdout=subprocess.DEVNULL)
    try:
        wait(ready, 10)
        args = ["--headless=new", "--disable-background-timer-throttling", "--disable-renderer-backgrounding",
                "--no-first-run", "--disable-extensions", "--disable-background-networking", "--mute-audio",
                "--disable-dev-shm-usage", "--enable-unsafe-swiftshader"]
        if os.environ.get("WEB_TEST_VULKAN") == "1":
            args += ["--use-gl=angle", "--use-angle=vulkan", "--enable-features=Vulkan",
                     "--ignore-gpu-blocklist", "--disable-vulkan-surface"]
        caps = {"browserName": "chrome", "goog:chromeOptions": {"binary": binary, "args": args},
                "goog:loggingPrefs": {"browser": "ALL"}}
        result = request(url + "/session", {"capabilities": {"alwaysMatch": caps}})
        page = Browser(url + "/session/" + result["sessionId"])
        try:
            page.cdp("Emulation.setDeviceMetricsOverride", width=width, height=height,
                     deviceScaleFactor=1, mobile=False)
            yield page
        finally:
            request(page.url, method="DELETE")
    finally:
        service.terminate()
        service.wait(timeout=10)


@contextmanager
def localhost():
    with subprocess.Popen(["bun", "target/web/server.mjs"], stdout=subprocess.PIPE, text=True,
                          env={**os.environ, "HOST": "127.0.0.1", "PORT": "0", "PUBLIC_ORIGIN": ""}) as proc:
        try:
            url = proc.stdout.readline().strip().split()[-1]
            assert url.startswith("http://127.0.0.1:")
            yield url
        finally:
            proc.terminate()


def test():
    with localhost() as home, browser(1024, 576) as host, browser(900, 506) as guest:
        # Observe the actual buffers scheduled on the Web Audio output. The
        # browser runs muted so a test session never plays on the user's speakers.
        host.cdp("Page.addScriptToEvaluateOnNewDocument", source="""
          window.gameAudio = {buffers: 0, stereo: false};
          const start = AudioBufferSourceNode.prototype.start;
          AudioBufferSourceNode.prototype.start = function (...args) {
            const b = this.buffer;
            if (b?.numberOfChannels === 2 && b.length === 512 && b.sampleRate === 24000) {
              gameAudio.buffers++;
              const left = b.getChannelData(0), right = b.getChannelData(1);
              if (left.some((v, i) => Math.abs(v - right[i]) > 0.0001)) gameAudio.stereo = true;
            }
            return start.apply(this, args);
          };
        """)
        host.go(home)
        host.phase("home")
        wait(lambda: host.query("document.body.classList.contains('loaded')"))
        assert host.query("document.querySelector('#slots').ariaLabel") == "Max players"
        assert host.query("document.querySelector('#slots').value") == "2"
        assert host.query("document.querySelector('#courtyard').checked")
        host.click("#vault")
        assert host.query("document.querySelector('#vault').checked")
        assert "bridge supports" in host.query("document.querySelector('#description').innerText")
        host.click("#settings")
        host.click('#build option[value="2"]')
        host.click("#preferences .gold")
        host.click("#createServer")
        host.phase("waiting")
        wait(lambda: host.query("!document.querySelector('#early').disabled"))
        assert host.query("document.querySelector('#early').innerText") == "Start solo"
        assert host.query("document.querySelector('#players small').innerText") == "Weaver"
        assert "The Vault" in host.query("document.querySelector('#roomTitle').textContent")
        invite = host.query("document.querySelector('#invite').value")
        assert invite.startswith(home + "r/") and invite == host.query("location.href")
        host.click("#copyLink")
        wait(lambda: host.query("document.querySelector('#copyLink span').textContent === 'Copied!'"))
        host.capture("web-room.png")
        guest.go(invite)
        # No interaction at all on the guest page before both are playing.
        guest.phase("playing")
        host.phase("playing")
        assert guest.query("location.href") == invite
        assert guest.query("document.querySelectorAll('#players li').length") == 2
        host.cdp("Input.dispatchKeyEvent", type="keyDown", key="w", code="KeyW", windowsVirtualKeyCode=87)
        wait(lambda: host.query("document.querySelector('#aimHint').hidden"))
        # Hold through a footfall, even if the first frame after joining
        # misses a tap. Room reflections should differ across channels.
        wait(lambda: host.query("gameAudio.buffers > 2 && gameAudio.stereo"))
        host.cdp("Input.dispatchKeyEvent", type="keyUp", key="w", code="KeyW", windowsVirtualKeyCode=87)
        host.cdp("Input.dispatchMouseEvent", type="mousePressed", button="left", buttons=1, x=512, y=288)
        guest.capture("web-guest.png")
        host.cdp("Input.dispatchMouseEvent", type="mouseReleased", button="left", buttons=0, x=512, y=288)
        host.phase("playing")
        guest.phase("playing")
        muted = host.query("(document.querySelector('#volume').click(), gameAudio.buffers)")
        time.sleep(.15)
        assert host.query("gameAudio.buffers") == muted, "Muted game kept scheduling audio"
        host.query("document.querySelector('#volume').click()")
        wait(lambda: host.query(f"gameAudio.buffers > {muted}"))
        print("Chromium scheduled spatial stereo at 24 kHz and verified mute and resume.")
        guest.check()
        guest.go("about:blank")
        host.phase("ended")
        assert host.query("document.querySelector('#status').textContent") == "Victory"
        host.click("#again")
        host.phase("waiting")
        assert host.query("document.querySelector('#invite').value") == invite
        guest.go(invite)
        guest.phase("playing")
        host.phase("playing")
        host.check()
        guest.check()
        print("Chromium host and guest verified automatic join, controls, 3D rendering, forfeit and rematch.")

        # A two-seat room can also start with only the host after a forfeit.
        guest.go("about:blank")
        host.phase("ended")
        host.click("#again")
        host.phase("waiting")
        wait(lambda: host.query("!document.querySelector('#early').disabled"))
        host.click("#early")
        host.phase("playing")
        assert host.query("document.querySelector('#inviteBox').hidden")
        host.capture("web-solo.png")
        host.check()
        host.go("about:blank")

        # A short or stale model response must recover before the game reads
        # the header, even if the player starts solo while assets are loading.
        guest.cdp("Page.addScriptToEvaluateOnNewDocument", source="""
          const fetchAsset = window.fetch.bind(window);
          window.assetRequests = [];
          window.fetch = async (input, options) => {
            const response = await fetchAsset(input, options);
            const url = new URL(response.url);
            if (!['/orkki.mesh', '/katana.mesh'].includes(url.pathname)) return response;
            const raw = url.searchParams.get('raw') === '1';
            assetRequests.push([url.pathname, raw, options?.cache || 'default']);
            if (raw) return response;
            const bytes = new Uint8Array(await response.arrayBuffer());
            if (url.pathname === '/orkki.mesh') return new Response(bytes.slice(0, -512));
            bytes[16] ^= 1;
            return new Response(bytes);
          };
        """)
        guest.cdp("Emulation.setDeviceMetricsOverride", width=320, height=620, deviceScaleFactor=1, mobile=True)
        guest.go(home)
        guest.phase("home")
        assert guest.query("document.querySelector('#mode').getBoundingClientRect().top === "
                           "document.querySelector('#slots').getBoundingClientRect().top")
        guest.click('#mode option[value="6"]')
        assert guest.query("document.querySelector('#arena').hidden")
        assert guest.query("document.querySelector('#slots').options.length") == 10
        guest.click('#slots option[value="10"]')
        guest.click('#mode option[value="0"]')
        assert guest.query("!document.querySelector('#arena').hidden")
        assert guest.query("document.querySelector('#slots').value") == "2"
        guest.click('#slots option[value="1"]')
        assert guest.query("document.querySelector('#createServer').innerText") == "Play solo"
        guest.click("#createServer")
        guest.phase("playing")
        for path in ["/orkki.mesh", "/katana.mesh"]:
            attempts = [item[1:] for item in guest.query("window.assetRequests") if item[0] == path]
            assert attempts == [[False, "default"], [True, "no-store"]], attempts
        assert guest.query("location.href") == home
        assert guest.query("document.querySelector('#inviteBox').hidden")
        assert guest.query("document.querySelectorAll('#players li').length") == 1
        guest.check()
        print("Chromium verified Start solo, model download recovery and direct solo play on a narrow screen.")


if __name__ == "__main__":
    test()
