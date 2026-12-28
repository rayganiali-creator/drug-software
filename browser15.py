import os
from pathlib import Path
import tempfile
import threading
import urllib.error
import urllib.request
from urllib.parse import urlsplit
from wsgiref.simple_server import make_server, WSGIRequestHandler
from playwright.sync_api import sync_playwright

origin = 'https://ai-medsmarter.apps.teh11.abrhapaas.com'
class QuietHandler(WSGIRequestHandler):
    def log_message(self, *_):
        pass
with tempfile.TemporaryDirectory() as volume:
    os.environ.update(PILOT_DB=volume+'/app.db', MED_SOURCE=volume+'/bank.db',
                      PILOT_WEB_ORIGIN=origin, PILOT_DEMO_SIGNUP='1')
    import cloud
    app = cloud.create()
    with make_server('127.0.0.1', 0, app, handler_class=QuietHandler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        with sync_playwright() as pw:
            browser = pw.chromium.launch(executable_path='/usr/bin/chromium', args=['--no-sandbox','--disable-dev-shm-usage'])
            page = browser.new_page(viewport={'width':390,'height':820}, is_mobile=True,has_touch=True)
            operations = []
            submitted=[]
            def transfer(route):
                request = route.request
                parsed = urlsplit(request.url)
                if parsed.path=="/v1/ask":submitted.append(request.post_data_json["question"])
                path = parsed.path + ('?'+parsed.query if parsed.query else '')
                forward = urllib.request.Request(
                    f'http://127.0.0.1:{server.server_port}'+path,
                    data=request.post_data_buffer, method=request.method,
                    headers={key:value for key,value in request.all_headers().items()
                        if key in ['content-type','authorization','cookie','origin']})
                try:
                    response = urllib.request.urlopen(forward, timeout=16)
                except urllib.error.HTTPError as error:
                    response = error
                with response:
                    packet = response.read()
                    operations.append((parsed.path,response.status))
                    route.fulfill(status=response.status, body=packet,
                        headers={k.lower():v for k,v in response.headers.items()
                                 if k.lower() not in ('content-length','connection','date','server')})
            page.route(origin+'/**', transfer)
            page.goto(origin+'/index.html')
            page.locator('flt-semantics-placeholder').dispatch_event('click', timeout=45000)
            page.wait_for_timeout(2000)
            page.get_by_role('button', name='ثبت‌نام', exact=True).click(timeout=45000)
            page.get_by_text('نوع حساب', exact=True).last.click(timeout=10000)
            page.get_by_role('menuitem', name='بیمار', exact=True).last.click(timeout=10000)
            page.get_by_role('button', name='ادامه', exact=True).click()
            page.wait_for_timeout(1500)
            page.get_by_role("textbox").first.click()
            page.wait_for_timeout(500)
            page.keyboard.insert_text('کاربر آزمایشی')
            page.keyboard.press('Tab')
            page.wait_for_timeout(650)
            page.keyboard.type('09000000001')
            page.keyboard.press('Tab')
            page.wait_for_timeout(650)
            page.keyboard.type('local test passphrase')
            page.get_by_role('button', name='ساخت حساب و ورود', exact=True).click()
            page.wait_for_timeout(4200)
            assert ('/v1/register',200) in operations and ('/v1/login',200) in operations, operations[-20:]
            assert any(row['name']=='__Host-medsmarter' for row in page.context.cookies()), 'session cookie missing'
            print(page.locator('body').inner_text()[-900:])
            print(page.get_by_role('button').all_text_contents()[-20:])
            page.set_default_timeout(35000)
            def btn(label):
                return page.get_by_role('button',name=label,exact=True)
            page.wait_for_timeout(900)
            from PIL import Image
            import io
            def shade():
                return Image.open(io.BytesIO(page.screenshot())).convert('RGB').getpixel((6,12))[0]
            print('light',shade())
            page.touchscreen.tap(372,18)
            page.wait_for_timeout(1450)
            print('dark',shade(),page.evaluate('localStorage.getItem("flutter.local.dark")'));assert shade()<110
            page.reload()
            page.locator('flt-semantics-placeholder').dispatch_event('click',timeout=45000)
            page.wait_for_timeout(5200);assert shade()<110;page.touchscreen.tap(372,18)
            page.wait_for_timeout(1450)
            assert shade()>150
            print('theme persistence passed')
            btn('داروها').click()
            page.wait_for_timeout(1300)
            print(page.get_by_role('button').all_text_contents()[-20:])
            btn('دستیار هوشمند').click()
            page.wait_for_timeout(1200)
            page.get_by_role('textbox').last.click()
            page.keyboard.insert_text('وارفارین')
            page.keyboard.press('Shift+Enter')
            page.wait_for_timeout(400)
            assert not any(x[0]=='/v1/ask' for x in operations)
            page.keyboard.insert_text('برای چیست؟')
            page.keyboard.press('Enter')
            page.keyboard.press('Enter')
            page.wait_for_timeout(1800)
            print(operations[-10:])
            assert operations.count(('/v1/ask',200))==1
            assert submitted==['وارفارین\nبرای چیست؟'],repr(submitted)
            print('keyboard passed')
            page.get_by_role('button',name='گفت‌وگوی جدید',exact=True).click()
            page.wait_for_timeout(1600)
            assert ('/v1/conversations',200) in operations
            page.get_by_label('راستی‌آزمایی لینک',exact=False).last.click()
            page.get_by_role('textbox').last.click()
            page.keyboard.insert_text('https://example.invalid/article')
            page.keyboard.press('Enter')
            page.wait_for_timeout(4800)
            print(operations[-10:])
            assert ('/v1/agent_status',200) in operations
            browser.close()
