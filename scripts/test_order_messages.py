#!/usr/bin/env python3
"""Runs the send-order-messages Edge Function on the local stack against stand-in mail and
push servers. Needs `supabase start`. Nothing leaves this computer; its rows are removed again.
"""
import http.server
import json
import pathlib
import secrets
import subprocess
import tempfile
import threading
import time
import urllib.error
import urllib.request
import uuid

URL = "http://127.0.0.1:54321/functions/v1/send-order-messages"
GOOD, DEAD = "aa" * 32, "bb" * 32
mails, pushes, mail_is_down = [], [], [True]


class StandIn(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        status, answer = 200, {}
        if self.path == "/emails":
            if mail_is_down[0]:
                status = 500
            else:
                mails.append((self.headers["Idempotency-Key"], body))
        else:
            token = self.path.rsplit("/", 1)[1]
            pushes.append((token, dict(self.headers), body))
            if token == DEAD:
                status, answer = 410, {"reason": "Unregistered"}
        data = json.dumps(answer).encode()
        self.send_response(status)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, *_):
        pass


def sql(text):
    return subprocess.run(["docker", "exec", "-i", "supabase_db_FakeShoppe", "psql", "-U", "postgres", "-v", "ON_ERROR_STOP=1", "-qtA"],
                          input=text, text=True, capture_output=True, check=True).stdout.strip()


def call(secret):
    request = urllib.request.Request(URL, data=b"{}", method="POST", headers={"x-send-secret": secret})
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            return response.status, json.load(response)
    except urllib.error.HTTPError as error:
        return error.code, None


user, order = str(uuid.uuid4()), str(uuid.uuid4())
email = f"messages-{user[:8]}@example.com"
secret = secrets.token_hex(16)
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), StandIn)
threading.Thread(target=server.serve_forever, daemon=True).start()
stand_in = f"http://host.docker.internal:{server.server_port}"

with tempfile.TemporaryDirectory() as folder:
    # A key made for this run; Apple never sees it.
    key = subprocess.run("openssl ecparam -name prime256v1 -genkey -noout | openssl pkcs8 -topk8 -nocrypt", shell=True,
                         text=True, capture_output=True, check=True).stdout.replace("\n", "\\n")
    env_file = pathlib.Path(folder) / "env"
    env_file.write_text(f'SEND_SECRET={secret}\nRESEND_URL={stand_in}\nRESEND_API_KEY=test\nEMAIL_FROM=shop@example.com\n'
                        f'APNS_URL={stand_in}\nAPNS_KEY="{key}"\nAPNS_KEY_ID=TEST\nAPNS_TEAM_ID=TEST\nAPNS_TOPIC=com.kamash.FakeShoppe\n')
    log = open(pathlib.Path(folder) / "log", "w+")
    serve = subprocess.Popen(["supabase", "functions", "serve", "--env-file", str(env_file)], stdout=log, stderr=log)
    try:
        for _ in range(60):
            try:
                if call(secret)[0] == 200:
                    break
            except OSError:
                pass
            time.sleep(1)
        else:
            log.seek(0)
            raise SystemExit("The function didn't start:\n" + log.read()[-2000:])

        assert call("wrong")[0] == 403, "only the scheduled job may call it"
        sql(f"""
          insert into auth.users (id, email) values ('{user}', '{email}');
          insert into public.device_tokens (token, user_id, is_sandbox) values ('{GOOD}', '{user}', true), ('{DEAD}', '{user}', true);
          insert into public.orders (id, user_id, subtotal_cents, shipping_cents, discount_cents, total_cents, address)
            values ('{order}', '{user}', 5000, 599, 500, 5099, '{{}}');
          insert into public.order_items (order_id, line, product_id, variant_id, name_snapshot, price_cents, quantity)
            select '{order}', 1, product_id, id, 'Tee <b>& Co</b>', 2500, 2
            from public.product_variants where product_id = 'item1' order by id limit 1;""")

        def mine():
            return [body for key, body in mails if key.startswith(order)]

        def lapse():
            sql(f"update public.order_messages set claimed_at = now() - interval '6 minutes' where order_id = '{order}'")

        call(secret)
        assert not mine(), "the mail server is down"
        mail_is_down[0] = False
        lapse()
        call(secret)
        assert len(mine()) == 1, "sent once the mail server is back"
        lapse()
        call(secret)
        assert len(mine()) == 1, "and never again"
        receipt = mine()[0]
        assert receipt["to"] == [email] and "$50.99" in receipt["html"] and "$50.99" in receipt["text"], "the right person and total"
        assert "<b>& Co" not in receipt["html"], "names can't add HTML"
        print("ok: one receipt, after a failure, with the right total")

        sql(f"update public.orders set status = 'packed' where id = '{order}'")
        call(secret)
        assert {token for token, _, _ in pushes} == {GOOD, DEAD}, "both phones were tried"
        _, headers, body = next(push for push in pushes if push[0] == GOOD)
        headers = {name.lower(): value for name, value in headers.items()}
        assert body["link"] == f"fakeshoppe://order/{order}" and headers["apns-topic"] == "com.kamash.FakeShoppe", "opens the order"
        assert len(headers["authorization"].split(".")) == 3, "signed for Apple"
        assert sql(f"select token from public.device_tokens where user_id = '{user}'") == GOOD, "a dead phone is forgotten"
        assert len(mine()) == 1, "packed is not worth an email"
        print("ok: a push that opens the order; a dead phone is forgotten")
    except AssertionError:
        log.seek(0)
        print(log.read()[-3000:])
        raise
    finally:
        serve.terminate()
        serve.wait(20)
        sql(f"delete from public.orders where id = '{order}'; delete from public.profiles where id = '{user}'; delete from auth.users where id = '{user}';")
